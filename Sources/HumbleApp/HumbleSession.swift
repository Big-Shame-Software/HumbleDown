import Foundation
import Observation
import WebKit
import CryptoKit
import HumbleCore

enum HumbleSessionState: String, Sendable { case uninitialized, loading, authenticationRequired, authenticated, expired, recovering, failed }

struct DiagnosticEvent: Identifiable, Sendable {
    let id = UUID(), timestamp = Date()
    let kind: String
    let method: String?
    let host: String?
    let path: String?
    let detail: String?
}

struct CapturedDownload: Identifiable, Hashable {
    let id = UUID(), capturedAt = Date()
    let requestURL: URL
    let responseURL: URL?
    let suggestedFilename: String?
    let mimeType: String?
    let expectedBytes: Int64?
    var displayURL: String { Sanitizer.endpoint(responseURL ?? requestURL) }
}

struct PlannedDownload: Codable, Sendable { let title: String; let formats: [String] }

/// Owns the authenticated browser independently of SwiftUI presentation.
@MainActor @Observable
final class HumbleSession: NSObject, WKNavigationDelegate, WKUIDelegate, WKDownloadDelegate, WKScriptMessageHandler {
    var captures: [CapturedDownload] = []
    var diagnostics: [DiagnosticEvent] = []
    var status = "Open Humble and sign in."
    var state: HumbleSessionState = .uninitialized
    var bundlePageURL: URL?
    /// True when the browser shows one bundle's page in the library (`/home/library/<id>`).
    var isOnBundlePage = false
    /// Signed in to Humble, judged from where the browser is (sign-in pages vs the site).
    /// Unlike `state`, it does not flip while a page is loading.
    var isSignedIn = false
    /// The id of the bundle page the browser shows (the last part of `/home/library/<id>`).
    private(set) var currentBundleID: String?
    @ObservationIgnored private var lastAnnouncedBundle: String?
    /// A problem that stopped something from starting, shown to the user as an alert.
    var problem: String?
    /// Set while the download queue may still be waiting for links, so a late link is kept.
    @ObservationIgnored var expectingLinks = false
    /// When the queue last gave up waiting for a link: a link opening soon after is a late one.
    @ObservationIgnored private var lastLinkGaveUp: Date?
    /// Called when the browser arrives on a bundle page (the queue may fetch links there).
    @ObservationIgnored var onBundlePage: (() -> Void)?
    @ObservationIgnored private var urlObservation: NSKeyValueObservation?
    var destinationFolder: URL?
    var diagnosticRecording = true
    @ObservationIgnored private(set) var webView: WKWebView!
    /// Every folder this app has opened access to this run. Access is kept until quit, because
    /// queued files may still be saving into a folder chosen earlier.
    @ObservationIgnored private var scopedFolders: [URL] = []
    /// The automated click waiting for Humble to open its signed link.
    @ObservationIgnored private var pendingLink: (token: UUID, fileName: String?, continuation: CheckedContinuation<URL?, Never>)?
    /// Signed links that arrived when nothing (or something else) was waiting, by file name.
    @ObservationIgnored private var unclaimedLinks: [String: (url: URL, at: Date)] = [:]
    @ObservationIgnored private var activeDownloads: [ObjectIdentifier: WKDownload] = [:]

    override init() {
        super.init()
        let content = WKUserContentController()
        content.add(self, name: "humbleDiagnostics")
        content.addUserScript(WKUserScript(source: Self.instrumentation, injectionTime: .atDocumentStart, forMainFrameOnly: false))
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
#if DEBUG
        // Screenshot mode never uses or keeps any website data: always signed out, nothing saved.
        if ScreenshotMode.isActive { configuration.websiteDataStore = .nonPersistent() }
#endif
        configuration.userContentController = content
        // Humble opens each signed link with window.open after a server round trip;
        // automated clicks have no user gesture, so allow it (handled in createWebViewWith).
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = true
        let browser = WKWebView(frame: .zero, configuration: configuration)
        browser.navigationDelegate = self
        browser.uiDelegate = self
        browser.allowsMagnification = true
#if DEBUG
        browser.isInspectable = true
#endif
        webView = browser
        // Humble's library is a single-page app: in-page navigation changes the URL without
        // a navigation callback, so watch the URL itself.
        urlObservation = browser.observe(\.url, options: [.new]) { [weak self] _, change in
            let url = change.newValue ?? nil
            Task { @MainActor in self?.urlChanged(url) }
        }
        state = .loading
        browser.load(URLRequest(url: URL(string: "https://www.humblebundle.com/home/library")!))
    }

    deinit {
        for folder in scopedFolders { folder.stopAccessingSecurityScopedResource() }
    }

    private func urlChanged(_ url: URL?) {
        guard let url else { return }
#if DEBUG
        if freezeForScreenshot { return }
#endif
        let host = url.host ?? ""
        let parts = url.path.split(separator: "/")
        let wasOnBundlePage = isOnBundlePage
        isOnBundlePage = host.hasSuffix("humblebundle.com") && parts.count == 3 && parts[0] == "home" && parts[1] == "library"
        currentBundleID = isOnBundlePage ? String(parts[2]) : nil
        if isOnBundlePage, !wasOnBundlePage || currentBundleID != lastAnnouncedBundle {
            lastAnnouncedBundle = currentBundleID
            onBundlePage?()
        }
        if host.hasPrefix("auth.") || url.path.contains("login") {
            state = .authenticationRequired; isSignedIn = false
        } else if host == "www.humblebundle.com" {
            state = .authenticated; isSignedIn = true
        }
    }

