import SwiftUI
import BSSFeedback
import HumbleCore

@main
struct HumbleDownApp: App {
    @State private var model = AppModel()
    var body: some Scene {
        Window("HumbleDown", id: "main") {
            ContentView(model: model).frame(minWidth: 960, minHeight: 600)
        }
        .defaultSize(width: 1200, height: 780)
        .commands { AppCommands(model: model) }
        .commands { FeedbackCommands(repository: "Big-Shame-Software/HumbleDown") }
        Settings { SettingsView(model: model) }
        Window("About HumbleDown", id: "about") { AboutView() }
            .windowResizability(.contentSize)
            .windowStyle(.hiddenTitleBar)
            .restorationBehavior(.disabled)
#if DEBUG
        Window("Diagnostics", id: "diagnostics") { DiagnosticsView(session: model.humbleSession) }
            .defaultSize(width: 900, height: 420)
#endif
    }
}
