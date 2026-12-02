import Foundation
import Testing
@testable import HumbleCore

private let examplePage = URL(string: "https://www.humblebundle.com/home/library/example")!
private let exampleFolder = URL(string: "file:///tmp/example")!
private let exampleLink = URL(string: "https://downloads.example.invalid/example.epub")!

private func item(
    bundle: String = "example-bundle",
    variantID: String = "epub",
    size: Int64? = 100,
    state: QueueItemState = .needsLink,
    received: Int64 = 0,
    expected: Int64? = nil,
    link: URL? = nil,
    page: URL? = examplePage
) -> QueueItem {
    let variant = DownloadVariant(id: variantID, format: .epub, fileSize: size, sizeLabel: nil)
    let product = Product(id: "example-product", title: "Example Book", contentType: .book, variants: [variant])
    var item = QueueItem(
        bundleID: bundle,
        bundleTitle: "Example Bundle",
        bundlePage: page,
        product: product,
        variant: variant,
        folder: exampleFolder
    )
    item.state = state
    item.bytesReceived = received
    item.bytesExpected = expected
    item.link = link
    return item
}

private let pendingStates: [QueueItemState] = [.needsLink, .gettingLink, .ready, .downloading, .checking]

// MARK: - enqueue

@Test func enqueueAppendsInOrderAndReturnsCount() {
    let first = item(variantID: "epub")
    let second = item(variantID: "pdf")
    var queue = DownloadQueueState()

    let added = queue.enqueue([first, second])

    #expect(added == 2)
    #expect(queue.items.map(\.id) == [first.id, second.id])
}

@Test func enqueueSkipsDuplicateThatIsPendingOrFinished() {
    for state in pendingStates + [.done, .warning] {
        let original = item(state: state)
        var queue = DownloadQueueState(items: [original])

        let added = queue.enqueue([item(state: .needsLink)])

        #expect(added == 0, "state \(state) should block a duplicate")
        #expect(queue.items.map(\.id) == [original.id], "state \(state) should keep the original entry")
    }
}

@Test func enqueueReplacesFailedDuplicateWithNewEntry() {
    let old = item(state: .failed)
    let fresh = item()
    var queue = DownloadQueueState(items: [old])

    let added = queue.enqueue([fresh])

    #expect(added == 1)
    #expect(queue.items.map(\.id) == [fresh.id])
}

@Test func enqueueReplacesCancelledDuplicateAndAppendsAtEnd() {
    let cancelled = item(variantID: "epub", state: .cancelled)
    let other = item(variantID: "pdf", state: .done)
    let fresh = item(variantID: "epub")
    var queue = DownloadQueueState(items: [cancelled, other])

    let added = queue.enqueue([fresh])

    #expect(added == 1)
    #expect(queue.items.map(\.id) == [other.id, fresh.id])
}

@Test func enqueueTreatsSameVariantInDifferentBundleAsNewFile() {
    let first = item(bundle: "bundle-one", variantID: "epub")
    let second = item(bundle: "bundle-two", variantID: "epub")
    var queue = DownloadQueueState(items: [first])

    let added = queue.enqueue([second])

    #expect(added == 1)
    #expect(queue.items.map(\.id) == [first.id, second.id])
}

// MARK: - link lookups

@Test func nextNeedingLinkReturnsFirstNeedingItemInBundle() {
    let otherBundle = item(bundle: "bundle-two", variantID: "epub")
    let ready = item(bundle: "bundle-one", variantID: "pdf", state: .ready)
    let wanted = item(bundle: "bundle-one", variantID: "epub")
    let later = item(bundle: "bundle-one", variantID: "mobi")
    let queue = DownloadQueueState(items: [otherBundle, ready, wanted, later])

    #expect(queue.nextNeedingLink(inBundle: "bundle-one")?.id == wanted.id)
}

@Test func nextNeedingLinkIsNilWhenBundleHasNothingWaiting() {
    let queue = DownloadQueueState(items: [
        item(bundle: "bundle-one", state: .gettingLink),
        item(bundle: "bundle-two", state: .needsLink)
    ])

    #expect(queue.nextNeedingLink(inBundle: "bundle-one") == nil)
}

@Test func firstBundleNeedingLinkReturnsBundleAndPageOfFirstWaitingItem() {
    let page = URL(string: "https://www.humblebundle.com/home/library/second")!
    let queue = DownloadQueueState(items: [
        item(bundle: "bundle-one", state: .ready),
        item(bundle: "bundle-two", state: .needsLink, page: page),
        item(bundle: "bundle-three", state: .needsLink)
    ])

    let first = queue.firstBundleNeedingLink
    #expect(first?.id == "bundle-two")
    #expect(first?.page == page)
}

@Test func firstBundleNeedingLinkIsNilWhenNothingWaits() {
    let queue = DownloadQueueState(items: [item(state: .done), item(state: .ready)])
    #expect(queue.firstBundleNeedingLink == nil)
}

// MARK: - starting

