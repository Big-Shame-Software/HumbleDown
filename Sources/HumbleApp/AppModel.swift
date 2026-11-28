import Foundation
import Observation
import SwiftUI
import HumbleCore

@MainActor @Observable
final class AppModel {
    enum Section: String, CaseIterable, Identifiable {
        case all = "All Items", books = "Books", comics = "Comics", audio = "Audio", queued = "Queued", completed = "Completed", failed = "Failed"
        var id: Self { self }
        var symbol: String {
            switch self { case .all: "square.grid.2x2"; case .books: "books.vertical"; case .comics: "rectangle.stack"; case .audio: "waveform"; case .queued: "clock"; case .completed: "checkmark.seal"; case .failed: "exclamationmark.triangle" }
        }
    }
    var inventory: BundleInventory?
    var selections: [Selection] = []
    var profile: SelectionProfile = .archival { didSet { applyProfile() } }
    var section: Section? = .all
    var selectedProductID: String?
    var errorMessage: String?
    var concurrentDownloads = 3
    var connectionActive = false
    var showingDestinationPicker = false
    private var destinationStartsDownload = false
    let humbleSession = HumbleSession()

    var visibleSelections: [Selection] {
        switch section {
        case .books: selections.filter { $0.product.contentType == .book }
        case .comics: selections.filter { $0.product.contentType == .comic }
        case .audio: selections.filter { $0.product.contentType == .audio }
        case .queued, .completed, .failed: []
        default: selections
        }
    }
    var selectedSelection: Selection? { selections.first { $0.id == selectedProductID } }
    var selectedCount: Int { selections.filter { !$0.selectedVariantIDs.isEmpty }.count }
    var selectedBytes: Int64 { selections.flatMap(\.selectedVariants).compactMap(\.fileSize).reduce(0, +) }

    func acceptLiveInventory(_ imported: BundleInventory) {
        inventory = imported
        applyProfile()
        selectedProductID = selections.first?.id
        connectionActive = false
    }
    func applyProfile() {
        guard let inventory else { selections = []; return }
        selections = SelectionEngine().select(products: inventory.products, profile: profile)
    }
    func toggle(_ variant: DownloadVariant, in selection: Selection) {
        guard let index = selections.firstIndex(where: { $0.id == selection.id }) else { return }
        if selections[index].selectedVariantIDs.contains(variant.id) { selections[index].selectedVariantIDs.remove(variant.id) }
        else { selections[index].selectedVariantIDs.insert(variant.id) }
    }

    func chooseDownloadDestination(_ result: Result<[URL], Error>) {
        do {
            guard let destination = try result.get().first else { return }
            if destinationStartsDownload, selections.contains(where: { !$0.selectedVariantIDs.isEmpty }) {
                humbleSession.beginAutomatedDownloads(selections.filter { !$0.selectedVariantIDs.isEmpty }, destination: destination)
            } else {
                humbleSession.setDestination(destination)
            }
            destinationStartsDownload = false
        } catch { errorMessage = error.localizedDescription }
    }

    func chooseDiagnosticDestination() {
        destinationStartsDownload = false
        showingDestinationPicker = true
    }

    func chooseDownloadDestination() {
        destinationStartsDownload = true
        showingDestinationPicker = true
    }
}

struct AppCommands: Commands {
    let model: AppModel
    var body: some Commands {
        CommandGroup(after: .newItem) { Button("Connect to Humble…") { model.connectionActive = true }.keyboardShortcut("l", modifiers: [.command, .shift]) }
        CommandMenu("Selection") { Button("Apply Archival Profile") { model.profile = .archival }.keyboardShortcut("a", modifiers: [.command, .shift]) }
    }
}
