import SwiftUI
import HumbleCore

@main
struct HumbleDownApp: App {
    @State private var model = AppModel()
    var body: some Scene {
        WindowGroup { ContentView(model: model).frame(minWidth: 900, minHeight: 600) }
            .defaultSize(width: 1180, height: 760)
            .commands { AppCommands(model: model) }
        Settings { SettingsView(model: model) }
    }
}
