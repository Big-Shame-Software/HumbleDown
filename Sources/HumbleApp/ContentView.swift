import AppKit
import SwiftUI
import UniformTypeIdentifiers
import HumbleCore

/// The window follows the guided flow: the Humble site for steps 1 and 2, then the
/// bundle's products for step 3.
struct ContentView: View {
    @Bindable var model: AppModel
    var body: some View {
        Group {
            if model.step == .download, let inventory = model.inventory {
                DownloadStepView(model: model, inventory: inventory)
            } else {
                BrowserStepView(model: model)
            }
        }
        .navigationTitle(model.step == .download ? (model.inventory?.title ?? "HumbleDown") : "HumbleDown")
        .alert("Something Went Wrong", isPresented: Binding(get: { model.errorMessage != nil || model.humbleSession.problem != nil },
                                                             set: { if !$0 { model.errorMessage = nil; model.humbleSession.problem = nil } })) {
            Button("OK", role: .cancel) { model.errorMessage = nil; model.humbleSession.problem = nil }
        } message: { Text(model.errorMessage ?? model.humbleSession.problem ?? "") }
        .fileImporter(isPresented: $model.showingFolderPicker, allowedContentTypes: [.folder], allowsMultipleSelection: false, onCompletion: model.folderPicked)
        .fileDialogMessage("Choose where HumbleDown saves your downloads. Each bundle gets its own folder inside it.")
        .fileDialogConfirmationLabel("Save Downloads Here")
#if DEBUG
        .modifier(ScreenshotWindowOpener())
#endif
    }
}

/// Step 3: the bundle's products, which files to get, and the download itself.
private struct DownloadStepView: View {
    @Bindable var model: AppModel
    let inventory: BundleInventory
    var body: some View {
        NavigationSplitView {
            List(selection: Binding(get: { model.section }, set: { if let value = $0 { model.section = value } })) {
                Section("Show") {
                    ForEach(model.availableSections.filter { $0 != .downloads }) { item in
                        Label(item.rawValue, systemImage: item.symbol).tag(item)
                    }
                }
                Section("Queue") {
                    Label("Downloads", systemImage: AppModel.Section.downloads.symbol)
                        .badge(model.downloader.totals.pending)
                        .tag(AppModel.Section.downloads)
                }
            }
            .navigationSplitViewColumnWidth(min: 160, ideal: 190)
        } content: {
            Group {
                if model.section == .downloads { QueueView(model: model) } else { ProductList(model: model, inventory: inventory) }
            }
            .navigationSplitViewColumnWidth(min: 520, ideal: 700)
        } detail: {
            Group {
            if model.section != .downloads, let selection = model.selectedSelection { InspectorView(model: model, selection: selection) }
            else if model.section == .downloads { ContentUnavailableView("Downloads", systemImage: "arrow.down.circle", description: Text("Every file you've added, from every bundle. Files keep downloading while you open another bundle.")) }
            else if model.selectedProductIDs.count > 1 {
                ContentUnavailableView("\(model.selectedProductIDs.count) Products Selected", systemImage: "square.stack",
                                       description: Text("Right-click them to download, select or retry them together."))
            }
            else { ContentUnavailableView("No Product Selected", systemImage: "doc", description: Text("Click a product to see its formats.")) }
            }
            .navigationSplitViewColumnWidth(min: 240, ideal: 280, max: 380)
        }
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Button { model.chooseBundle() } label: { Label("Choose Bundle", systemImage: "chevron.backward") }
                    .help("Go back to your Humble library to open another bundle.")
            }
            ToolbarItemGroup {
                Picker("Choose Formats By", selection: $model.profile) {
                    ForEach(SelectionProfile.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.menu)
                .help("How HumbleDown picks formats for each product. Best Quality follows Settings ▸ Formats.")
                Toggle(isOn: $model.addPDFCopy) { Label("PDF Backup Copy", systemImage: "doc.richtext") }
                    .help("Also download each product's PDF when the chosen format is something else.")
            }
        }
    }
}

