#if DEBUG
import AppKit
import SwiftUI
import HumbleCore

/// Debug-only screenshot mode for the docs (docs/screenshots.md). Launch arguments put the app straight
/// into one state, so shots need no clicks:
///   -ScreenshotState sign-in | bundle-strip | product-list | downloading | downloads-list | settings-formats | about
///   -ScreenshotAppearance light | dark
/// Every state after sign-in uses the simulated sample bundle; nothing touches Humble or writes files.
enum ScreenshotMode {
    static var state: String? { UserDefaults.standard.string(forKey: "ScreenshotState") }
    static var isActive: Bool { state != nil }

    /// Called once the model exists.
    @MainActor static func prepare(_ model: AppModel) {
        guard let state else { return }
        switch UserDefaults.standard.string(forKey: "ScreenshotAppearance") {
        case "dark": NSApp?.appearance = NSAppearance(named: .darkAqua)
        case "light": NSApp?.appearance = NSAppearance(named: .aqua)
        default: break
        }
        switch state {
        case "bundle-strip":
            // Step 2's header as it looks on a bundle page; the web page below is cropped out of the shot.
            model.humbleSession.simulateBundlePageForScreenshot()
        case "product-list", "settings-formats", "about":
            model.loadSampleBundle()
            model.selectedProductIDs = ["sample-book-3"]
        case "downloading", "downloads-list":
            model.loadSampleBundle()
            model.selectedProductIDs = ["sample-book-3"]
            if state == "downloads-list" { model.section = .downloads }
            model.startSampleDownloadForScreenshot()
        default:
            break   // sign-in: the fresh container is signed out already
        }
    }
}

/// Opens the Settings or About window when a screenshot state asks for it, and sets the main window size.
struct ScreenshotWindowOpener: ViewModifier {
    @Environment(\.openSettings) private var openSettings
    @Environment(\.openWindow) private var openWindow
    func body(content: Content) -> some View {
        content.onAppear {
            guard let state = ScreenshotMode.state else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                if let window = NSApp.windows.first(where: { $0.identifier?.rawValue.hasPrefix("main") == true }) ?? NSApp.mainWindow {
                    window.setContentSize(NSSize(width: 1200, height: 780))
                }
                if state == "settings-formats" { openSettings() }
                if state == "about" { openWindow(id: "about") }
            }
        }
    }
}
#endif
