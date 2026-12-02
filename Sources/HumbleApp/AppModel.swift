import AppKit
import Foundation
import Observation
import SwiftUI
import HumbleCore

@MainActor @Observable
final class AppModel {
    /// The guided flow: sign in, open a bundle, then review and download.
    enum Step: Int, CaseIterable {
        case signIn = 1, chooseBundle, download
        var title: String {
            switch self {
            case .signIn: "Sign In"
            case .chooseBundle: "Open a Bundle"
            case .download: "Download"
            }
        }
    }

    /// Sidebar filter for the product list.
    enum Section: String, CaseIterable, Identifiable {
        case all = "All Items", books = "Books", comics = "Comics", audio = "Audio", other = "Other", keys = "Keys and No Files", downloads = "Downloads"
        var id: Self { self }
        var symbol: String {
            switch self {
            case .all: "square.grid.2x2"
            case .books: "books.vertical"
            case .comics: "rectangle.stack"
            case .audio: "waveform"
            case .other: "shippingbox"
            case .keys: "key"
            case .downloads: "arrow.down.circle"
            }
        }
        func matches(_ product: Product) -> Bool {
            let type = product.contentType
            switch self {
            case .all: return true
            case .books: return type == .book
            case .comics: return type == .comic
            case .audio: return type == .audio
            case .other: return ![.book, .comic, .audio].contains(type) && !product.isKeyOnly
            case .keys: return product.variants.isEmpty
            case .downloads: return false
            }
        }
    }

    var inventory: BundleInventory?
    var selections: [Selection] = []
    var profile: SelectionProfile = AppModel.storedProfile() {
        didSet { UserDefaults.standard.set(profile.rawValue, forKey: Keys.profile); applyProfile() }
    }
    /// Format preferences per content type, best first (Settings ▸ Formats).
    var rules: FormatRules = AppModel.storedRules() {
        didSet {
            if let data = try? JSONEncoder().encode(rules) { UserDefaults.standard.set(data, forKey: Keys.rules) }
            applyProfile()
        }
    }
    /// Also download each product's PDF as a backup copy when the chosen format is something else.
    var addPDFCopy: Bool = UserDefaults.standard.bool(forKey: Keys.pdfCopy) {
        didSet { UserDefaults.standard.set(addPDFCopy, forKey: Keys.pdfCopy); applyProfile() }
    }
    var concurrentDownloads = AppModel.storedConcurrency() {
        didSet { UserDefaults.standard.set(concurrentDownloads, forKey: Keys.concurrency); downloader.limit = concurrentDownloads; downloader.pump() }
    }
    var section: Section = .all {
        // Keep only highlighted rows that are still listed, so menus never act on hidden products.
        didSet { selectedProductIDs.formIntersection(visibleSelections.map(\.id)) }
    }
    /// Highlighted rows in the product table (the inspector shows one; context menus act on all).
    var selectedProductIDs: Set<String> = []
    var errorMessage: String?
    /// True while the Humble browser is shown over a loaded bundle (Choose Bundle).
    var showingBrowser = false
    var showingFolderPicker = false
    /// The folder downloads go into, remembered with a security-scoped bookmark.
    private(set) var downloadFolder: URL?
    @ObservationIgnored private var folderPickStartsDownload = false
    /// Products a "Download Now" is waiting to start once a folder is chosen.
    @ObservationIgnored private var pendingSubset: [Selection]?
    /// Products whose formats the user changed by hand; profile changes leave them alone.
    @ObservationIgnored private var editedProducts: Set<String> = []
    let humbleSession = HumbleSession()
    let downloader: Downloader

    init() {
        downloader = Downloader(session: humbleSession)
        downloader.limit = concurrentDownloads
        if let (folder, stale) = Self.restoreFolder() {
            humbleSession.setDestination(folder)
            if humbleSession.problem == nil {
                downloadFolder = folder
                if stale { Self.rememberFolder(folder) }   // refresh now that access is granted
            } else {
                humbleSession.problem = nil   // ask again at the first download instead
                UserDefaults.standard.removeObject(forKey: Keys.folder)
            }
        }
        downloader.browserInUse = { [weak self] in self?.step != .download }
#if DEBUG
        ScreenshotMode.prepare(self)
#endif
    }