private struct ProductList: View {
    @Bindable var model: AppModel
    let inventory: BundleInventory
    private var session: HumbleSession { model.humbleSession }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                StepIndicator(current: .download)
                Spacer(minLength: 12)
                Text(summary).foregroundStyle(.secondary).lineLimit(1)
            }
            .padding(.horizontal, 14).padding(.top, 10)
            HStack(spacing: 8) {
                Button("Select All") { model.setAllIncluded(true) }
                    .help("Select every product listed for download.")
                Button("Select None") { model.setAllIncluded(false) }
                    .help("Select no products for download.")
                if model.isSample {
                    Label("Simulated Sample", systemImage: "testtube.2")
                        .font(.callout.weight(.medium))
                        .padding(.horizontal, 8).padding(.vertical, 2)
                        .background(.quaternary, in: Capsule())
                        .help("Made-up titles; nothing is downloaded. Loaded from Debug ▸ Load Sample Bundle (Simulated) for screenshots.")
                        .accessibilityLabel("Simulated sample: made-up titles, nothing is downloaded")
                }
                Spacer()
                if model.keyOnlyCount > 0, model.section != .keys {
                    Button { model.section = .keys } label: {
                        Label("\(model.keyOnlyCount) item\(model.keyOnlyCount == 1 ? " has" : "s have") no files", systemImage: "key")
                    }
                    .buttonStyle(.link)
                    .help("Keys and other items without downloads. HumbleDown doesn't reveal or redeem keys.")
                }
            }
            .controlSize(.small)
            .padding(.horizontal, 14).padding(.vertical, 8)
            Divider()
            Table(model.visibleSelections, selection: $model.selectedProductIDs) {
                TableColumn("") { selection in
                    if !selection.product.variants.isEmpty {
                        Toggle("Download \(selection.product.title)", isOn: Binding(get: { model.isIncluded(selection) }, set: { model.setIncluded($0, for: selection) }))
                            .toggleStyle(.checkbox).labelsHidden()
                    }
                }.width(22)
                TableColumn("Product") { selection in
                    HStack(spacing: 6) {
                        Label(selection.product.title, systemImage: selection.product.isKeyOnly ? "key" : selection.product.contentType.symbol)
                        if selection.product.isRedeemable, !selection.product.isKeyOnly {
                            Image(systemName: "key").foregroundStyle(.secondary).help("This product also has a key on Humble.").accessibilityLabel("Also has a key")
                        }
                    }
                }
                TableColumn("Format") { selection in
                    Text(formatText(selection)).foregroundStyle(.secondary)
                }.width(min: 80, ideal: 110)
                TableColumn("Size") { selection in
                    Text(selection.product.variants.isEmpty ? "—" : ByteCountFormatter.string(fromByteCount: selection.selectedVariants.compactMap(\.fileSize).reduce(0, +), countStyle: .file))
                        .monospacedDigit().foregroundStyle(.secondary)
                }.width(80)
                TableColumn("Status") { selection in
                    if selection.product.variants.isEmpty {
                        Label(selection.product.isRedeemable ? "Key on Humble" : "No files", systemImage: selection.product.isRedeemable ? "key" : "minus.circle")
                            .foregroundStyle(.secondary)
                            .help(selection.product.isRedeemable ? "Redeem it on Humble's page. HumbleDown doesn't reveal keys." : "Humble lists no downloadable files for this item.")
                    } else {
                        QueueStatusView(items: model.queueItems(selection))
                    }
                }.width(min: 130, ideal: 170)
            }
            .contextMenu(forSelectionType: String.self) { ids in
                if !ids.isEmpty { ProductMenu(model: model, ids: ids) }
            } primaryAction: { ids in
                // Double-click: select for download, or toggle back off.
                let rows = model.selections(for: ids)
                model.setIncluded(!rows.allSatisfy(model.isIncluded), ids: ids)
            }
            Divider()
            DownloadBar(model: model)
        }
    }

    private var summary: String {
        let products = inventory.products.count, files = inventory.products.flatMap(\.variants).count
        return "\(products) products · \(files) files available"
    }

    private func formatText(_ selection: Selection) -> String {
        if selection.product.variants.isEmpty { return selection.product.isRedeemable ? "Key" : "—" }
        return selection.selectedVariants.isEmpty ? "Not selected" : selection.selectedVariants.map(\.format.label).joined(separator: " + ")
    }
}

