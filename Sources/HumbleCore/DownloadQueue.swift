import Foundation

/// Where one queued file stands.
public enum QueueItemState: String, Sendable, Equatable, Codable {
    /// Waiting for its signed link (fetched on its bundle's page).
    case needsLink
    case gettingLink
    /// Has a link; waiting for a free download slot.
    case ready
    case downloading
    case checking
    case done
    /// Downloaded and kept, with a warning (for example Humble's listing is out of date).
    case warning
    case failed
    case cancelled

    /// Still to finish: counts against "busy".
    public var isPending: Bool { [.needsLink, .gettingLink, .ready, .downloading, .checking].contains(self) }
    /// Using a download slot.
    public var isActive: Bool { self == .downloading || self == .checking }
    public var isFinished: Bool { self == .done || self == .warning }
}

/// One file in the download queue.
public struct QueueItem: Identifiable, Sendable, Equatable {
    public let id: UUID
    public let bundleID: String
    public let bundleTitle: String
    /// The bundle's page, to fetch a fresh link from.
    public let bundlePage: URL?
    public let product: Product
    public let variant: DownloadVariant
    /// The folder this file is saved into (the bundle's folder).
    public let folder: URL
    public var state: QueueItemState = .needsLink
    /// Signed link: in memory only, never encoded or logged.
    public var link: URL?
    public var linkFetchedAt: Date?
    public var bytesReceived: Int64 = 0
    /// Bytes the server announced for this transfer, when known.
    public var bytesExpected: Int64?
    /// Fresh links fetched after the CDN rejected one.
    public var linkRetries = 0
    /// What went wrong, or why it has a warning.
    public var message: String?
    /// Where the file was saved, once done.
    public var savedAs: URL?

    public init(id: UUID = UUID(), bundleID: String, bundleTitle: String, bundlePage: URL?, product: Product, variant: DownloadVariant, folder: URL) {
        self.id = id
        self.bundleID = bundleID
        self.bundleTitle = bundleTitle
        self.bundlePage = bundlePage
        self.product = product
        self.variant = variant
        self.folder = folder
    }

    /// Bytes this file counts for in totals: the announced size, else Humble's listed size.
    public var sizeForTotals: Int64 { bytesExpected ?? variant.fileSize ?? 0 }
    /// 0…1 while downloading, 1 when finished, nil when the size is unknown.
    public var fraction: Double? {
        if state.isFinished || state == .checking { return 1 }
        let total = sizeForTotals
        guard total > 0 else { return nil }
        return min(1, Double(bytesReceived) / Double(total))
    }
}

/// Counts and byte totals for the queue's status line and overall progress bar.
public struct QueueTotals: Sendable, Equatable {
    public var files = 0
    public var finished = 0
    public var warnings = 0
    public var failed = 0
    public var cancelled = 0
    public var pending = 0
    public var active = 0
    /// Bytes of every file that is pending or finished (failed and cancelled files are left out).
    public var bytesTotal: Int64 = 0
    /// Bytes received so far for those same files (finished files count in full).
    public var bytesDone: Int64 = 0
    public var fraction: Double { bytesTotal > 0 ? min(1, Double(bytesDone) / Double(bytesTotal)) : 0 }
}

/// The download queue's state and rules, free of networking so it can be tested.
/// The app drives it: it fetches links, runs transfers and reports back.
public struct DownloadQueueState: Sendable, Equatable {
    public private(set) var items: [QueueItem] = []
    /// How many fresh links a file gets after the CDN rejects one, before it fails.
    public static let maxLinkRetries = 2

    public init(items: [QueueItem] = []) { self.items = items }

    /// Adds files to the end of the queue. A file (same bundle and variant) that is already
    /// pending or finished is skipped; a failed or cancelled one is replaced by the new entry.
    /// Returns how many were added.
    @discardableResult
    public mutating func enqueue(_ new: [QueueItem]) -> Int {
        var added = 0
        for item in new {
            if let index = items.firstIndex(where: { $0.bundleID == item.bundleID && $0.variant.id == item.variant.id }) {
                let existing = items[index].state
                if existing.isPending || existing.isFinished { continue }
                items.remove(at: index)
            }
            items.append(item)
            added += 1
        }
        return added
    }