    var step: Step {
        if inventory != nil, !showingBrowser { return .download }
        return humbleSession.isSignedIn ? .chooseBundle : .signIn
    }

    /// Sections that have at least one product, so empty filters don't show.
    var availableSections: [Section] {
        guard let inventory else { return [.all, .downloads] }
        return Section.allCases.filter { section in
            section == .all || section == .downloads || inventory.products.contains { section.matches($0) }
        }
    }
    var visibleSelections: [Selection] { selections.filter { section.matches($0.product) } }
    var selectedSelection: Selection? {
        guard selectedProductIDs.count == 1, let id = selectedProductIDs.first else { return nil }
        return selections.first { $0.id == id }
    }
    /// Products with nothing to download (keys only, or no files at all).
    var keyOnlyCount: Int { inventory?.products.filter { $0.variants.isEmpty }.count ?? 0 }
    var selectedCount: Int { selections.filter { !$0.selectedVariantIDs.isEmpty }.count }
    var selectedFileCount: Int { selections.reduce(0) { $0 + $1.selectedVariantIDs.count } }
    var selectedBytes: Int64 { selections.flatMap(\.selectedVariants).compactMap(\.fileSize).reduce(0, +) }
    var canDownload: Bool { step == .download && selectedFileCount > 0 }

    /// The queue entries for a product's ticked files in this bundle.
    func queueItems(_ selection: Selection) -> [QueueItem] {
        guard let inventory else { return [] }
        return selection.selectedVariantIDs.compactMap { downloader.queue.latest(bundleID: inventory.id, variantID: $0) }
    }
    func queueItem(for variant: DownloadVariant) -> QueueItem? {
        inventory.flatMap { downloader.queue.latest(bundleID: $0.id, variantID: variant.id) }
    }

    // MARK: Bundle

    func acceptLiveInventory(_ imported: BundleInventory) {
        inventory = imported
        editedProducts = []
        section = .all
        applyProfile()
        selectedProductIDs = selections.first.map { [$0.id] } ?? []
        showingBrowser = false
        downloader.pump()
    }

    /// Debug: loads the made-up sample bundle (for screenshots). Its downloads are simulated.
    func loadSampleBundle() {
        acceptLiveInventory(SampleBundle.inventory())
    }
    var isSample: Bool { inventory?.id == SampleBundle.id }

#if DEBUG
    /// Screenshot mode: queues the sample's selected files without asking for a folder (nothing is written).
    func startSampleDownloadForScreenshot() {
        guard let inventory, isSample else { return }
        downloader.add(selections.filter { !$0.selectedVariantIDs.isEmpty }, from: inventory, bundlePage: nil,
                       into: FileManager.default.temporaryDirectory)
    }
#endif

    func loadOpenBundle() {
        humbleSession.importVisibleDocument { [weak self] inventory in self?.acceptLiveInventory(inventory) }
    }

    /// Back to the Humble library to open another bundle (or the same one again).
    func chooseBundle() { showingBrowser = true }
    func returnToDownloads() {
        guard inventory != nil else { return }
        showingBrowser = false
        downloader.pump()   // the browser is free again: files of other bundles may need it
    }

    func signOut() {
        guard !downloader.isBusy else { errorMessage = "Stop or finish the downloads before signing out."; return }
        inventory = nil
        selections = []
        selectedProductIDs = []
        editedProducts = []
        showingBrowser = false
        Task { await humbleSession.signOut() }
    }

    // MARK: Selection

