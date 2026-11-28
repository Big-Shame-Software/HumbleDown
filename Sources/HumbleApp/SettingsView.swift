import SwiftUI
import HumbleCore

struct SettingsView: View {
    @Bindable var model: AppModel
    var body: some View {
        Form {
            Picker("Default selection profile", selection: $model.profile) {
                ForEach(SelectionProfile.allCases) { Text($0.rawValue).tag($0) }
            }
            Stepper("Concurrent downloads: \(model.concurrentDownloads)", value: $model.concurrentDownloads, in: 1...8)
            LabeledContent("Privacy") { Text("Archives are parsed locally").foregroundStyle(.secondary) }
        }.formStyle(.grouped).frame(width: 480, height: 220)
    }
}