@Test func toStartReturnsReadyItemsInOrderUpToFreeSlots() {
    let active = item(variantID: "a", state: .downloading)
    let first = item(variantID: "b", state: .ready)
    let second = item(variantID: "c", state: .ready)
    let third = item(variantID: "d", state: .ready)
    let queue = DownloadQueueState(items: [active, first, second, third])

    #expect(queue.toStart(limit: 2).map(\.id) == [first.id])
    #expect(queue.toStart(limit: 3).map(\.id) == [first.id, second.id])
}

@Test func toStartIsEmptyWhenSlotsAreFull() {
    let queue = DownloadQueueState(items: [
        item(variantID: "a", state: .downloading),
        item(variantID: "b", state: .checking),
        item(variantID: "c", state: .ready)
    ])

    #expect(queue.toStart(limit: 2).isEmpty)
}

@Test func activeCountCountsDownloadingAndChecking() {
    let queue = DownloadQueueState(items: [
        item(variantID: "a", state: .downloading),
        item(variantID: "b", state: .checking),
        item(variantID: "c", state: .ready),
        item(variantID: "d", state: .done)
    ])

    #expect(queue.activeCount == 2)
}

// MARK: - linkRejected

@Test func firstLinkRejectionRequeuesItemForFreshLink() {
    let rejected = item(state: .downloading, received: 50, expected: 200, link: exampleLink)
    var queue = DownloadQueueState(items: [rejected])

    let requeued = queue.linkRejected(rejected.id)

    #expect(requeued == true)
    let after = queue[rejected.id]
    #expect(after?.state == .needsLink)
    #expect(after?.link == nil)
    #expect(after?.linkFetchedAt == nil)
    #expect(after?.bytesReceived == 0)
    #expect(after?.bytesExpected == nil)
    #expect(after?.linkRetries == 1)
}

@Test func linkRejectionFailsItemAfterItsRetries() {
    let rejected = item(state: .downloading, link: exampleLink)
    var queue = DownloadQueueState(items: [rejected])

    for attempt in 1...DownloadQueueState.maxLinkRetries {
        #expect(queue.linkRejected(rejected.id) == true, "rejection \(attempt) should requeue")
        #expect(queue[rejected.id]?.state == .needsLink)
    }
    let requeued = queue.linkRejected(rejected.id, reason: "The download stopped partway.")

    #expect(requeued == false)
    let after = queue[rejected.id]
    #expect(after?.state == .failed)
    #expect(after?.message?.hasPrefix("The download stopped partway.") == true)
}

@Test func linkRejectionOfUnknownIDReturnsFalse() {
    var queue = DownloadQueueState(items: [item()])
    let before = queue

    #expect(queue.linkRejected(UUID()) == false)
    #expect(queue == before)
}

// MARK: - retryFailed

@Test func retryFailedRequeuesFailedAndCancelledOnly() {
    let failed = item(variantID: "a", state: .failed, received: 5, link: exampleLink)
    let cancelled = item(variantID: "b", state: .cancelled)
    let done = item(variantID: "c", state: .done)
    let ready = item(variantID: "d", state: .ready)
    var queue = DownloadQueueState(items: [failed, cancelled, done, ready])
    queue.update(failed.id) { $0.linkRetries = 1; $0.message = "Old error" }

    let count = queue.retryFailed()

    #expect(count == 2)
    let retried = queue[failed.id]
    #expect(retried?.state == .needsLink)
    #expect(retried?.link == nil)
    #expect(retried?.bytesReceived == 0)
    #expect(retried?.linkRetries == 0)
    #expect(retried?.message == nil)
    #expect(queue[cancelled.id]?.state == .needsLink)
    #expect(queue[done.id]?.state == .done)
    #expect(queue[ready.id]?.state == .ready)
}

// MARK: - cancelPending and clearFinished

@Test func cancelPendingCancelsEveryPendingItemAndClearsLink() {
    let pending = pendingStates.enumerated().map { index, state in
        item(variantID: "p\(index)", state: state, link: exampleLink)
    }
    let done = item(variantID: "done", state: .done)
    let warning = item(variantID: "warning", state: .warning)
    let failed = item(variantID: "failed", state: .failed)
    var queue = DownloadQueueState(items: pending + [done, warning, failed])

    queue.cancelPending()

    for original in pending {
        #expect(queue[original.id]?.state == .cancelled)
        #expect(queue[original.id]?.link == nil)
    }
    #expect(queue[done.id]?.state == .done)
    #expect(queue[warning.id]?.state == .warning)
    #expect(queue[failed.id]?.state == .failed)
}

@Test func clearFinishedRemovesOnlyDoneAndWarning() {
    let done = item(variantID: "a", state: .done)
    let warning = item(variantID: "b", state: .warning)
    let failed = item(variantID: "c", state: .failed)
    let waiting = item(variantID: "d", state: .needsLink)
    var queue = DownloadQueueState(items: [done, warning, failed, waiting])

    queue.clearFinished()

    #expect(queue.items.map(\.id) == [failed.id, waiting.id])
}

