import AppKit
import SwiftUI

/// Branded About window (styleguide §2, §9): app icon with a starburst, Library and Utilities surface,
/// the publisher mark, "Filed under", and the N©! line.
struct AboutView: View {
    @Environment(\.colorScheme) private var colorScheme

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "development"
        let build = info?["CFBundleVersion"] as? String ?? "0"
        return "Version \(short) (\(build))"
    }

    var body: some View {
        VStack(spacing: 14) {
            ZStack(alignment: .topTrailing) {
                Image(nsImage: NSApplication.shared.applicationIconImage)
                    .resizable()
                    .frame(width: 128, height: 128)
                    .accessibilityLabel("HumbleDown icon")
                Starburst(size: 32).offset(x: 20, y: -6)
            }
            .padding(.top, 8)
            VStack(spacing: 4) {
                Text("HumbleDown").font(.title.weight(.semibold))
                Text(version).font(.callout).foregroundStyle(.secondary)
            }
            Text("Gets the bundles you bought off Humble's shelf and onto your disk, in the best format, all at once.")
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Text("Filed under: Utilities, File Management")
                .font(.caption)
                .foregroundStyle(.secondary)
            Image("BigShameLogo")
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: 200)
                .accessibilityLabel("Big Shame Software")
            VStack(spacing: 2) {
                Text("N©! Big Shame Software 2026")
                Text("a Big Shame Software app · public domain")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 24)
        .frame(width: 360)
        .background(BSSBrand.surface(colorScheme, category: .libraryUtilities))
    }
}

/// Three-ray starburst accent in magenta, yellow and cyan (brand moments only).
struct Starburst: View {
    var size: CGFloat = 28

    var body: some View {
        Canvas { ctx, s in
            let rays: [(angle: Double, color: Color)] = [
                (-80, BSSBrand.hotMagenta), (-45, BSSBrand.sunshineYellow), (-10, BSSBrand.aquaCyan),
            ]
            let origin = CGPoint(x: s.width * 0.05, y: s.height * 0.95)
            for ray in rays {
                let a = ray.angle * .pi / 180
                let inner = s.width * 0.35, outer = s.width * 0.95
                var p = Path()
                p.move(to: CGPoint(x: origin.x + cos(a) * inner, y: origin.y + sin(a) * inner))
                p.addLine(to: CGPoint(x: origin.x + cos(a) * outer, y: origin.y + sin(a) * outer))
                ctx.stroke(p, with: .color(ray.color), style: StrokeStyle(lineWidth: s.width * 0.16, lineCap: .round))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Empty-state art: the bundle box, plus one plain line (styleguide §9).
struct BrandEmptyState: View {
    let title: String
    let message: String
    var body: some View {
        ContentUnavailableView {
            VStack(spacing: 10) {
                Image("EmptyBundle").resizable().interpolation(.none).scaledToFit().frame(width: 96, height: 96)
                    .accessibilityHidden(true)
                Text(title)
            }
        } description: {
            Text(message)
        }
    }
}
