import Foundation
import Observation
import HumbleCore

/// Runs the download queue (D-0012). Links are fetched one at a time on the bundle's page in
/// the retained browser, as soon as files are added, so the browser is free again quickly.
/// Transfers then run up to `limit` at once. Progress is read from each URLSession task twice
/// a second. Everything here runs on the main actor; the waiting happens in URLSession.
@MainActor @Observable
final class Downloader {
    private(set) var queue = DownloadQueueState()
    /// Bytes per second over the last few seconds (0 when idle).
    private(set) var speed: Double = 0
    /// The bundle folder files were last added to, for Show in Finder.
    private(set) var lastFolder: URL?
    var limit = 3

    /// True while the user is using the browser (steps 1–2): the queue must not navigate it.
    @ObservationIgnored var browserInUse: () -> Bool = { false }
    @ObservationIgnored private let session: HumbleSession
    @ObservationIgnored private var urlTasks: [UUID: URLSessionTask] = [:]
    @ObservationIgnored private var transfers: [UUID: (token: UUID, task: Task<Void, Never>)] = [:]
    /// The bundle page whose format buttons were seen ready, so links can be requested there.
    @ObservationIgnored private var readyBundle: String?
    /// Links older than this are fetched again before their transfer starts.
    static let linkFreshness: TimeInterval = 30 * 60
    @ObservationIgnored private var linkLoop: Task<Void, Never>?
    @ObservationIgnored private var linkLoopToken: UUID?
    @ObservationIgnored private var ticker: Task<Void, Never>?
    @ObservationIgnored private var lastSample: (time: Date, bytes: Int64)?

    init(session: HumbleSession) {
        self.session = session
        session.onBundlePage = { [weak self] in self?.pump() }
    }

    var isBusy: Bool { queue.isBusy }
    var totals: QueueTotals { queue.totals }
    var items: [QueueItem] { queue.items }

    /// Seconds left at the current speed, when it can be estimated.
    var secondsLeft: Double? {
        let totals = queue.totals
        guard speed > 1, totals.bytesTotal > totals.bytesDone else { return nil }
        return Double(totals.bytesTotal - totals.bytesDone) / speed
    }

    // MARK: Adding and controlling

    /// Adds the ticked files of a bundle into `<parent>/<bundle title>/`. Returns how many were
    /// added (files already queued or downloaded are skipped), or nil when the folder can't be used.
    @discardableResult
    func add(_ selections: [Selection], from inventory: BundleInventory, bundlePage: URL?, into parent: URL) -> Int? {
        if inventory.id != SampleBundle.id {   // the simulated sample needs no folder access
            session.setDestination(parent)
            guard session.problem == nil else { return nil }
        }
        let folder = parent.appendingPathComponent(Sanitizer.filename(inventory.title), isDirectory: true)
        do {
            // The simulated sample writes nothing, not even its folder.
            if inventory.id != SampleBundle.id {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            }
        } catch {
            session.problem = "Could not create the folder for this bundle: \(Sanitizer.error(error))"
            return nil
        }
        let new = selections.flatMap { selection in
            selection.selectedVariants.map {
                QueueItem(bundleID: inventory.id, bundleTitle: inventory.title, bundlePage: bundlePage, product: selection.product, variant: $0, folder: folder)
            }
        }
        let added = queue.enqueue(new)
        lastFolder = folder
        pump()
        return added
    }

    /// Stops everything still to do: links being fetched, waiting files and active transfers.
    func stopAll() {
        queue.cancelPending()
        for task in urlTasks.values { task.cancel() }
        for entry in transfers.values { entry.task.cancel() }
        linkLoop?.cancel()
        linkLoop = nil
        session.cancelPendingLink()
    }