    func applyProfile() {
        guard let inventory else { selections = []; return }
        let previous = Dictionary(selections.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        selections = SelectionEngine(rules: rules).select(products: inventory.products, profile: profile).map { fresh in
            if editedProducts.contains(fresh.id), let kept = previous[fresh.id] { return kept }
            return withPDFCopy(fresh)
        }
    }

    /// Adds the product's largest PDF when "PDF backup copy" is on and no PDF is chosen yet.
    private func withPDFCopy(_ selection: Selection) -> Selection {
        guard addPDFCopy, !selection.selectedVariantIDs.isEmpty,
              !selection.selectedVariants.contains(where: { $0.format == .pdf }),
              let pdf = selection.product.variants.filter({ $0.format == .pdf }).max(by: { ($0.fileSize ?? 0) < ($1.fileSize ?? 0) })
        else { return selection }
        var copy = selection
        copy.selectedVariantIDs.insert(pdf.id)
        return copy
    }

    func toggle(_ variant: DownloadVariant, in selection: Selection) {
        guard let index = selections.firstIndex(where: { $0.id == selection.id }) else { return }
        editedProducts.insert(selection.id)
        if selections[index].selectedVariantIDs.contains(variant.id) { selections[index].selectedVariantIDs.remove(variant.id) }
        else { selections[index].selectedVariantIDs.insert(variant.id) }
    }

    /// Whether a product is included in the download (any format ticked).
    func isIncluded(_ selection: Selection) -> Bool { !selection.selectedVariantIDs.isEmpty }

    /// Ticking a product restores the current profile's formats for it; unticking clears them.
    func setIncluded(_ included: Bool, for selection: Selection) {
        guard let index = selections.firstIndex(where: { $0.id == selection.id }) else { return }
        // Unticking is a manual choice to keep; ticking returns the product to the profile.
        if included { editedProducts.remove(selection.id) } else { editedProducts.insert(selection.id) }
        if included {
            let picked = SelectionEngine(rules: rules).select(products: [selection.product], profile: profile).first.map(withPDFCopy)?.selectedVariantIDs ?? []
            selections[index].selectedVariantIDs = picked.isEmpty ? Set(selection.product.variants.prefix(1).map(\.id)) : picked
        } else {
            selections[index].selectedVariantIDs = []
        }
    }

    /// Select All / Select None for download, for the products currently listed.
    func setAllIncluded(_ included: Bool) {
        // Already-selected rows keep their formats (including ones picked by hand).
        for selection in visibleSelections where !selection.product.variants.isEmpty && isIncluded(selection) != included {
            setIncluded(included, for: selection)
        }
    }

    // MARK: Actions on highlighted rows (context menus)

    func selections(for ids: Set<String>) -> [Selection] { selections.filter { ids.contains($0.id) && !$0.product.variants.isEmpty } }

    func setIncluded(_ included: Bool, ids: Set<String>) {
        for selection in selections(for: ids) where isIncluded(selection) != included { setIncluded(included, for: selection) }
    }

    /// Downloads just these products now (selecting them for download first if needed).
    func downloadNow(ids: Set<String>) {
        for selection in selections(for: ids) where !isIncluded(selection) { setIncluded(true, for: selection) }
        let chosen = selections(for: ids).filter(isIncluded)
        guard !chosen.isEmpty else { return }
        if let folder = downloadFolder, FileManager.default.fileExists(atPath: folder.path) {
            begin(in: folder, only: chosen)
        } else {
            pendingSubset = chosen
            folderPickStartsDownload = true
            showingFolderPicker = true
        }
    }

    /// Queue entries of these products in this bundle.
    func queueItems(ids: Set<String>) -> [QueueItem] { selections(for: ids).flatMap(queueItems) }

    func stopDownloads(ids: Set<String>) { for item in queueItems(ids: ids) { downloader.cancel(item.id) } }
    func retryDownloads(ids: Set<String>) { for item in queueItems(ids: ids) { downloader.retry(item.id) } }
    func showInFinder(ids: Set<String>) {
        let files = queueItems(ids: ids).compactMap(\.savedAs)
        if !files.isEmpty { NSWorkspace.shared.activateFileViewerSelecting(files) }
    }

    /// Shows this bundle's page on Humble (for keys, which HumbleDown never reveals itself).
    func openOnHumble() {
        guard let inventory, let page = URL(string: "https://www.humblebundle.com/home/library/\(inventory.id)") else { return }
        showingBrowser = true
        if humbleSession.currentBundleID != inventory.id { humbleSession.webView.load(URLRequest(url: page)) }
    }

    func copyTitles(ids: Set<String>) {
        let titles = selections.filter { ids.contains($0.id) }.map(\.product.title)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(titles.joined(separator: "\n"), forType: .string)
    }

    /// Moves a format one place up (-1) or down (+1) in a content type's preference list.
    func moveFormat(_ format: FileFormat, by offset: Int, for type: ContentType) {
        var list = rules.formats(for: type)
        guard let index = list.firstIndex(of: format), list.indices.contains(index + offset) else { return }
        list.swapAt(index, index + offset)
        rules.order[type] = list
    }

    // MARK: Downloading

    /// Downloads every ticked file into the remembered folder; asks for a folder the first time.
    func startDownload() {
        guard canDownload else { return }
        if let folder = downloadFolder, FileManager.default.fileExists(atPath: folder.path) {
            begin(in: folder)
        } else {
            pendingSubset = nil
            folderPickStartsDownload = true
            showingFolderPicker = true
        }
    }

    func changeDownloadFolder() {
        folderPickStartsDownload = false
        pendingSubset = nil
        showingFolderPicker = true
    }

    func folderPicked(_ result: Result<[URL], Error>) {
        defer { folderPickStartsDownload = false; pendingSubset = nil }
        do {
            guard let folder = try result.get().first else { return }
            humbleSession.setDestination(folder)
            downloadFolder = folder
            Self.rememberFolder(folder)
            if folderPickStartsDownload { begin(in: folder, only: pendingSubset) }
            pendingSubset = nil
        } catch let error as CocoaError where error.code == .userCancelled {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func begin(in folder: URL, only subset: [Selection]? = nil) {
        guard let inventory else { return }
        let page = URL(string: "https://www.humblebundle.com/home/library/\(inventory.id)")
        let chosen = (subset ?? selections).filter { !$0.selectedVariantIDs.isEmpty }
        guard let added = downloader.add(chosen, from: inventory, bundlePage: page, into: folder) else { return }
        let skipped = chosen.reduce(0) { $0 + $1.selectedVariantIDs.count } - added
        if added == 0 {
            errorMessage = "Every ticked file is already in the queue or downloaded."
        } else if skipped > 0 {
            humbleSession.status = "Added \(added) files; \(skipped) were already in the queue."
        }
    }

    func showDownloadsInFinder() {
        guard let folder = downloader.lastFolder ?? downloadFolder else { return }
        NSWorkspace.shared.activateFileViewerSelecting([folder])
    }

    // MARK: Stored settings

    private enum Keys {
        static let profile = "selectionProfile", rules = "formatRules", concurrency = "concurrentDownloads"
        static let pdfCopy = "addPDFCopy", folder = "downloadFolderBookmark"
    }
    private static func storedProfile() -> SelectionProfile {
        UserDefaults.standard.string(forKey: Keys.profile).flatMap(SelectionProfile.init(rawValue:)) ?? .best
    }
    private static func storedRules() -> FormatRules {
        guard let data = UserDefaults.standard.data(forKey: Keys.rules),
              let saved = try? JSONDecoder().decode(FormatRules.self, from: data) else { return .standard }
        return saved
    }
    private static func storedConcurrency() -> Int {
        let value = UserDefaults.standard.integer(forKey: Keys.concurrency)
        return (1...8).contains(value) ? value : 3
    }
    private static func rememberFolder(_ folder: URL) {
        if let data = try? folder.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil) {
            UserDefaults.standard.set(data, forKey: Keys.folder)
        }
    }
    private static func restoreFolder() -> (URL, stale: Bool)? {
        guard let data = UserDefaults.standard.data(forKey: Keys.folder) else { return nil }
        var stale = false
        guard let url = try? URL(resolvingBookmarkData: data, options: .withSecurityScope, relativeTo: nil, bookmarkDataIsStale: &stale) else {
            UserDefaults.standard.removeObject(forKey: Keys.folder)
            return nil
        }
        return (url, stale)
    }
}