    /// Removes Humble's cookies and website data from this app, then shows the sign-in page.
    func signOut() async {
        isSignedIn = false
        let store = webView.configuration.websiteDataStore
        let types = WKWebsiteDataStore.allWebsiteDataTypes()
        let records = await store.dataRecords(ofTypes: types).filter { $0.displayName.localizedCaseInsensitiveContains("humble") }
        await store.removeData(ofTypes: types, for: records)
        isOnBundlePage = false
        state = .authenticationRequired; isSignedIn = false
        status = "Signed out."
        record("session.signed-out", detail: "records:\(records.count)")
        webView.load(URLRequest(url: URL(string: "https://www.humblebundle.com/home/library")!))
    }

#if DEBUG
    /// Screenshot mode: shows step 2's header as on a bundle page, without loading one.
    func simulateBundlePageForScreenshot() {
        freezeForScreenshot = true
        isSignedIn = true; state = .authenticated; isOnBundlePage = true
    }
    @ObservationIgnored private var freezeForScreenshot = false
#endif

    func clearDiagnostics() { diagnostics.removeAll(); captures.removeAll() }

    func setDestination(_ url: URL) {
        let granted = scopedFolders.contains(url) || url.startAccessingSecurityScopedResource()
        if granted, !scopedFolders.contains(url) { scopedFolders.append(url) }
        destinationFolder = url
        status = granted ? "Downloads will be saved to \(url.lastPathComponent)." : "No permission to write to \(url.lastPathComponent). Choose the folder again."
        if !granted { problem = "HumbleDown no longer has permission to save into “\(url.lastPathComponent)”. Choose the folder again with File ▸ Change Download Folder…" }
        record("destination.selected", detail: "\(url.lastPathComponent);access:\(granted)")
    }

    func importVisibleDocument(onInventory: @escaping @MainActor (BundleInventory) -> Void) {
        status = "Reading the visible bundle…"
        Task { [weak self] in
            guard let self else { return }
            do {
                let result = try await webView.callAsyncJavaScript(Self.entitlementScript, arguments: [:], in: nil, contentWorld: .page)
                guard let json = result as? String else { throw ImportError.unreadable }
                let bundleID = webView.url?.lastPathComponent ?? "humble-bundle"
                let inventory = try EntitlementParser().parse(data: Data(json.utf8), bundleID: bundleID)
                onInventory(inventory)
                let variants = inventory.products.reduce(0) { $0 + $1.variants.count }
                status = "Loaded \(inventory.products.count) products and \(variants) files."
                record("inventory.loaded", detail: "products:\(inventory.products.count);files:\(variants)")
            } catch ImportError.noProducts {
                status = "No downloadable items found on this page yet. Open a bundle and wait for its formats to appear."
                problem = "HumbleDown found no products on this page. Wait until the bundle's formats have appeared, then click Load This Bundle again."
                record("inventory.empty")
            } catch {
                status = "Could not read this page."
                problem = "HumbleDown couldn't read this bundle's page. Reload the page and try Load This Bundle again."
                record("inventory.failed", detail: (error as NSError).domain)
            }
        }
    }

    /// Clicks the product's format button in the retained page and waits up to
    /// 30 seconds for Humble to open the signed link for `fileName` (see
    /// createWebViewWith). A link that arrives late for an earlier click is kept
    /// and used if its file comes up. One retry after a timeout.
    func requestSignedLink(productID: String, buttonLabel: String, fileName: String?, stillWanted: () -> Bool = { true }) async -> URL? {
        for attempt in 1...2 {
            guard !Task.isCancelled, stillWanted() else { return nil }
            if let fileName, let early = unclaimedLinks.removeValue(forKey: fileName), Date().timeIntervalSince(early.at) < 600 {
                record("link.reused-late"); return early.url
            }
            if let url = await clickAndWait(productID: productID, buttonLabel: buttonLabel, fileName: fileName) { return url }
            if attempt == 1, !Task.isCancelled { record("link.retry") }
        }
        return nil
    }

    /// Gives up on a link being waited for (Stop).
    func cancelPendingLink(keepLateLinks: Bool = false) {
        if let pending = pendingLink { finishPendingLink(pending.token, with: nil) }
        if !keepLateLinks { unclaimedLinks.removeAll() }
    }

    /// Opens a bundle's page in the retained browser and waits up to 30 seconds for its
    /// format buttons to appear. Returns true when the page is ready for link requests.
    enum PageWait { case ready, aborted, signedOut, timedOut }

    /// Opens a bundle's page in the retained browser (unless it is already showing) and waits
    /// up to 30 seconds for its format buttons. `abort` is checked twice a second: the queue
    /// gives up as soon as the user starts using the browser.
    func openBundlePage(_ page: URL?, bundleID: String, abort: () -> Bool) async -> PageWait {
        if currentBundleID != bundleID {
            guard let page else { return .timedOut }
            webView.load(URLRequest(url: page))
            record("queue.open-bundle-page")
        }
        for index in 0..<60 {
            if index > 0 { try? await Task.sleep(for: .milliseconds(500)) }
            if Task.isCancelled || abort() { return .aborted }
            if !isSignedIn { return .signedOut }
            guard currentBundleID == bundleID else { continue }
            let count = (try? await webView.callAsyncJavaScript(Self.entitlementButtonCountScript, arguments: [:], in: nil, contentWorld: .page)) as? Int ?? 0
            if count > 0 { return .ready }
        }
        return .timedOut
    }

