import SwiftUI
import UniformTypeIdentifiers
import HumbleCore

struct ContentView: View {
    @Bindable var model: AppModel
    var body: some View {
        NavigationSplitView {
            List(selection: $model.section) {
                Section("Library") { ForEach(Array(AppModel.Section.allCases.prefix(4))) { item in Label(item.rawValue, systemImage: item.symbol).tag(item) } }
                Section("Transfers") { ForEach(Array(AppModel.Section.allCases.suffix(3))) { item in Label(item.rawValue, systemImage: item.symbol).tag(item) } }
            }
            .navigationTitle("HumbleDown")
            .navigationSplitViewColumnWidth(min: 175, ideal: 210)
        } content: {
            Group {
                if model.connectionActive {
                    HumbleBrowserView(
                        session: model.humbleSession,
                        disconnect: { model.connectionActive = false },
                        chooseDestination: { model.chooseDiagnosticDestination() },
                        onInventory: model.acceptLiveInventory
                    )
                } else if let inventory = model.inventory { ProductList(model: model, inventory: inventory) }
                else {
                    HumbleConnectionView { model.connectionActive = true }
                }
            }.navigationSplitViewColumnWidth(min: 500, ideal: 700)
        } detail: {
            if let selection = model.selectedSelection { InspectorView(model: model, selection: selection) }
            else { ContentUnavailableView("No Product Selected", systemImage: "doc") }
        }
        .toolbar {
            ToolbarItemGroup {
                Button { model.connectionActive.toggle() } label: {
                    Label(model.connectionActive ? "Show Inventory" : "Humble Library", systemImage: "person.crop.circle.badge.checkmark")
                }
                Picker("Profile", selection: $model.profile) { ForEach(SelectionProfile.allCases) { Text($0.rawValue).tag($0) } }.pickerStyle(.menu)
            }
        }
        .alert("Import Failed", isPresented: Binding(get: { model.errorMessage != nil }, set: { if !$0 { model.errorMessage = nil } })) {
            Button("OK", role: .cancel) { model.errorMessage = nil }
        } message: { Text(model.errorMessage ?? "Unknown error") }
        .fileImporter(isPresented: $model.showingDestinationPicker, allowedContentTypes: [.folder], allowsMultipleSelection: false, onCompletion: model.chooseDownloadDestination)
    }
}

private struct ProductList: View {
    @Bindable var model: AppModel
    let inventory: BundleInventory
    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 5) {
                Text(inventory.title).font(.title2.bold()).lineLimit(2)
                Text("\(inventory.products.count) products · \(inventory.products.flatMap(\.variants).count) variants").foregroundStyle(.secondary)
            }.frame(maxWidth: .infinity, alignment: .leading).padding()
            Divider()
            Table(model.visibleSelections, selection: $model.selectedProductID) {
                TableColumn("Product") { selection in Label(selection.product.title, systemImage: selection.product.contentType.symbol) }
                TableColumn("Selection") { selection in Text(selection.selectedVariants.map { $0.format.label }.joined(separator: " + ")).foregroundStyle(.secondary) }.width(min: 100, ideal: 140)
                TableColumn("Size") { selection in
                    Text(ByteCountFormatter.string(fromByteCount: selection.selectedVariants.compactMap(\.fileSize).reduce(0, +), countStyle: .file)).monospacedDigit().foregroundStyle(.secondary)
                }.width(90)
            }
            Divider()
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(model.selectedCount) products selected").fontWeight(.medium).foregroundStyle(.primary)
                    Text("Estimated download: \(ByteCountFormatter.string(fromByteCount: model.selectedBytes, countStyle: .file))").monospacedDigit().foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    model.chooseDownloadDestination()
                } label: {
                    Label("Download Selected", systemImage: "arrow.down.circle.fill")
                        .frame(minWidth: 150)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(model.selectedCount == 0)
            }.font(.callout).padding(12)
        }
    }
}

private struct InspectorView: View {
    @Bindable var model: AppModel
    let selection: Selection
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Label(selection.product.contentType.label, systemImage: selection.product.contentType.symbol).foregroundStyle(.secondary)
                Text(selection.product.title).font(.title2.bold())
                Divider()
                Text("Available Formats").font(.headline)
                ForEach(selection.product.variants) { variant in
                    Toggle(isOn: Binding(get: { selection.selectedVariantIDs.contains(variant.id) }, set: { _ in model.toggle(variant, in: selection) })) {
                        HStack { Text(variant.format.label).font(.body.bold()); Spacer(); Text(variant.sizeLabel ?? "Unknown size").foregroundStyle(.secondary) }
                    }.toggleStyle(.checkbox)
                }
                Divider()
                Text("Recommendation").font(.headline)
                Text(selection.reason).foregroundStyle(.secondary)
                Label("\(selection.confidence) confidence", systemImage: "checkmark.seal").foregroundStyle(.green)
                Label("Downloads are resolved automatically through the authenticated Humble page when you choose Download Selected.", systemImage: "link.badge.plus")
                    .font(.callout).foregroundStyle(.secondary)
            }.padding(22)
        }.navigationTitle("Inspector")
    }
}