    /// Stops one file (waiting or downloading).
    func cancel(_ id: QueueItem.ID) {
        guard let item = queue[id], item.state.isPending else { return }
        urlTasks[id]?.cancel()
        transfers[id]?.task.cancel()
        let wasGettingLink = item.state == .gettingLink
        queue.update(id) { $0.state = .cancelled; $0.link = nil }
        if wasGettingLink { session.cancelPendingLink(keepLateLinks: true) }
    }

    func retryFailed() {
        if queue.retryFailed() > 0 { pump() }
    }

    func retry(_ id: QueueItem.ID) {
        guard let item = queue[id], item.state == .failed || item.state == .cancelled else { return }
        queue.update(id) {
            $0.state = .needsLink; $0.link = nil; $0.linkFetchedAt = nil
            $0.bytesReceived = 0; $0.bytesExpected = nil; $0.linkRetries = 0; $0.message = nil
        }
        pump()
    }

    func clearFinished() { queue.clearFinished() }
    /// Removes a finished, failed or stopped file from the list.
    func remove(_ id: QueueItem.ID) { queue.remove(id) }

    /// Moves the queue forward: starts transfers for files with links, fetches links where
    /// possible, and keeps progress updating. Safe to call any time.
    func pump() {
        startTransfers()
        if linkLoop == nil, queue.items.contains(where: { $0.state == .needsLink }) {
            let token = UUID()
            linkLoopToken = token
            linkLoop = Task { [weak self] in
                await self?.fetchLinks()
                if self?.linkLoopToken == token { self?.linkLoop = nil }
            }
        }
        session.expectingLinks = queue.isBusy
        if ticker == nil, queue.activeCount > 0 {
            ticker = Task { [weak self] in
                while let self, !Task.isCancelled, self.queue.activeCount > 0 {
                    self.sampleProgress()
                    try? await Task.sleep(for: .milliseconds(500))
                }
                if self?.speed != 0 { self?.speed = 0 }
                self?.lastSample = nil
                self?.ticker = nil
            }
        }
    }

    // MARK: Links

    /// Fetches links one at a time for files of the bundle the browser shows. When the
    /// remaining files belong to another bundle (a retry after its link expired), opens that
    /// bundle's page, but only while the user isn't using the browser.
    private func fetchLinks() async {
        while !Task.isCancelled {
            // Simulated sample files get a placeholder link at once; they never touch Humble.
            if let sample = queue.items.first(where: { $0.state == .needsLink && $0.bundleID == SampleBundle.id }) {
                try? await Task.sleep(for: .milliseconds(250))
                queue.update(sample.id) {
                    $0.state = .ready; $0.message = nil; $0.linkFetchedAt = Date()
                    $0.link = URL(string: "https://example.invalid/simulated/\(sample.variant.fileName ?? "file")")
                }
                startTransfers()
                continue
            }
            if let bundleID = session.isOnBundlePage ? session.currentBundleID : nil,
               let item = queue.nextNeedingLink(inBundle: bundleID) {
                // The page may still be loading: wait for its format buttons before clicking.
                if readyBundle != bundleID {
                    let userIsHere = browserInUse()
                    switch await session.openBundlePage(nil, bundleID: bundleID, abort: { [weak self] in
                        guard let self else { return true }
                        return self.session.currentBundleID != bundleID || (!userIsHere && self.browserInUse())
                    }) {
                    case .ready: readyBundle = bundleID
                    case .signedOut: markWaiting(bundleID, "Sign in to Humble again to continue."); return
                    case .aborted: continue   // the page changed; look again
                    case .timedOut: markWaiting(bundleID, "Humble's page didn't show this bundle's formats. Open the bundle again to continue."); return
                    }
                }
                await fetchLink(for: item)
                continue
            }
            readyBundle = nil
            guard let next = queue.firstBundleNeedingLink else { return }
            if browserInUse() {
                markWaiting(next.id, "Waiting until you're back in the download list.")
                return   // resumes via pump() when the browser is free or shows this bundle
            }
            switch await session.openBundlePage(next.page, bundleID: next.id, abort: { [weak self] in self?.browserInUse() ?? true }) {
            case .ready: readyBundle = next.id
            case .aborted: markWaiting(next.id, "Waiting until you're back in the download list."); return
            case .signedOut: markWaiting(next.id, "Sign in to Humble again to continue."); return
            case .timedOut:
                for item in queue.items where item.bundleID == next.id && item.state == .needsLink {
                    queue.update(item.id) { $0.state = .failed; $0.message = "Couldn't open this bundle's page on Humble to get a fresh link." }
                }
            }
        }
    }