    public subscript(id: QueueItem.ID) -> QueueItem? { items.first { $0.id == id } }

    public mutating func update(_ id: QueueItem.ID, _ change: (inout QueueItem) -> Void) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        change(&items[index])
    }

    /// The first file that needs a link from this bundle's page, in queue order.
    public func nextNeedingLink(inBundle bundleID: String) -> QueueItem? {
        items.first { $0.state == .needsLink && $0.bundleID == bundleID }
    }

    /// The bundle of the first file still needing a link, if any (to visit its page).
    public var firstBundleNeedingLink: (id: String, page: URL?)? {
        items.first { $0.state == .needsLink }.map { ($0.bundleID, $0.bundlePage) }
    }

    public var activeCount: Int { items.filter(\.state.isActive).count }

    /// Ready files to start now, in queue order, so no more than `limit` are active.
    public func toStart(limit: Int) -> [QueueItem] {
        let free = max(0, limit - activeCount)
        return Array(items.filter { $0.state == .ready }.prefix(free))
    }

    /// The CDN rejected the link (expired) or the transfer stopped partway. The file goes back
    /// for a fresh link, or fails once it has used its retries, keeping `reason` as the message.
    /// Returns true when it was requeued.
    @discardableResult
    public mutating func linkRejected(_ id: QueueItem.ID, reason: String? = nil) -> Bool {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return false }
        if items[index].linkRetries < Self.maxLinkRetries {
            items[index].linkRetries += 1
            items[index].state = .needsLink
            items[index].link = nil
            items[index].linkFetchedAt = nil
            items[index].bytesReceived = 0
            items[index].bytesExpected = nil
            return true
        }
        items[index].state = .failed
        items[index].message = (reason.map { $0 + " " } ?? "") + "Tried \(Self.maxLinkRetries + 1) times."
        return false
    }

    /// Failed and cancelled files go back to the start: they get a fresh link and download again.
    @discardableResult
    public mutating func retryFailed() -> Int {
        var count = 0
        for index in items.indices where items[index].state == .failed || items[index].state == .cancelled {
            items[index].state = .needsLink
            items[index].link = nil
            items[index].linkFetchedAt = nil
            items[index].bytesReceived = 0
            items[index].bytesExpected = nil
            items[index].linkRetries = 0
            items[index].message = nil
            count += 1
        }
        return count
    }

    /// Stops everything not yet finished. Active transfers must also be cancelled by the caller.
    public mutating func cancelPending() {
        for index in items.indices where items[index].state.isPending {
            items[index].state = .cancelled
            items[index].link = nil
        }
    }

    /// Removes one file from the list, unless it is still pending (stop it first).
    public mutating func remove(_ id: QueueItem.ID) {
        items.removeAll { $0.id == id && !$0.state.isPending }
    }

    /// Removes finished files (done and warning) from the list.
    public mutating func clearFinished() {
        items.removeAll { $0.state.isFinished }
    }

    public var isBusy: Bool { items.contains { $0.state.isPending } }

    public var totals: QueueTotals {
        var totals = QueueTotals()
        for item in items {
            totals.files += 1
            switch item.state {
            case .done: totals.finished += 1
            case .warning: totals.finished += 1; totals.warnings += 1
            case .failed: totals.failed += 1
            case .cancelled: totals.cancelled += 1
            default: totals.pending += 1
            }
            if item.state.isActive { totals.active += 1 }
            guard item.state != .failed, item.state != .cancelled else { continue }
            totals.bytesTotal += item.sizeForTotals
            totals.bytesDone += item.state.isFinished || item.state == .checking ? item.sizeForTotals : min(item.bytesReceived, item.sizeForTotals)
        }
        return totals
    }

    /// The latest queue entry for this bundle's variant, for the product table's status column.
    public func latest(bundleID: String, variantID: String) -> QueueItem? {
        items.last { $0.bundleID == bundleID && $0.variant.id == variantID }
    }
}
