import SwiftUI
import WebKit
import HumbleCore

/// Steps 1 and 2: the Humble site, with one line saying what to do next.
struct BrowserStepView: View {
    @Bindable var model: AppModel
    private var session: HumbleSession { model.humbleSession }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 14) {
                StepIndicator(current: model.step)
                Divider().frame(height: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(headline).font(.headline)
                    Text(detail).font(.callout).foregroundStyle(.secondary).lineLimit(2)
                }
                Spacer(minLength: 12)
                if session.state == .failed {
                    Button("Reload") { session.webView.reload() }
                }
                if model.inventory != nil {
                    Button("Back to Download") { model.returnToDownloads() }
                }
                if model.step == .chooseBundle {
                    Button("Load This Bundle") { model.loadOpenBundle() }
                        .buttonStyle(.borderedProminent)
                        .disabled(!session.isOnBundlePage)
                        .help(session.isOnBundlePage ? "Read this bundle's products and formats." : "Open one bundle from your library first.")
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 10)
            Divider()
            HumbleWebView(session: session)
        }
    }

    private var headline: String {
        switch model.step {
        case .signIn: session.state == .failed ? "Humble's page didn't load" : "Sign in to Humble Bundle"
        case .chooseBundle: session.state == .failed ? "Humble's page didn't load" : session.isOnBundlePage ? "Load this bundle" : "Open the bundle you want to download"
        case .download: ""
        }
    }

    private var detail: String {
        switch model.step {
        case .signIn: session.state == .failed ? session.status : "Your login stays in HumbleDown. It is never sent anywhere except Humble."
        case .chooseBundle:
            session.isOnBundlePage
                ? "Click Load This Bundle when its formats have appeared."
                : "Click a bundle in your library below."
        case .download: ""
        }
    }
}

/// "1 Sign In › 2 Open a Bundle › 3 Download", with the current step highlighted.
struct StepIndicator: View {
    let current: AppModel.Step
    var body: some View {
        HStack(spacing: 6) {
            ForEach(AppModel.Step.allCases, id: \.self) { step in
                if step != .signIn { Image(systemName: "chevron.right").font(.caption2).foregroundStyle(.tertiary) }
                HStack(spacing: 4) {
                    Image(systemName: step.rawValue < current.rawValue ? "checkmark.circle.fill" : "\(step.rawValue).circle\(step == current ? ".fill" : "")")
                        .foregroundStyle(step == current ? Color.accentColor : .secondary)
                    Text(step.title)
                        .font(.callout.weight(step == current ? .semibold : .regular))
                        .foregroundStyle(step == current ? .primary : .secondary)
                        .lineLimit(1)
                }
            }
        }
        .fixedSize()   // never wrap a step's name; the header gives way instead
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Step \(current.rawValue) of 3: \(current.title)")
    }
}

private struct HumbleWebView: NSViewRepresentable {
    let session: HumbleSession
    func makeNSView(context: Context) -> WKWebView { session.webView }
    func updateNSView(_ webView: WKWebView, context: Context) {}
    static func dismantleNSView(_ webView: WKWebView, coordinator: Void) {
        // Presentation ended. The session keeps the browser, its delegates and the
        // signed-in website data alive, because downloads click buttons in it.
        webView.removeFromSuperview()
    }
}

#if DEBUG
/// Debug ▸ Diagnostics: the sanitized event log (no link queries, no cookies).
struct DiagnosticsView: View {
    @Bindable var session: HumbleSession
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("State: \(session.state.rawValue)").font(.callout.monospaced())
                Spacer()
                Button("Clear Log") { session.clearDiagnostics() }
            }.padding(10)
            Divider()
            Table(session.diagnostics) {
                TableColumn("Time") { Text($0.timestamp, format: .dateTime.hour().minute().second()).monospacedDigit() }.width(70)
                TableColumn("Event") { Text($0.kind).font(.callout.monospaced()) }.width(min: 140, ideal: 180)
                TableColumn("Where") { Text([$0.method, $0.host, $0.path].compactMap { $0 }.joined(separator: " ")).lineLimit(1) }
                TableColumn("Detail") { Text($0.detail ?? "").foregroundStyle(.secondary).lineLimit(1) }
            }
        }
        .frame(minWidth: 760, minHeight: 360)
    }
}
#endif
