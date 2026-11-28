import Foundation
import Observation
import WebKit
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
final class HumbleSession: NSObject, WKNavigationDelegate, WKDownloadDelegate, WKScriptMessageHandler {
    var captures: [CapturedDownload] = []
    var diagnostics: [DiagnosticEvent] = []
    var status = "Open Humble and sign in."
    var state: HumbleSessionState = .uninitialized
    var bundlePageURL: URL?
    var destinationFolder: URL?
    var diagnosticRecording = true
    @ObservationIgnored private(set) var webView: WKWebView!
    @ObservationIgnored private var scopedDestination: URL?
    @ObservationIgnored private var activeDownloads: [ObjectIdentifier: WKDownload] = [:]

    override init() {
        super.init()
        let content = WKUserContentController()
        content.add(self, name: "humbleDiagnostics")
        content.addUserScript(WKUserScript(source: Self.instrumentation, injectionTime: .atDocumentStart, forMainFrameOnly: false))
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        configuration.userContentController = content
        let browser = WKWebView(frame: .zero, configuration: configuration)
        browser.navigationDelegate = self
        browser.allowsMagnification = true
#if DEBUG
        browser.isInspectable = true
#endif
        webView = browser
        state = .loading
        browser.load(URLRequest(url: URL(string: "https://www.humblebundle.com/home/library")!))
    }

    deinit {
        scopedDestination?.stopAccessingSecurityScopedResource()
    }

    func clearDiagnostics() { diagnostics.removeAll(); captures.removeAll() }

    func setDestination(_ url: URL) {
        scopedDestination?.stopAccessingSecurityScopedResource()
        scopedDestination = url.startAccessingSecurityScopedResource() ? url : nil
        destinationFolder = url
        status = "Downloads will be saved to \(url.lastPathComponent)."
        record("destination.selected", detail: url.lastPathComponent)
    }

    func importVisibleDocument(onInventory: @escaping @MainActor (BundleInventory) -> Void) {
        status = "Reading the visible bundle…"
        webView.evaluateJavaScript("document.documentElement.outerHTML") { [weak self] value, error in
            guard let self, error == nil, let html = value as? String else {
                Task { @MainActor in self?.status = "Could not read this page." }; return
            }
            Task.detached {
                do {
                    let inventory = try HumbleHTMLParser().parse(html: html, sourceFilename: "Live Humble Library")
                    await onInventory(inventory)
                    await MainActor.run { self.status = "Loaded \(inventory.products.count) products; browser retained." }
                } catch { await MainActor.run { self.status = "No bundle items found yet." } }
            }
        }
    }

    func beginAutomatedDownloads(_ selections: [Selection], destination: URL) {
        setDestination(destination)
        let plan = selections.compactMap { selection -> PlannedDownload? in
            let formats = selection.selectedVariants.map { $0.format.label }
            return formats.isEmpty ? nil : PlannedDownload(title: selection.product.title, formats: formats)
        }
        guard let first = plan.first, let data = try? JSONEncoder().encode(first), let json = String(data: data, encoding: .utf8) else { return }
        status = "Resolving one selected authorization against the retained page…"
        let script = """
        (() => {
          const item = \(json), norm = s => (s || '').replace(/\\s+/g, ' ').trim().toLowerCase();
          const title = [...document.querySelectorAll('div')].find(e => norm(e.textContent) === norm(item.title));
          if (!title) return { error: 'title-not-found' };
          for (let box = title, depth = 0; box && depth < 12; box = box.parentElement, depth++) {
            const button = [...box.querySelectorAll('button')].find(b => norm(b.textContent).startsWith(norm(item.formats[0])));
            if (!button) continue;
            let fiber = button[Object.keys(button).find(k => k.startsWith('__reactFiber'))];
            for (let level = 0; fiber && level < 20; level++, fiber = fiber.return) {
              const signed = fiber.memoizedProps?.entitlement?.signedUrls?.signedUrls;
              if (!signed) continue;
              const urls = [], seen = new WeakSet();
              const collect = value => {
                if (!value) return;
                if (typeof value === 'string') { if (value.startsWith('https://cdn.humble.com/') && !value.includes('.torrent')) urls.push(value); return; }
                if (typeof value !== 'object' || seen.has(value)) return;
                seen.add(value); Object.values(value).forEach(collect);
              };
              collect(signed);
              const wanted = norm(item.formats[0]);
              const url = urls.find(value => value.toLowerCase().split('?')[0].endsWith('.' + wanted)) || urls[0];
              if (url) return { url, filename: new URL(url).pathname.split('/').pop(), title: item.title, format: item.formats[0] };
            }
            return { error: 'signed-url-not-found' };
          }
          return { error: 'format-not-found' };
        })()
        """
        webView.evaluateJavaScript(script) { [weak self] result, error in
            Task { @MainActor in
                guard let self else { return }
                if let error { self.status = "Authorization failed: \(error.localizedDescription)"; return }
                guard let value = result as? [String: Any], let rawURL = value["url"] as? String, let url = URL(string: rawURL) else {
                    self.status = "Authorization failed: \((result as? [String: Any])?["error"] as? String ?? "unknown")."
                    return
                }
                let filename = value["filename"] as? String ?? url.lastPathComponent
                self.record("authorization.resolved", url: url, detail: Sanitizer.filename(filename))
                self.transferSignedURL(url, filename: filename)
            }
        }
    }