/// Right-click menu for highlighted products.
private struct ProductMenu: View {
    let model: AppModel
    let ids: Set<String>
    var body: some View {
        let rows = model.selections(for: ids)
        let items = model.queueItems(ids: ids)
        Button(rows.count > 1 ? "Download \(rows.count) Products Now" : "Download Now") { model.downloadNow(ids: ids) }
            .disabled(rows.isEmpty)
        Divider()
        Button("Select for Download") { model.setIncluded(true, ids: ids) }
            .disabled(rows.isEmpty || rows.allSatisfy(model.isIncluded))
        Button("Don't Download") { model.setIncluded(false, ids: ids) }
            .disabled(!rows.contains(where: model.isIncluded))
        Divider()
        Button("Stop Downloading") { model.stopDownloads(ids: ids) }
            .disabled(!items.contains { $0.state.isPending })
        Button("Retry Download") { model.retryDownloads(ids: ids) }
            .disabled(!items.contains { $0.state == .failed || $0.state == .cancelled })
        Button("Show in Finder") { model.showInFinder(ids: ids) }
            .disabled(!items.contains { $0.savedAs != nil })
        Divider()
        if ids.contains(where: { id in model.selections.first { $0.id == id }?.product.isRedeemable == true }) {
            Button("Open on Humble to Redeem") { model.openOnHumble() }
        }
        Button(ids.count == 1 ? "Copy Title" : "Copy Titles") { model.copyTitles(ids: ids) }
    }
}

/// Bottom bar: what will be added, where it goes, overall progress, and the main buttons.
struct DownloadBar: View {
    @Bindable var model: AppModel
    var showsSelection = true
    private var downloader: Downloader { model.downloader }

    var body: some View {
        let totals = downloader.totals
        VStack(alignment: .leading, spacing: 8) {
            if totals.files > 0 { OverallProgress(downloader: downloader) }
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    if showsSelection {
                        Text("\(model.selectedFileCount) file\(model.selectedFileCount == 1 ? "" : "s") selected from \(model.selectedCount) of \(model.selections.count) products · \(ByteCountFormatter.string(fromByteCount: model.selectedBytes, countStyle: .file))")
                            .fontWeight(.medium).monospacedDigit().lineLimit(1)
                    }
                    HStack(spacing: 6) {
                        Image(systemName: "folder").foregroundStyle(.secondary)
                        Text(model.downloadFolder.map { "Saves to \($0.lastPathComponent)" } ?? "You'll choose a folder when you download.")
                            .foregroundStyle(.secondary).lineLimit(1)
                        if model.downloadFolder != nil { Button("Change…") { model.changeDownloadFolder() }.buttonStyle(.link) }
                    }
                }
                Spacer()
                if totals.failed + totals.cancelled > 0 {
                    Button("Retry Failed") { downloader.retryFailed() }
                        .help("Download failed and stopped files again, with fresh links.")
                }
                if totals.finished > 0, !downloader.isBusy {
                    Button("Show in Finder") { model.showDownloadsInFinder() }
                }
                if downloader.isBusy {
                    Button(role: .cancel) { downloader.stopAll() } label: { Label("Stop All", systemImage: "stop.fill") }
                        .controlSize(.large)
                }
                if showsSelection {
                    Button { model.startDownload() } label: {
                        Label(downloadTitle, systemImage: "arrow.down.circle.fill").frame(minWidth: 130)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(!model.canDownload)
                }
            }
        }
        .font(.callout)
        .padding(12)
    }

    private var downloadTitle: String {
        let count = model.selectedFileCount
        let files = count == 1 ? "1 File" : "\(count) Files"
        return downloader.isBusy ? "Queue \(files)" : "Download \(files)"
    }
}

/// "3.2 GB of 10.1 GB · 12 of 34 files · 24 MB/s · about 4 min left", under a progress bar.
private struct OverallProgress: View {
    let downloader: Downloader
    var body: some View {
        let totals = downloader.totals
        VStack(alignment: .leading, spacing: 4) {
            ProgressView(value: totals.fraction)
                .accessibilityLabel("Overall download progress")
            HStack(spacing: 8) {
                Text(summary(totals)).monospacedDigit().foregroundStyle(.secondary)
                if totals.failed + totals.warnings > 0 {
                    IssuesButton(items: downloader.items.filter { $0.state == .failed || $0.state == .warning })
                }
            }
        }
    }

    private func summary(_ totals: QueueTotals) -> String {
        var parts = ["\(ByteCountFormatter.string(fromByteCount: totals.bytesDone, countStyle: .file)) of \(ByteCountFormatter.string(fromByteCount: totals.bytesTotal, countStyle: .file))",
                     "\(totals.finished) of \(totals.files - totals.cancelled) files"]
        if downloader.isBusy {
            if downloader.speed > 1 { parts.append(ByteCountFormatter.string(fromByteCount: Int64(downloader.speed), countStyle: .file) + "/s") }
            if let left = downloader.secondsLeft {
                let formatter = DateComponentsFormatter()
                formatter.unitsStyle = .short
                formatter.allowedUnits = left >= 3600 ? [.hour, .minute] : left >= 60 ? [.minute] : [.second]
                parts.append("about \(formatter.string(from: max(1, left)) ?? "") left")
            }
        } else if totals.pending == 0 {
            parts.append(totals.failed > 0 ? "finished with problems" : "all done")
        }
        return parts.joined(separator: " · ")
    }
}