    /// Explains why files are waiting for their links.
    private func markWaiting(_ bundleID: String, _ reason: String) {
        for item in queue.items where item.bundleID == bundleID && item.state == .needsLink && item.message != reason {
            queue.update(item.id) { $0.message = reason }
        }
    }

    private func fetchLink(for item: QueueItem) async {
        guard let fileName = item.variant.fileName else {
            queue.update(item.id) { $0.state = .failed; $0.message = "Humble doesn't list a file name for this format." }
            return
        }
        queue.update(item.id) { $0.state = .gettingLink; $0.message = nil }
        let link = await session.requestSignedLink(productID: item.product.id, buttonLabel: item.variant.qualityLabel ?? item.variant.format.label, fileName: fileName,
                                                   stillWanted: { [weak self] in self?.queue[item.id]?.state == .gettingLink })
        guard queue[item.id]?.state == .gettingLink else { return }   // cancelled meanwhile
        if let link, (link.lastPathComponent.removingPercentEncoding ?? link.lastPathComponent) == fileName {
            queue.update(item.id) { $0.state = .ready; $0.link = link; $0.linkFetchedAt = Date() }
            startTransfers()
        } else {
            queue.update(item.id) { $0.state = .failed; $0.message = "Humble's page didn't provide a download link for this file." }
        }
    }

    // MARK: Transfers

    private func startTransfers() {
        for item in queue.toStart(limit: limit) {
            guard let link = item.link else { continue }
            if let fetched = item.linkFetchedAt, Date().timeIntervalSince(fetched) > Self.linkFreshness {
                queue.update(item.id) { $0.state = .needsLink; $0.link = nil; $0.linkFetchedAt = nil }
                continue   // refetched by the link loop (pump below)
            }
            queue.update(item.id) { $0.state = .downloading; $0.bytesReceived = 0 }
            let id = item.id, token = UUID()
            if item.bundleID == SampleBundle.id {
                transfers[id] = (token, Task { [weak self] in await self?.simulateTransfer(item, token: token) })
                continue
            }
            let task = Task { [weak self] in
                guard let self else { return }
                let result = await session.transfer(
                    link, filename: item.variant.fileName ?? link.lastPathComponent, into: item.folder,
                    expectedBytes: item.variant.fileSize, expectedMD5: item.variant.md5,
                    onTask: { [weak self] task in
                        // The task can arrive after a fast transfer finished or was stopped.
                        guard let self, self.transfers[id]?.token == token, self.queue[id]?.state.isActive == true else { return }
                        self.urlTasks[id] = task
                    },
                    onChecking: { [weak self] in
                        guard self?.transfers[id]?.token == token else { return }
                        self?.queue.update(id) { if $0.state.isActive { $0.state = .checking } }
                    })
                finish(id, token: token, with: result)
            }
            transfers[id] = (token, task)
        }
    }

