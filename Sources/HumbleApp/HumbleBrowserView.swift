import SwiftUI
import WebKit
import HumbleCore

struct HumbleConnectionView: View {
    let connect: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Connect Your Humble Library", systemImage: "shippingbox.and.arrow.backward")
        } description: {
            Text("Sign in directly with Humble to inspect your purchases and obtain fresh download links.")
        } actions: {
            Button("Connect to Humble…", action: connect).buttonStyle(.borderedProminent).controlSize(.large)
        }
    }
}

struct HumbleBrowserView: View {
    @Bindable var session: HumbleSession
    let disconnect: () -> Void
    let chooseDestination: () -> Void
    let onInventory: @MainActor (BundleInventory) -> Void
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Connect to Humble").font(.headline)
                    Text(session.status).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Text(session.state.rawValue).font(.caption.monospaced()).foregroundStyle(.secondary)
                Button("Destination…", action: chooseDestination)
                Button("Test Small EPUB") { session.downloadSmallestVisibleEPUB() }
                Button("Clear Log") { session.clearDiagnostics() }
                Button("Load This Bundle") { session.importVisibleDocument(onInventory: onInventory) }.buttonStyle(.borderedProminent)
                Button("Disconnect", action: disconnect)
            }.padding(12)
            Divider()
            HumbleWebView(session: session, onInventory: onInventory)
            if let capture = session.captures.first {
                Divider()
                HStack {
                    Image(systemName: "link.badge.plus")
                    VStack(alignment: .leading) {
                        Text(capture.suggestedFilename ?? "Download endpoint captured").font(.callout.bold())
                        Text(capture.displayURL).font(.caption.monospaced()).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer()
                    Text(capture.mimeType ?? "Unknown type").font(.caption).foregroundStyle(.secondary)
                }.padding(10)
            }
            if !session.diagnostics.isEmpty {
                Divider()
                List(session.diagnostics.prefix(8)) { event in
                    HStack(spacing: 8) {
                        Text(event.kind).font(.caption.monospaced()).frame(width: 145, alignment: .leading)
                        Text(event.method ?? "").font(.caption.monospaced()).frame(width: 40)
                        Text([event.host, event.path].compactMap { $0 }.joined()).font(.caption.monospaced()).lineLimit(1)
                        Spacer()
                        Text(event.detail ?? "").font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                }.frame(height: 150)
            }
        }
    }
}

private struct HumbleWebView: NSViewRepresentable {
    let session: HumbleSession
    let onInventory: @MainActor (BundleInventory) -> Void
    func makeNSView(context: Context) -> WKWebView {
        session.webView
    }
    func updateNSView(_ webView: WKWebView, context: Context) {}
    static func dismantleNSView(_ webView: WKWebView, coordinator: Void) {
        // Presentation ended. The application-owned session deliberately keeps
        // the browser, its delegates, and authenticated website data alive.
        webView.removeFromSuperview()
    }
}