/// A product row's status: a progress bar while downloading, otherwise its state.
private struct QueueStatusView: View {
    let items: [QueueItem]
    var body: some View {
        if let item = items.min(by: { $0.state.priority < $1.state.priority }) {
            if item.state == .downloading {
                let received = items.reduce(Int64(0)) { $0 + min($1.bytesReceived, $1.sizeForTotals) }
                let total = items.reduce(Int64(0)) { $0 + $1.sizeForTotals }
                HStack(spacing: 6) {
                    ProgressView(value: total > 0 ? Double(received) / Double(total) : 0).frame(minWidth: 60)
                    Text(total > 0 ? "\(Int(Double(received) / Double(total) * 100))%" : "")
                        .monospacedDigit().foregroundStyle(.secondary).frame(width: 34, alignment: .trailing)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Downloading")
            } else {
                Label(item.state.label, systemImage: item.state.symbol)
                    .foregroundStyle(item.state.tint)
                    .lineLimit(1)
                    .help(item.message ?? "")
            }
        }
    }
}

/// Downloads: every queued file from every bundle, with its own progress and actions.
private struct QueueView: View {
    @Bindable var model: AppModel
    @State private var highlighted: Set<UUID> = []
    private var downloader: Downloader { model.downloader }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Downloads").font(.headline)
                Spacer()
                Button("Clear Finished") { downloader.clearFinished() }.disabled(downloader.totals.finished == 0)
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            Divider()
            if downloader.items.isEmpty {
                BrandEmptyState(title: "Nothing Queued", message: "Select products in a bundle and click Download.")
            } else {
                List(selection: $highlighted) {
                    ForEach(bundles, id: \.id) { bundle in
                        Section(bundle.title) {
                            ForEach(bundle.items) { item in QueueRow(item: item, downloader: downloader).tag(item.id) }
                        }
                    }
                }
                .contextMenu(forSelectionType: UUID.self) { ids in
                    if !ids.isEmpty { QueueMenu(downloader: downloader, ids: ids) }
                }
            }
            Divider()
            DownloadBar(model: model, showsSelection: false)
        }
    }

    private var bundles: [(id: String, title: String, items: [QueueItem])] {
        var order: [String] = [], grouped: [String: [QueueItem]] = [:], titles: [String: String] = [:]
        for item in downloader.items {
            if grouped[item.bundleID] == nil { order.append(item.bundleID); titles[item.bundleID] = item.bundleTitle }
            grouped[item.bundleID, default: []].append(item)
        }
        return order.map { ($0, titles[$0] ?? "", grouped[$0] ?? []) }
    }
}

/// Right-click menu for highlighted files in the Downloads list.
private struct QueueMenu: View {
    let downloader: Downloader
    let ids: Set<UUID>
    var body: some View {
        let items = downloader.items.filter { ids.contains($0.id) }
        Button("Stop") { for item in items { downloader.cancel(item.id) } }
            .disabled(!items.contains { $0.state.isPending })
        Button("Retry") { for item in items { downloader.retry(item.id) } }
            .disabled(!items.contains { $0.state == .failed || $0.state == .cancelled })
        Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting(items.compactMap(\.savedAs)) }
            .disabled(!items.contains { $0.savedAs != nil })
        Divider()
        Button("Copy File Name\(items.count == 1 ? "" : "s")") {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(items.compactMap { $0.variant.fileName }.joined(separator: "\n"), forType: .string)
        }
        Button("Remove from List") { for item in items { downloader.remove(item.id) } }
            .disabled(!items.contains { !$0.state.isPending })
    }
}

