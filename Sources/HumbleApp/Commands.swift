import SwiftUI
import HumbleCore

/// Menu bar: File holds the bundle and download actions, Bundle holds how files are
/// chosen, View filters the list. Diagnostics live in a Debug menu in Debug builds only.
struct AppCommands: Commands {
    @Bindable var model: AppModel
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandGroup(replacing: .appInfo) {
            Button("About HumbleDown") { openWindow(id: "about") }
        }
        CommandGroup(replacing: .newItem) {
            Button("Choose Bundle") { model.chooseBundle() }
                .keyboardShortcut("o")
                .disabled(!model.humbleSession.isSignedIn)
            Button("Load This Bundle") { model.loadOpenBundle() }
                .keyboardShortcut("l")
                .disabled(model.step != .chooseBundle || !model.humbleSession.isOnBundlePage)
        }
        CommandGroup(after: .newItem) {
            Divider()
            Button("Download Ticked Files") { model.startDownload() }
                .keyboardShortcut("d")
                .disabled(!model.canDownload)
            Button("Stop All Downloads") { model.downloader.stopAll() }
                .keyboardShortcut(".")
                .disabled(!model.downloader.isBusy)
            Button("Retry Failed and Stopped Downloads") { model.downloader.retryFailed() }
                .disabled(model.downloader.totals.failed + model.downloader.totals.cancelled == 0)
            Button("Clear Finished Downloads") { model.downloader.clearFinished() }
                .disabled(model.downloader.totals.finished == 0)
            Divider()
            Button("Change Download Folder…") { model.changeDownloadFolder() }
            Button("Show Downloads in Finder") { model.showDownloadsInFinder() }
                .disabled(model.downloadFolder == nil)
            Divider()
            Button("Sign Out of Humble") { model.signOut() }
                .disabled(model.downloader.isBusy)
        }
        CommandMenu("Bundle") {
            Picker("Choose Formats By", selection: $model.profile) {
                ForEach(SelectionProfile.allCases) { Text($0.rawValue).tag($0) }
            }
            Toggle("Add PDF Backup Copy", isOn: $model.addPDFCopy)
            Divider()
            Button("Select All for Download") { model.setAllIncluded(true) }
                .disabled(model.step != .download || model.section == .downloads)
            Button("Select None for Download") { model.setAllIncluded(false) }
                .disabled(model.step != .download || model.section == .downloads)
        }
        CommandGroup(before: .sidebar) {
            ForEach(Array(AppModel.Section.allCases.enumerated()), id: \.element) { index, section in
                Toggle(section.rawValue, isOn: Binding(get: { model.section == section }, set: { if $0 { model.section = section } }))
                    .keyboardShortcut(KeyEquivalent(Character(String(index + 1))))
                    .disabled(model.step != .download || !model.availableSections.contains(section))
            }
            Divider()
        }
#if DEBUG
        CommandMenu("Debug") {
            Button("Load Sample Bundle (Simulated)") { model.loadSampleBundle() }
            Divider()
            Button("Diagnostics") { openWindow(id: "diagnostics") }
                .keyboardShortcut("d", modifiers: [.command, .option])
            Button("Test Small EPUB") { model.humbleSession.downloadSmallestVisibleEPUB() }
            Button("Inspect Order Data") { Task { await model.humbleSession.inspectOrderData() } }
            Button("Clear Log") { model.humbleSession.clearDiagnostics() }
        }
#endif
    }
}