    /// Simulated download for the sample bundle: progress at about 40 MB/s, no network and no file.
    /// One product ends with a note and one with a failure, so every state can be shown.
    private func simulateTransfer(_ item: QueueItem, token: UUID) async {
        let size = max(item.variant.fileSize ?? 1_000_000, 1)
        let step = Int64(40_000_000 / 4)
        var received: Int64 = 0
        let failAt = item.product.id == SampleBundle.simulatedFailureProductID ? size / 3 : Int64.max
        while received < size {
            try? await Task.sleep(for: .milliseconds(250))
            if Task.isCancelled { finish(item.id, token: token, with: TransferResult(outcome: .cancelled)); return }
            received = min(size, received + step)
            if received >= failAt {
                finish(item.id, token: token, with: TransferResult(outcome: .failed, message: "Simulated failure: the download stopped partway."))
                return
            }
            queue.update(item.id) { $0.bytesReceived = received; $0.bytesExpected = size }
        }
        if item.product.id == SampleBundle.simulatedWarningProductID {
            queue.update(item.id) { $0.state = .checking }
            try? await Task.sleep(for: .milliseconds(600))
            finish(item.id, token: token, with: TransferResult(outcome: .keptChecksumDiffers,
                   message: "Simulated: complete and intact, but differs from Humble's listing (MD5)."))
        } else {
            finish(item.id, token: token, with: TransferResult(outcome: .verified))
        }
    }

    private func finish(_ id: QueueItem.ID, token: UUID, with result: TransferResult) {
        guard transfers[id]?.token == token else { return }   // a newer transfer of this file is running
        urlTasks[id] = nil
        transfers[id] = nil
        guard let item = queue[id], item.state.isActive else { pump(); return }   // cancelled meanwhile
        switch result.outcome {
        case .verified:
            queue.update(id) { $0.state = .done; $0.savedAs = result.savedAs; $0.link = nil; $0.message = nil }
        case .keptChecksumDiffers:
            queue.update(id) { $0.state = .warning; $0.savedAs = result.savedAs; $0.link = nil; $0.message = result.message }
        case .failed:
            queue.update(id) { $0.state = .failed; $0.link = nil; $0.message = result.message }
        case .linkRejected:
            queue.update(id) { $0.message = result.message }
            queue.linkRejected(id, reason: result.message)
        case .cancelled:
            queue.update(id) { $0.state = .cancelled; $0.link = nil }
        }
        pump()
    }

    // MARK: Progress

    private func sampleProgress() {
        for (id, task) in urlTasks {
            let received = task.countOfBytesReceived
            let expected = task.countOfBytesExpectedToReceive
            guard let item = queue[id], item.state == .downloading,
                  item.bytesReceived != received || (expected > 0 && item.bytesExpected != expected) else { continue }
            queue.update(id) {
                $0.bytesReceived = received
                if expected > 0 { $0.bytesExpected = expected }
            }
        }
        let now = Date(), done = queue.totals.bytesDone
        if let last = lastSample, now.timeIntervalSince(last.time) > 0.2 {
            let instant = max(0, Double(done - last.bytes) / now.timeIntervalSince(last.time))
            speed = speed == 0 ? instant : speed * 0.7 + instant * 0.3
        }
        lastSample = (now, done)
    }
}

extension QueueItemState {
    var label: String {
        switch self {
        case .needsLink: "Waiting for link"
        case .gettingLink: "Getting link"
        case .ready: "Queued"
        case .downloading: "Downloading"
        case .checking: "Checking"
        case .done: "Downloaded"
        case .warning: "Downloaded, see note"
        case .failed: "Failed"
        case .cancelled: "Stopped"
        }
    }
    var symbol: String {
        switch self {
        case .needsLink, .ready: "clock"
        case .gettingLink, .downloading: "arrow.down.circle"
        case .checking: "checkmark.circle.badge.questionmark"
        case .done: "checkmark.circle.fill"
        case .warning: "exclamationmark.circle.fill"
        case .failed: "xmark.octagon.fill"
        case .cancelled: "stop.circle"
        }
    }
    /// Lower is more urgent: picks a product's row state from its files.
    var priority: Int {
        switch self {
        case .failed: 0
        case .downloading, .checking, .gettingLink: 1
        case .needsLink, .ready: 2
        case .cancelled: 3
        case .warning: 4
        case .done: 5
        }
    }
}