private struct QueueRow: View {
    let item: QueueItem
    let downloader: Downloader
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: item.product.contentType.symbol).foregroundStyle(.secondary).frame(width: 18)
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(item.product.title).lineLimit(1)
                    Text(item.variant.qualityLabel ?? item.variant.format.label).foregroundStyle(.secondary)
                }
                if item.state == .downloading {
                    ProgressView(value: item.fraction ?? 0)
                        .accessibilityLabel("Downloading \(item.product.title)")
                }
                Text(detail).font(.caption).foregroundStyle(item.state == .failed ? .red : .secondary)
                    .lineLimit(3).fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            switch item.state {
            case .failed, .cancelled:
                Button("Retry") { downloader.retry(item.id) }
            case .done, .warning:
                if let saved = item.savedAs {
                    Button { NSWorkspace.shared.activateFileViewerSelecting([saved]) } label: { Image(systemName: "magnifyingglass") }
                        .buttonStyle(.borderless).help("Show in Finder").accessibilityLabel("Show \(item.product.title) in Finder")
                }
            default:
                Button { downloader.cancel(item.id) } label: { Image(systemName: "xmark.circle.fill") }
                    .buttonStyle(.borderless).foregroundStyle(.secondary)
                    .help("Stop this file").accessibilityLabel("Stop \(item.product.title)")
            }
        }
        .padding(.vertical, 2)
    }

    private var detail: String {
        let size = item.sizeForTotals
        switch item.state {
        case .downloading:
            return size > 0 ? "\(ByteCountFormatter.string(fromByteCount: item.bytesReceived, countStyle: .file)) of \(ByteCountFormatter.string(fromByteCount: size, countStyle: .file))" : "Downloading"
        case .done: return "Downloaded · \(ByteCountFormatter.string(fromByteCount: size, countStyle: .file))"
        default: return [item.state.label, item.message].compactMap { $0 }.joined(separator: ": ")
        }
    }
}

extension QueueItemState {
    var tint: Color {
        switch self {
        case .done: .green
        case .warning: .orange
        case .failed: .red
        default: .secondary
        }
    }
}

private struct InspectorView: View {
    @Bindable var model: AppModel
    let selection: Selection
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Label(selection.product.isKeyOnly ? "Key" : selection.product.variants.isEmpty ? "No Files" : selection.product.contentType.label,
                      systemImage: selection.product.isKeyOnly ? "key" : selection.product.contentType.symbol).foregroundStyle(.secondary)
                Text(selection.product.title).font(.title2.bold()).textSelection(.enabled)
                Divider()
                Text("Formats").font(.headline)
                if selection.product.variants.isEmpty {
                    Text(selection.product.isRedeemable
                         ? "This item is a key, not a download. HumbleDown doesn't reveal or redeem keys, because revealing a key on Humble can't be undone. Open it on Humble to redeem it."
                         : "Humble offers no downloadable files for this item.")
                        .foregroundStyle(.secondary)
                }
                if selection.product.isRedeemable {
                    Button("Open on Humble to Redeem") { model.openOnHumble() }
                }
                ForEach(selection.product.variants) { variant in
                    Toggle(isOn: Binding(get: { selection.selectedVariantIDs.contains(variant.id) }, set: { _ in model.toggle(variant, in: selection) })) {
                        HStack {
                            Text(variant.qualityLabel ?? variant.format.label).font(.body.bold())
                            Spacer()
                            if let item = model.queueItem(for: variant) {
                                Image(systemName: item.state.symbol).foregroundStyle(item.state.tint).help(item.message ?? item.state.label).accessibilityLabel(item.state.label)
                            }
                            Text(variant.sizeLabel ?? "Unknown size").foregroundStyle(.secondary).monospacedDigit()
                        }
                    }
                    .toggleStyle(.checkbox)
                }
                Divider()
                Text("Why These Formats").font(.headline)
                Text(selection.reason).foregroundStyle(.secondary)
            }
            .padding(20)
        }
    }
}

/// "2 Failed, 3 Notes" with a popover listing each file and what happened.
private struct IssuesButton: View {
    let items: [QueueItem]
    @State private var showing = false
    var body: some View {
        let failed = items.filter { $0.state == .failed }.count, noted = items.count - failed
        Button {
            showing = true
        } label: {
            Label([failed > 0 ? "\(failed) Failed" : nil, noted > 0 ? "\(noted) Note\(noted == 1 ? "" : "s")" : nil].compactMap { $0 }.joined(separator: ", "),
                  systemImage: failed > 0 ? "exclamationmark.triangle.fill" : "info.circle")
        }
        .buttonStyle(.link)
        .popover(isPresented: $showing, arrowEdge: .top) {
            List(items) { item in
                VStack(alignment: .leading, spacing: 2) {
                    Label("\(item.product.title) (\(item.variant.format.label))", systemImage: item.state.symbol)
                        .foregroundStyle(item.state == .failed ? .red : .primary)
                        .font(.callout.bold())
                    Text(item.message ?? item.state.label).font(.callout).foregroundStyle(.secondary)
                }
                .padding(.vertical, 2)
            }
            .frame(width: 460, height: min(320, CGFloat(items.count) * 56 + 20))
        }
    }
}
