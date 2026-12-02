import SwiftUI
import HumbleCore

struct SettingsView: View {
    @Bindable var model: AppModel
    @State private var tab = UserDefaults.standard.string(forKey: "ScreenshotState") == "settings-formats" ? "formats" : "general"
    var body: some View {
        TabView(selection: $tab) {
            Tab("General", systemImage: "gearshape", value: "general") { GeneralSettings(model: model) }
            Tab("Formats", systemImage: "list.number", value: "formats") { FormatSettings(model: model) }
        }
        .frame(width: 500)
    }
}

private struct GeneralSettings: View {
    @Bindable var model: AppModel
    var body: some View {
        Form {
            Picker("Choose formats by", selection: $model.profile) {
                ForEach(SelectionProfile.allCases) { Text($0.rawValue).tag($0) }
            }
            Stepper("Downloads at once: \(model.concurrentDownloads)", value: $model.concurrentDownloads, in: 1...8)
        }
        .formStyle(.grouped)
        .frame(minHeight: 160)
    }
}

/// Which format Best Quality picks for each kind of item, best first.
private struct FormatSettings: View {
    @Bindable var model: AppModel
    private let types: [(ContentType, String)] = [(.comic, "Comics"), (.book, "Books"), (.audio, "Audio"), (.video, "Video")]
    var body: some View {
        Form {
            Section {
                Text("Best Quality downloads the first format on each list that a product offers. Within one format it prefers a file labelled HQ, then the larger file.")
                    .foregroundStyle(.secondary)
            }
            ForEach(types, id: \.0) { type, title in
                Section(title) {
                    let formats = model.rules.formats(for: type)
                    ForEach(Array(formats.enumerated()), id: \.element) { index, format in
                        HStack {
                            Text("\(index + 1).").monospacedDigit().foregroundStyle(.secondary)
                            Text(format.label)
                            Spacer()
                            Button { model.moveFormat(format, by: -1, for: type) } label: { Image(systemName: "chevron.up") }
                                .buttonStyle(.borderless).disabled(index == 0)
                                .accessibilityLabel("Move \(format.label) up")
                            Button { model.moveFormat(format, by: 1, for: type) } label: { Image(systemName: "chevron.down") }
                                .buttonStyle(.borderless).disabled(index == formats.count - 1)
                                .accessibilityLabel("Move \(format.label) down")
                        }
                    }
                }
            }
            Section {
                Button("Restore Default Order") { model.rules = .standard }
                    .disabled(model.rules == .standard)
            }
        }
        .formStyle(.grouped)
        .frame(minHeight: 480, idealHeight: 560)
    }
}