    private static let entitlementButtonCountScript = #"""
    let count = 0;
    for (const b of document.querySelectorAll('button')) {
      const k = Object.keys(b).find(k => k.startsWith('__reactFiber'));
      let f = k && b[k];
      for (let i = 0; f && i < 25; i++, f = f.return) {
        if (f.memoizedProps && f.memoizedProps.entitlement) { count++; break; }
      }
    }
    return count;
    """#

    private func clickAndWait(productID: String, buttonLabel: String, fileName: String?) async -> URL? {
        if let previous = pendingLink { pendingLink = nil; previous.continuation.resume(returning: nil) }
        let token = UUID()
        return await withCheckedContinuation { (continuation: CheckedContinuation<URL?, Never>) in
            pendingLink = (token, fileName, continuation)
            Task { [weak self] in
                guard let self else { return }
                let clicked = (try? await webView.callAsyncJavaScript(Self.clickFormatScript, arguments: ["productID": productID, "label": buttonLabel], in: nil, contentWorld: .page)) as? String
                if clicked != "clicked" {
                    record("link.button-missing", detail: clicked ?? "script-error")
                    finishPendingLink(token, with: nil); return
                }
                try? await Task.sleep(for: .seconds(30))
                if pendingLink?.token == token { record("link.timeout"); lastLinkGaveUp = Date(); finishPendingLink(token, with: nil) }
            }
        }
    }

    private func finishPendingLink(_ token: UUID, with url: URL?) {
        guard let pending = pendingLink, pending.token == token else { return }
        pendingLink = nil
        pending.continuation.resume(returning: url)
    }

    /// Finds the button whose React props carry this product's entitlement and
    /// whose text starts with the format label, and clicks it.
    private static let clickFormatScript = #"""
    const norm = s => (s || '').replace(/\s+/g, ' ').trim().toLowerCase();
    const wanted = norm(label);
    if (!wanted) return 'no-label';
    // Never click anything that reveals, redeems, claims or gifts a key: that can't be undone.
    const unsafe = /reveal|redeem|claim|gift|key|steam|activate/i;
    const all = [...document.querySelectorAll('button')].filter(b => !unsafe.test(b.textContent || '') && !unsafe.test(b.getAttribute('aria-label') || ''));
    const exact = all.filter(b => { const t = norm(b.textContent); return t === wanted || t.startsWith(wanted + ' ('); });
    const loose = all.filter(b => norm(b.textContent).startsWith(wanted));
    for (const b of [...exact, ...loose]) {
      const k = Object.keys(b).find(k => k.startsWith('__reactFiber'));
      let f = k && b[k];
      for (let i = 0; f && i < 25; i++, f = f.return) {
        const e = f.memoizedProps && f.memoizedProps.entitlement;
        if (e && String(e.id) === productID) { b.click(); return 'clicked'; }
      }
    }
    return 'not-found';
    """#

    /// D2-only control: chooses the smallest EPUB visible on the live page and
    /// proves the signed-URL/native-transfer path without downloading a bundle.
    func downloadSmallestVisibleEPUB() {
        guard destinationFolder != nil else { status = "Choose a download folder first."; return }
        status = "Resolving the smallest visible EPUB…"
        let script = """
        (() => {
          const parse = text => { const m = text.match(/EPUB\\s*\\(([0-9.]+)\\s*(KB|MB|GB)\\)/i); if (!m) return Infinity; return Number(m[1]) * ({KB:1024,MB:1048576,GB:1073741824}[m[2].toUpperCase()]); };
          const buttons = [...document.querySelectorAll('button')].filter(b => /^EPUB\\s*\\(/i.test((b.textContent || '').trim())).sort((a,b) => parse(a.textContent)-parse(b.textContent));
          for (const button of buttons) {
            let fiber = button[Object.keys(button).find(k => k.startsWith('__reactFiber'))];
            for (let level=0; fiber && level<20; level++, fiber=fiber.return) {
              const signed=fiber.memoizedProps?.entitlement?.signedUrls?.signedUrls; if (!signed) continue;
              const urls=[], seen=new WeakSet();
              const collect=v=>{ if(!v)return; if(typeof v==='string'){if(v.startsWith('https://cdn.humble.com/')&&v.toLowerCase().split('?')[0].endsWith('.epub'))urls.push(v);return} if(typeof v!=='object'||seen.has(v))return;seen.add(v);Object.values(v).forEach(collect) };
              collect(signed); if (urls[0]) return {url:urls[0],filename:new URL(urls[0]).pathname.split('/').pop(),expectedBytes:parse(button.textContent)};
            }
          }
          return {error:'no-signed-epub-found'};
        })()
        """
        webView.evaluateJavaScript(script) { [weak self] result, error in
            Task { @MainActor in
                guard let self else { return }
                guard error == nil, let value=result as? [String:Any], let raw=value["url"] as? String, let url=URL(string:raw) else {
                    self.status = "Could not resolve a diagnostic EPUB."; return
                }
                self.record("authorization.resolved", url: url, detail: value["filename"] as? String)
                guard let folder = self.destinationFolder else { return }
                let ok = await self.transfer(url, filename: value["filename"] as? String ?? url.lastPathComponent, into: folder, expectedBytes: (value["expectedBytes"] as? NSNumber)?.int64Value, exact: false).outcome != .failed
                self.status = ok ? "Diagnostic EPUB downloaded and checked." : "Diagnostic EPUB failed."
            }
        }
    }

    /// Checks a downloaded file on its own terms when Humble's listing disagrees with it:
    /// ZIP-based formats (EPUB, CBZ, ZIP) get a full `unzip -t` test; PDFs must start
    /// with `%PDF`. Other formats are not checked.
    nonisolated private static func checkFileItself(_ url: URL, filename: String) async throws -> FileCheck {
        let ext = (filename as NSString).pathExtension.lowercased()
        if ["epub", "cbz", "zip"].contains(ext) {
            let work = Task.detached(priority: .utility) { () -> FileCheck in
                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
                process.arguments = ["-tqq", url.path]
                process.standardOutput = FileHandle.nullDevice
                process.standardError = FileHandle.nullDevice
                do { try process.run() } catch { return .unchecked }
                process.waitUntilExit()
                return process.terminationStatus == 0 ? .intact : .damaged("archive test failed")
            }
            return await withTaskCancellationHandler { await work.value } onCancel: { work.cancel() }
        }
        if ext == "pdf" {
            let handle = try FileHandle(forReadingFrom: url)
            defer { try? handle.close() }
            let head = try handle.read(upToCount: 5) ?? Data()
            return head.starts(with: Data("%PDF-".utf8)) ? .intact : .damaged("not a PDF")
        }
        return .unchecked
    }

    /// Signed links carry their own authorization: no cookies, no cache (so a link is never written to Cache.db).
    private static let transferSession: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        return URLSession(configuration: configuration)
    }()

    /// MD5 of a file, read in 4 MB chunks off the main actor so memory stays flat.
    nonisolated private static func md5(of url: URL) async throws -> String {
        let work = Task.detached(priority: .utility) {
            let handle = try FileHandle(forReadingFrom: url)
            defer { try? handle.close() }
            var hasher = Insecure.MD5()
            while let chunk = try handle.read(upToCount: 4 << 20), !chunk.isEmpty {
                try Task.checkCancellation()
                hasher.update(data: chunk)
            }
            return hasher.finalize().map { String(format: "%02x", $0) }.joined()
        }
        return try await withTaskCancellationHandler { try await work.value } onCancel: { work.cancel() }
    }

    /// Downloads one signed CDN link into `folder` and checks it: status, not HTML, complete
    /// (matches the announced length), then Humble's listed size and MD5. When the listing
    /// disagrees with a complete file, the file is checked on its own (D-0010) and kept with a
    /// warning if it passes. `onTask` receives the URLSession task, for progress and cancel.
    func transfer(_ url: URL, filename: String, into folder: URL, expectedBytes: Int64? = nil, exact: Bool = true, expectedMD5: String? = nil,
                  onTask: (@MainActor @Sendable (URLSessionTask) -> Void)? = nil, onChecking: (@MainActor () -> Void)? = nil) async -> TransferResult {
        guard url.scheme == "https", url.host == "cdn.humble.com" else {
            record("transfer.refused", url: url)
            return TransferResult(outcome: .failed, message: "Refused a download from an unexpected address.")
        }
        record("transfer.started", detail: Sanitizer.filename(filename))
        var temporaryFile: URL?
        do {
            var request = URLRequest(url: url)
            request.httpShouldHandleCookies = false
            let tracker = TaskTracker { task in Task { @MainActor in onTask?(task) } }
            let (temporary, response) = try await Self.transferSession.download(for: request, delegate: tracker)
            temporaryFile = temporary
            guard let http = response as? HTTPURLResponse else { throw TransferError.badStatus }
            if [401, 403, 410].contains(http.statusCode) { throw TransferError.linkRejected }
            guard http.statusCode == 200 else { throw TransferError.badStatus }
            guard response.mimeType?.lowercased().contains("html") != true else { throw TransferError.htmlResponse }
            let attributes = try FileManager.default.attributesOfItem(atPath: temporary.path)
            let bytes = (attributes[.size] as? NSNumber)?.int64Value ?? 0
            guard bytes > 0 else { throw TransferError.emptyFile }
            // A transfer that stopped short of what the server announced is incomplete: retry it.
            if case let announced = response.expectedContentLength, announced > 0, bytes != announced {
                throw TransferError.incomplete(received: bytes, announced: announced)
            }
            // Seen live: complete, intact files whose size or MD5 differs from Humble's listing
            // (re-uploaded files). The listing is then out of date, so check the file itself.
            var differences: [String] = []
            if let expectedBytes, expectedBytes > 0, exact ? bytes != expectedBytes : abs(bytes - expectedBytes) > max(4096, expectedBytes / 50) {
                differences.append("size \(ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)), listed \(ByteCountFormatter.string(fromByteCount: expectedBytes, countStyle: .file))")
            }
            if let expectedMD5, !expectedMD5.isEmpty {
                onChecking?()
                if try await Self.md5(of: temporary) != expectedMD5.lowercased() { differences.append("MD5") }
            }
            var warning: String?
            if !differences.isEmpty {
                onChecking?()
                switch try await Self.checkFileItself(temporary, filename: filename) {
                case .intact: warning = "Complete and intact, but differs from Humble's listing (\(differences.joined(separator: ", ")))."
                case .damaged(let why): throw TransferError.damaged(why)
                case .unchecked: warning = "Complete, but differs from Humble's listing (\(differences.joined(separator: ", "))) and this kind of file can't be checked."
                }
                record("transfer.listing-differs", detail: "\(Sanitizer.filename(filename)): \(differences.joined(separator: ", "))")
            }
            try Task.checkCancellation()
            let safe = Sanitizer.filename(filename)
            var finalURL = folder.appendingPathComponent(safe), suffix = 2
            while FileManager.default.fileExists(atPath: finalURL.path) {
                let ext = finalURL.pathExtension, stem = finalURL.deletingPathExtension().lastPathComponent
                finalURL = folder.appendingPathComponent("\(stem) \(suffix)")
                if !ext.isEmpty { finalURL.appendPathExtension(ext) }
                suffix += 1
            }
            try FileManager.default.moveItem(at: temporary, to: finalURL)
            record(warning == nil ? "transfer.verified" : "transfer.kept-listing-differs", detail: "\(safe);bytes:\(bytes)")
            return TransferResult(outcome: warning == nil ? .verified : .keptChecksumDiffers, message: warning, savedAs: finalURL)
        } catch {
            if let temporaryFile { try? FileManager.default.removeItem(at: temporaryFile) }
            if error is CancellationError || (error as? URLError)?.code == .cancelled {
                record("transfer.cancelled", detail: Sanitizer.filename(filename))
                return TransferResult(outcome: .cancelled)
            }
            record("transfer.failed", detail: "\(Sanitizer.filename(filename)): \(Sanitizer.error(error))")
            switch error {
            case TransferError.linkRejected:
                return TransferResult(outcome: .linkRejected, message: "Humble's download link expired or was rejected.")
            case TransferError.incomplete:
                return TransferResult(outcome: .linkRejected, message: "The download stopped partway.")
            default:
                return TransferResult(outcome: .failed, message: Sanitizer.error(error))
            }
        }
    }

#if DEBUG
    /// Step 0 live test (docs/DOWNLOAD-PLAN.md): inspects the API calls and React
    /// data of the open library page and saves only their shape — field names,
    /// types, array lengths and link hosts. No values, keys or links are kept.
    func inspectOrderData() async {
        status = "Inspecting order data…"
        do {
            let result = try await webView.callAsyncJavaScript(Self.orderShapeScript, arguments: [:], in: nil, contentWorld: .page)
            guard let report = result as? String else { status = "Order inspection returned nothing."; return }
            let folder = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try report.write(to: folder.appendingPathComponent("order-shape.json"), atomically: true, encoding: .utf8)
            status = "Order shape saved (\(report.count) characters)."
            record("order.inspected", detail: "chars:\(report.count)")
        } catch {
            status = "Order inspection failed."
            record("order.inspect-failed", detail: (error as NSError).domain)
        }
    }

    private static let orderShapeScript = #"""
    const isObj = v => v && typeof v === 'object';
    const merge = (a, b) => {
      if (!isObj(a) || !isObj(b)) return a ?? b;
      const out = { ...b };
      for (const k of Object.keys(a)) out[k] = k in b ? merge(a[k], b[k]) : a[k];
      return out;
    };
    const idLike = k => /^[0-9a-f-]{16,}$/i.test(k) || /^[A-Za-z0-9_-]{20,}$/.test(k);
    const shape = (v, depth, seen = new WeakSet()) => {
      if (v === null) return 'null';
      if (typeof v === 'function') return 'function';
      if (Array.isArray(v)) {
        const out = { array: v.length };
        if (v.length) out.item = v.slice(0, 8).map(x => shape(x, depth + 1, seen)).reduce(merge);
        return out;
      }
      if (typeof v === 'object') {
        if (seen.has(v)) return 'object(seen)';
        seen.add(v);
        if (depth > 10) return 'object(deep)';
        const keys = Object.keys(v).sort();
        if (keys.length && keys.every(idLike)) return { mapOf: keys.length, item: keys.slice(0, 8).map(k => shape(v[k], depth + 1, seen)).reduce(merge) };
        const o = {};
        for (const k of keys.slice(0, 80)) o[idLike(k) ? '[id]' : k] = shape(v[k], depth + 1, seen);
        return o;
      }
      if (typeof v === 'string' && /^https?:\/\//.test(v)) {
        try { const u = new URL(v); return 'url:' + u.host + (u.search ? ' (has query)' : ''); } catch (_) {}
      }
      return typeof v;
    };
    const redactPath = p => '/' + p.split('/').filter(Boolean).map(s => idLike(s) || s.length > 24 ? '[id]' : s).join('/');
    const report = { page: redactPath(location.pathname), hasQuery: !!location.search };

    // 1. Same-origin API-like requests the page itself made (paths redacted).
    const entries = performance.getEntriesByType('resource')
      .filter(e => ['fetch', 'xmlhttprequest'].includes(e.initiatorType))
      .map(e => { try { return new URL(e.name); } catch (_) { return null; } })
      .filter(Boolean);
    report.pageRequests = [...new Set(entries.map(u => u.host + redactPath(u.pathname) + (u.search ? '?…' : '')))].slice(0, 60);

    // 2. Re-read same-origin JSON GETs and record only their shape.
    const sameOrigin = [...new Map(entries.filter(u => u.origin === location.origin).map(u => [u.href, u])).values()].slice(0, 12);
    report.jsonShapes = [];
    for (const u of sameOrigin) {
      try {
        const r = await fetch(u.href, { credentials: 'include', headers: { Accept: 'application/json' } });
        const type = r.headers.get('content-type') || '';
        const item = { path: redactPath(u.pathname) + (u.search ? '?…' : ''), status: r.status, type };
        if (r.ok && type.includes('json')) item.shape = shape(await r.json(), 0);
        report.jsonShapes.push(item);
      } catch (e) { report.jsonShapes.push({ path: redactPath(u.pathname), error: String(e && e.name) }); }
    }

    // 3. Framework data embedded in the page.
    report.nextData = !!document.getElementById('__NEXT_DATA__');
    report.nextFlight = Array.isArray(self.__next_f) ? self.__next_f.length : null;

    // 4. React entitlement data behind the format buttons (the B route).
    const buttons = [...document.querySelectorAll('button, a, [role="button"]')];
    const ents = [];
    for (const b of buttons) {
      let f = b[Object.keys(b).find(k => k.startsWith('__reactFiber'))];
      for (let i = 0; f && i < 25; i++, f = f.return) {
        const e = f.memoizedProps && f.memoizedProps.entitlement;
        if (e) { ents.push({ e, level: i }); break; }
      }
    }
    const distinct = [...new Set(ents.map(x => x.e))];
    report.entitlements = { buttons: buttons.length, buttonsWithEntitlement: ents.length, distinct: distinct.length,
      fiberLevels: [...new Set(ents.map(x => x.level))].sort((a, b) => a - b),
      shape: distinct.length ? distinct.slice(0, 8).map(e => shape(e, 0)).reduce(merge) : null };

    // 4b. What the link fields hold, described without their values.
    const describe = v => {
      if (v === null || v === undefined) return String(v);
      if (typeof v !== 'string') return typeof v;
      if (!v) return 'empty';
      const cls = /^https?:\/\//.test(v) ? 'absolute' : v.startsWith('//') ? 'protocol-relative' : v.startsWith('/') ? 'root-relative' : 'other';
      let host = '';
      try { host = new URL(v, location.href).host; } catch (_) {}
      return cls + ';len:' + v.length + ';host:' + host + ';query:' + v.includes('?') + ';ext:' + ((v.split('?')[0].match(/\.([a-z0-9]{2,5})$/i) || [,''])[1]);
    };
    const linkKinds = {};
    for (const e of distinct) for (const d of (e.downloads || [])) for (const f of (d.downloadStruct || [])) {
      const k = 'web=' + describe(f.url && f.url.web) + ' | torrent=' + describe(f.url && f.url.bittorrent);
      linkKinds[k] = (linkKinds[k] || 0) + 1;
    }
    report.linkKinds = linkKinds;

    // 4d. Kinds of entitlement: type, redeemable, and whether it has files (counts only).
    const kinds = {};
    for (const e of distinct) {
      const files = (e.downloads || []).reduce((n, d) => n + ((d && d.downloadStruct) || []).length, 0);
      const k = 'type=' + String(e.type) + ' | redeemable=' + String(e.redeemable) + ' | files=' + (files > 0 ? 'yes' : 'no') + ' | expired=' + String(e.expired);
      kinds[k] = (kinds[k] || 0) + 1;
    }
    report.entitlementKinds = kinds;

    // 4c. Any signedUrls anywhere up the fiber chain of the format buttons (the D2 route).
    const signed = {};
    for (const b of buttons.slice(0, 80)) {
      let f = b[Object.keys(b).find(k => k.startsWith('__reactFiber'))];
      for (let i = 0; f && i < 30; i++, f = f.return) {
        const p = f.memoizedProps;
        if (!p || typeof p !== 'object') continue;
        for (const key of Object.keys(p)) {
          const v = p[key];
          if (v && typeof v === 'object' && 'signedUrls' in v) {
            const tag = 'level:' + i + ';prop:' + key;
            if (!signed[tag]) signed[tag] = { count: 0, groups: 0, files: 0, hosts: {}, hasExpiresAt: 'expiresAt' in v };
            signed[tag].count++;
            const groups = v.signedUrls && typeof v.signedUrls === 'object' ? Object.values(v.signedUrls) : [];
            signed[tag].groups += groups.length;
            for (const g of groups) for (const u of Object.values(g || {})) {
              signed[tag].files++;
              try { const h = new URL(String(u)).host; signed[tag].hosts[h] = (signed[tag].hosts[h] || 0) + 1; } catch (_) {}
            }
          }
        }
      }
    }
    report.signedUrlsFound = signed;

    // 5. Props one level up: is there a parent holding every entitlement of a product or the bundle?
    if (ents.length) {
      const b0 = buttons.find(b => b[Object.keys(b).find(k => k.startsWith('__reactFiber'))]);
      let fiber = b0 && b0[Object.keys(b0).find(k => k.startsWith('__reactFiber'))];
      const ancestors = [];
      for (let i = 0; fiber && i < 40; i++, fiber = fiber.return) {
        const p = fiber.memoizedProps;
        if (p && typeof p === 'object') {
          const keys = Object.keys(p).filter(k => k !== 'children');
          if (keys.length) ancestors.push({ level: i, keys: keys.slice(0, 20).map(k => idLike(k) ? '[id]' : k) });
        }
      }
      report.ancestorPropKeys = ancestors;
    }
    return JSON.stringify(report, null, 2);
    """#
#endif

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard diagnosticRecording, let body = message.body as? [String: Any] else { return }
        let url = (body["url"] as? String).flatMap(URL.init(string:))
        record(body["event"] as? String ?? "javascript.event", method: body["method"] as? String, url: url, detail: body["detail"] as? String)
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) { state = .loading; record("navigation.started", url: webView.url) }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard let url = webView.url else { return }
        bundlePageURL = url
        urlChanged(url)
        status = state == .authenticated ? "Signed in." : "Sign in to continue."
        record("navigation.finished", url: url)
    }
    /// Humble's format buttons open the signed CDN link in a new window. There is
    /// no second window: a CDN link is downloaded natively into the chosen folder,
    /// and any other Humble page opens in the retained browser.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard let url = navigationAction.request.url else { return nil }
        record("window.requested", url: url)
        let linkName = url.lastPathComponent.removingPercentEncoding ?? url.lastPathComponent
        if url.scheme == "https", url.host == "cdn.humble.com", let pending = pendingLink, pending.fileName == nil || pending.fileName == linkName {
            finishPendingLink(pending.token, with: url)
        } else if url.scheme == "https", url.host == "cdn.humble.com", expectingLinks || (lastLinkGaveUp.map { Date().timeIntervalSince($0) < 120 } ?? false) {
            // A late link from an earlier click: keep it for when that file comes up.
            unclaimedLinks[linkName] = (url, Date())
            record("link.unclaimed")
        } else if url.scheme == "https", url.host == "cdn.humble.com" {
            guard destinationFolder != nil else { status = "Choose a download folder first."; return nil }
            let name = url.lastPathComponent.removingPercentEncoding ?? url.lastPathComponent
            status = "Downloading \(Sanitizer.filename(name))…"
            Task { [weak self] in
                guard let self else { return }
                guard let folder = destinationFolder else { return }
                let ok = await transfer(url, filename: name, into: folder).outcome != .failed
                status = ok ? "Downloaded \(Sanitizer.filename(name))." : "Download failed."
            }
        } else if url.host?.hasSuffix("humblebundle.com") == true {
            webView.load(navigationAction.request)
        }
        return nil
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        state = .recovering; status = "Browser process stopped; restoring the page…"; record("browser.process-terminated"); webView.reload()
    }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        state = .failed; status = error.localizedDescription; record("navigation.failed", detail: error.localizedDescription)
    }
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
        record("navigation.request", method: action.request.httpMethod, url: action.request.url)
        return action.shouldPerformDownload ? .download : .allow
    }
    func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse) async -> WKNavigationResponsePolicy {
        let response = navigationResponse.response
        record("navigation.response", url: response.url, detail: response.mimeType)
        let disposition = (response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Content-Disposition")?.lowercased() ?? ""
        let known = response.url.map { Self.downloadExtensions.contains($0.pathExtension.lowercased()) } ?? false
        return disposition.contains("attachment") || response.mimeType == "application/octet-stream" || (!navigationResponse.canShowMIMEType && known) ? .download : .allow
    }
    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
        retain(download); record("download.created", method: navigationAction.request.httpMethod, url: navigationAction.request.url)
    }
    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
        retain(download); record("download.created", url: navigationResponse.response.url, detail: navigationResponse.response.mimeType)
    }
    private func retain(_ download: WKDownload) { download.delegate = self; activeDownloads[ObjectIdentifier(download)] = download }

    func download(_ download: WKDownload, decideDestinationUsing response: URLResponse, suggestedFilename: String) async -> URL? {
        if let request = download.originalRequest { capture(request, response) }
        guard let folder = destinationFolder else { status = "Choose a destination and click the download again."; record("download.destination-missing"); return nil }
        let filename = Sanitizer.filename(suggestedFilename)
        var destination = folder.appendingPathComponent(filename), suffix = 2
        while FileManager.default.fileExists(atPath: destination.path) {
            let ext = destination.pathExtension, stem = destination.deletingPathExtension().lastPathComponent
            destination = folder.appendingPathComponent("\(stem) \(suffix)")
            if !ext.isEmpty { destination.appendPathExtension(ext) }
            suffix += 1
        }
        status = "Downloading \(filename)…"; record("download.destination", detail: filename); return destination
    }
    func downloadDidFinish(_ download: WKDownload) {
        activeDownloads.removeValue(forKey: ObjectIdentifier(download)); status = "Download completed; verify the file."; record("download.completed")
    }
    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        activeDownloads.removeValue(forKey: ObjectIdentifier(download)); status = "Download failed: \(error.localizedDescription)"; record("download.failed", detail: error.localizedDescription)
    }

    private func capture(_ request: URLRequest, _ response: URLResponse?) {
        guard let url = request.url else { return }
        let item = CapturedDownload(requestURL: url, responseURL: response?.url, suggestedFilename: response?.suggestedFilename, mimeType: response?.mimeType, expectedBytes: response?.expectedContentLength)
        if !captures.contains(where: { $0.requestURL == item.requestURL && $0.responseURL == item.responseURL }) { captures.insert(item, at: 0) }
    }
    private func record(_ kind: String, method: String? = nil, url: URL? = nil, detail: String? = nil) {
        guard diagnosticRecording else { return }
        diagnostics.insert(DiagnosticEvent(kind: kind, method: method, host: url?.host, path: url.map(Sanitizer.path), detail: Sanitizer.detail(detail)), at: 0)
        if diagnostics.count > 250 { diagnostics.removeLast(diagnostics.count - 250) }
#if DEBUG
        Self.appendDebugLog(diagnostics[0], status: status)
#endif
    }
    /// Reads every product's `entitlement` from the React props behind the
    /// bundle page's format buttons (D-0005) and returns only the fields the
    /// parser uses, as JSON. Runs in the page world, where those props live.
    private static let entitlementScript = #"""
    const ents = new Map();
    for (const b of document.querySelectorAll('button, a, [role="button"]')) {
      const k = Object.keys(b).find(k => k.startsWith('__reactFiber'));
      let f = k && b[k];
      for (let i = 0; f && i < 25; i++, f = f.return) {
        const e = f.memoizedProps && f.memoizedProps.entitlement;
        if (e && e.id) { if (!ents.has(e.id)) ents.set(e.id, e); break; }
      }
    }
    const str = v => (v === null || v === undefined) ? null : String(v);
    const pick = e => ({
      id: String(e.id), title: typeof e.title === 'string' ? e.title : String(e.title ?? ''),
      type: str(e.type),
      expired: typeof e.expired === 'boolean' ? e.expired : null,
      redeemable: typeof e.redeemable === 'boolean' ? e.redeemable : null,
      downloads: (Array.isArray(e.downloads) ? e.downloads : []).map(d => ({
        platform: str(d && d.platform),
        downloadStruct: (Array.isArray(d && d.downloadStruct) ? d.downloadStruct : []).map(s => ({
          id: str(s && s.id), name: str(s && s.name),
          fileSize: s && Number.isFinite(s.fileSize) ? Math.round(s.fileSize) : null,
          size: str(s && s.size), md5: str(s && s.md5), sha1: str(s && s.sha1),
          url: s && s.url && typeof s.url.web === 'string' ? { web: s.url.web } : null
        }))
      }))
    });
    const heading = document.querySelector('h1');
    return JSON.stringify({
      bundleTitle: (heading && heading.textContent.trim()) || document.title,
      entitlements: [...ents.values()].map(pick)
    });
    """#
#if DEBUG
    /// Debug builds keep the (already sanitized) diagnostics in Caches/diagnostics.log.
    private static func appendDebugLog(_ event: DiagnosticEvent, status: String) {
        let url = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("diagnostics.log")
        let line = "\(event.timestamp.ISO8601Format()) \(event.kind) \(event.method ?? "-") \(event.host ?? "")\(event.path ?? "") \(event.detail ?? "") | status: \(status)\n"
        if let handle = try? FileHandle(forWritingTo: url) {
            handle.seekToEndOfFile(); handle.write(Data(line.utf8)); try? handle.close()
        } else {
            try? line.write(to: url, atomically: true, encoding: .utf8)
        }
    }
#endif
    private static let downloadExtensions = Set(["pdf", "epub", "mobi", "cbz", "cbr", "zip", "mp3", "m4b", "flac", "wav", "mp4", "dmg", "pkg"])
    private static let instrumentation = #"""
    (() => {
      if (globalThis.__humbleDownInstrumented) return; globalThis.__humbleDownInstrumented = true;
      const emit = x => { try { webkit.messageHandlers.humbleDiagnostics.postMessage(x); } catch (_) {} };
      const clean = x => { try { const u = new URL(String(x), location.href); return u.origin + u.pathname; } catch (_) { return ''; } };
      const oldFetch = globalThis.fetch;
      if (oldFetch) globalThis.fetch = function(input, init) {
        emit({event:'fetch.request', method:String(init?.method || input?.method || 'GET').toUpperCase(), url:clean(input?.url || input)});
        const result = oldFetch.apply(this, arguments);
        result.then(response => emit({
          event:'fetch.response', method:String(init?.method || input?.method || 'GET').toUpperCase(),
          url:clean(response.url),
          detail:'status:' + response.status + ';type:' + (response.headers.get('content-type') || '') + ';disposition:' + (response.headers.get('content-disposition') ? 'present' : 'absent')
        }), error => emit({event:'fetch.failure', url:clean(input?.url || input), detail:String(error?.name || 'error')}));
        return result;
      };
      const oldOpen = XMLHttpRequest.prototype.open, oldSend = XMLHttpRequest.prototype.send;
      XMLHttpRequest.prototype.open = function(method, url) { this.__hdm = String(method || 'GET').toUpperCase(); this.__hdu = clean(url); return oldOpen.apply(this, arguments); };
      XMLHttpRequest.prototype.send = function() { emit({event:'xhr.request', method:this.__hdm || 'GET', url:this.__hdu || ''}); return oldSend.apply(this, arguments); };
      addEventListener('submit', e => { const f=e.target; if (!(f instanceof HTMLFormElement)) return; let keys=[]; try { keys=[...new Set([...new FormData(f).keys()])]; } catch (_) {} emit({event:'form.submit', method:String(f.method||'GET').toUpperCase(), url:clean(f.action||location.href), detail:'fields:'+keys.join(',')}); }, true);
      addEventListener('click', e => { const a=e.target?.closest?.('a'); if (a) emit({event:'anchor.click', method:'GET', url:clean(a.href), detail:'scheme:' + String(a.href).split(':')[0] + ';download:' + (a.hasAttribute('download') ? 'present' : 'absent')}); }, true);
      const oldWindowOpen = window.open;
      if (oldWindowOpen) window.open = function(url) { emit({event:'window.open', method:'GET', url:clean(url)}); return oldWindowOpen.apply(this, arguments); };
      const oldObjectURL = URL.createObjectURL;
      if (oldObjectURL) URL.createObjectURL = function(object) { const value=oldObjectURL.apply(this, arguments); emit({event:'blob.url-created', detail:'type:' + (object?.type || '') + ';size:' + (object?.size ?? 'unknown')}); return value; };
    })();
    """#
}

enum FileCheck: Sendable { case intact, damaged(String), unchecked }

enum TransferOutcome: Sendable { case verified, keptChecksumDiffers, failed, linkRejected, cancelled }

struct TransferResult: Sendable {
    var outcome: TransferOutcome
    var message: String?
    var savedAs: URL?
}

/// Hands the URLSession task of one transfer to the caller (for progress and cancel).
private final class TaskTracker: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    let onCreate: @Sendable (URLSessionTask) -> Void
    init(_ onCreate: @escaping @Sendable (URLSessionTask) -> Void) { self.onCreate = onCreate }
    func urlSession(_ session: URLSession, didCreateTask task: URLSessionTask) { onCreate(task) }
}


private enum TransferError: LocalizedError {
    case badStatus, linkRejected, htmlResponse, emptyFile, sizeMismatch, checksumMismatch
    case incomplete(received: Int64, announced: Int64)
    case damaged(String)
    var errorDescription: String? {
        switch self {
        case .badStatus: "The CDN returned an unsuccessful status."
        case .linkRejected: "The CDN rejected the link; it has probably expired."
        case .htmlResponse: "The response was HTML instead of the selected file."
        case .emptyFile: "The downloaded file was empty."
        case .sizeMismatch: "The downloaded size did not match the authorized file."
        case .incomplete(let received, let announced): "The download stopped short (\(received) of \(announced) bytes)."
        case .damaged(let why): "The file differs from Humble's listing and failed its own check (\(why))."
        case .checksumMismatch: "The downloaded file's MD5 did not match Humble's."
        }
    }
}

enum Sanitizer {
    static func endpoint(_ url: URL) -> String { var p = URLComponents(url: url, resolvingAgainstBaseURL: false); p?.query = nil; p?.fragment = nil; return p?.string ?? "Redacted URL" }
    static func path(_ url: URL) -> String { "/" + url.path.split(separator: "/").map { $0.count > 24 ? "[redacted]" : String($0) }.joined(separator: "/") }
    static func detail(_ value: String?) -> String? { value.map { $0.count > 300 ? String($0.prefix(300)) + "…" : $0 } }
    /// Error text without any URL, so signed links never reach the log or status line.
    static func error(_ error: Error) -> String {
        error.localizedDescription.replacingOccurrences(of: #"https?://\S+"#, with: "[link]", options: .regularExpression)
    }
    static func filename(_ value: String) -> String { let v = value.replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ":", with: "-"); return v.isEmpty || v == "." || v == ".." ? "download" : v }
}