// MARK: - isBusy

@Test func isBusyOnlyWhenSomethingIsPending() {
    #expect(DownloadQueueState(items: [item(state: .done), item(variantID: "b", state: .failed), item(variantID: "c", state: .cancelled)]).isBusy == false)
    #expect(DownloadQueueState(items: [item(state: .done), item(variantID: "b", state: .needsLink)]).isBusy == true)
    #expect(DownloadQueueState().isBusy == false)
}

// MARK: - totals

@Test func totalsCountStatesAndBytes() {
    let queue = DownloadQueueState(items: [
        item(variantID: "done", size: 100, state: .done),
        item(variantID: "warning", size: 50, state: .warning),
        item(variantID: "failed", size: 1_000, state: .failed),
        item(variantID: "cancelled", size: 2_000, state: .cancelled),
        item(variantID: "downloading", size: 400, state: .downloading, received: 100),
        item(variantID: "checking", size: 200, state: .checking),
        item(variantID: "waiting", size: 300, state: .needsLink)
    ])

    let totals = queue.totals

    #expect(totals.files == 7)
    #expect(totals.finished == 2)
    #expect(totals.warnings == 1)
    #expect(totals.failed == 1)
    #expect(totals.cancelled == 1)
    #expect(totals.pending == 3)
    #expect(totals.active == 2)
    // failed and cancelled files are left out of both byte totals
    #expect(totals.bytesTotal == 100 + 50 + 400 + 200 + 300)
    #expect(totals.bytesDone == 100 + 50 + 100 + 200 + 0)
    #expect(abs(totals.fraction - Double(450) / Double(1_050)) < 1e-9)
}

@Test func totalsCapBytesDoneAtFileSize() {
    let queue = DownloadQueueState(items: [item(size: 100, state: .downloading, received: 150)])

    #expect(queue.totals.bytesDone == 100)
    #expect(queue.totals.bytesTotal == 100)
    #expect(queue.totals.fraction == 1)
}

@Test func totalsUseAnnouncedSizeOverListedSize() {
    let queue = DownloadQueueState(items: [
        item(size: 1_000, state: .downloading, received: 100, expected: 400)
    ])

    #expect(queue.items[0].sizeForTotals == 400)
    #expect(queue.totals.bytesTotal == 400)
    #expect(queue.totals.bytesDone == 100)
    #expect(abs(queue.totals.fraction - 0.25) < 1e-9)
}

@Test func totalsFractionIsZeroWhenNothingHasASize() {
    let empty = DownloadQueueState()
    #expect(empty.totals.fraction == 0)

    let unknown = DownloadQueueState(items: [item(size: nil, state: .needsLink)])
    #expect(unknown.totals.bytesTotal == 0)
    #expect(unknown.totals.fraction == 0)
}

// MARK: - QueueItem.fraction

@Test func itemFractionIsNilWhenSizeUnknownAndNotFinished() {
    #expect(item(size: nil, state: .needsLink).fraction == nil)
    #expect(item(size: nil, state: .downloading, received: 10).fraction == nil)
}

@Test func itemFractionFollowsBytesWhileDownloadingAndCapsAtOne() {
    #expect(item(size: 200, state: .downloading, received: 50).fraction == 0.25)
    #expect(item(size: 200, state: .downloading, received: 300).fraction == 1)
    #expect(item(size: 100, state: .ready, received: 0).fraction == 0)
}

@Test func itemFractionIsOneWhenFinishedOrChecking() {
    #expect(item(size: nil, state: .done).fraction == 1)
    #expect(item(size: 100, state: .warning).fraction == 1)
    #expect(item(size: nil, state: .checking).fraction == 1)
}

// MARK: - latest

@Test func latestReturnsLastMatchingEntry() {
    let older = item(bundle: "bundle-one", variantID: "epub", state: .failed)
    let newer = item(bundle: "bundle-one", variantID: "epub", state: .needsLink)
    let otherVariant = item(bundle: "bundle-one", variantID: "pdf")
    let queue = DownloadQueueState(items: [older, otherVariant, newer])

    #expect(queue.latest(bundleID: "bundle-one", variantID: "epub")?.id == newer.id)
    #expect(queue.latest(bundleID: "bundle-one", variantID: "mobi") == nil)
    #expect(queue.latest(bundleID: "bundle-two", variantID: "epub") == nil)
}

// MARK: - update

@Test func updateChangesMatchingItemOnly() {
    let target = item(variantID: "a")
    let other = item(variantID: "b")
    var queue = DownloadQueueState(items: [target, other])

    queue.update(target.id) { $0.state = .done; $0.savedAs = exampleFolder }

    #expect(queue[target.id]?.state == .done)
    #expect(queue[target.id]?.savedAs == exampleFolder)
    #expect(queue[other.id] == other)
}

@Test func updateIgnoresUnknownID() {
    var queue = DownloadQueueState(items: [item()])
    let before = queue

    queue.update(UUID()) { $0.state = .done }

    #expect(queue == before)
}