    /// D2-only control: chooses the smallest EPUB visible on the live page and
    /// proves the signed-URL/native-transfer path without downloading a bundle.
    func downloadSmallestVisibleEPUB() {
        guard destinationFolder != nil else { status = "Choose a destination first."; return }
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
                self.transferSignedURL(url, filename: value["filename"] as? String ?? url.lastPathComponent, expectedBytes: (value["expectedBytes"] as? NSNumber)?.int64Value)
            }
        }
    }

    private func transferSignedURL(_ url: URL, filename: String, expectedBytes: Int64? = nil) {
        guard url.scheme == "https", url.host == "cdn.humble.com", let folder = destinationFolder else {
            status = "Refused an unexpected download destination."; return
        }
        status = "Downloading \(Sanitizer.filename(filename)) with native transfer…"
        Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                var request = URLRequest(url: url)
                request.httpShouldHandleCookies = false
                let (temporary, response) = try await URLSession.shared.download(for: request)
                guard let http = response as? HTTPURLResponse, http.statusCode == 200 else { throw TransferError.badStatus }
                guard response.mimeType?.lowercased().contains("html") != true else { throw TransferError.htmlResponse }
                let attributes = try FileManager.default.attributesOfItem(atPath: temporary.path)
                let bytes = (attributes[.size] as? NSNumber)?.int64Value ?? 0
                guard bytes > 0 else { throw TransferError.emptyFile }
                if let exact = response.expectedContentLength as Int64?, exact > 0, bytes != exact { throw TransferError.sizeMismatch }
                if let expectedBytes, expectedBytes > 0, abs(bytes - expectedBytes) > max(4096, expectedBytes / 50) { throw TransferError.sizeMismatch }
                let safe = Sanitizer.filename(filename)
                var finalURL = folder.appendingPathComponent(safe), suffix = 2
                while FileManager.default.fileExists(atPath: finalURL.path) {
                    let ext=finalURL.pathExtension, stem=finalURL.deletingPathExtension().lastPathComponent
                    finalURL=folder.appendingPathComponent("\(stem) \(suffix)"); if !ext.isEmpty { finalURL.appendPathExtension(ext) }; suffix += 1
                }
                try FileManager.default.moveItem(at: temporary, to: finalURL)
                self.status = "Verified \(safe) (\(ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)))."
                self.record("transfer.verified", detail: "\(safe);bytes:\(bytes)")
            } catch {
                self.status = "Transfer failed: \(error.localizedDescription)"
                self.record("transfer.failed", detail: error.localizedDescription)
            }
        }
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard diagnosticRecording, let body = message.body as? [String: Any] else { return }
        let url = (body["url"] as? String).flatMap(URL.init(string:))
        record(body["event"] as? String ?? "javascript.event", method: body["method"] as? String, url: url, detail: body["detail"] as? String)
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) { state = .loading; record("navigation.started", url: webView.url) }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard let url = webView.url else { return }
        bundlePageURL = url
        state = url.path.contains("login") ? .authenticationRequired : .authenticated
        status = state == .authenticated ? "Authenticated browser ready." : "Sign in to continue."
        record("navigation.finished", url: url)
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
    }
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
      const oldObjectURL = URL.createObjectURL;
      if (oldObjectURL) URL.createObjectURL = function(object) { const value=oldObjectURL.apply(this, arguments); emit({event:'blob.url-created', detail:'type:' + (object?.type || '') + ';size:' + (object?.size ?? 'unknown')}); return value; };
    })();
    """#
}

private enum TransferError: LocalizedError {
    case badStatus, htmlResponse, emptyFile, sizeMismatch
    var errorDescription: String? {
        switch self {
        case .badStatus: "The CDN returned an unsuccessful status."
        case .htmlResponse: "The response was HTML instead of the selected file."
        case .emptyFile: "The downloaded file was empty."
        case .sizeMismatch: "The downloaded size did not match the authorized file."
        }
    }
}

enum Sanitizer {
    static func endpoint(_ url: URL) -> String { var p = URLComponents(url: url, resolvingAgainstBaseURL: false); p?.query = nil; p?.fragment = nil; return p?.string ?? "Redacted URL" }
    static func path(_ url: URL) -> String { "/" + url.path.split(separator: "/").map { $0.count > 24 ? "[redacted]" : String($0) }.joined(separator: "/") }
    static func detail(_ value: String?) -> String? { value.map { $0.count > 300 ? String($0.prefix(300)) + "…" : $0 } }
    static func filename(_ value: String) -> String { let v = value.replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ":", with: "-"); return v.isEmpty || v == "." || v == ".." ? "download" : v }
}
