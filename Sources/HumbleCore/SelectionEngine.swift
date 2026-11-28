import Foundation

public enum SelectionProfile: String, CaseIterable, Identifiable, Sendable {
    case archival = "Archival"
    case balanced = "Balanced"
    case compact = "Compact"
    case everything = "Everything"
    public var id: Self { self }
}

public struct SelectionEngine: Sendable {
    public init() {}

    public func select(products: [Product], profile: SelectionProfile) -> [Selection] {
        products.map { product in
            let chosen: [DownloadVariant]
            let reason: String
            switch profile {
            case .everything:
                chosen = product.variants
                reason = "Every available representation is included."
            case .compact:
                chosen = Array(product.variants.sorted { ($0.fileSize ?? .max) < ($1.fileSize ?? .max) }.prefix(1))
                reason = "The smallest available representation is selected."
            case .balanced:
                chosen = preferred(product: product, complementary: false)
                reason = "The preferred format for this content type is selected."
            case .archival:
                chosen = preferred(product: product, complementary: true)
                reason = product.contentType == .book
                    ? "The preferred edition plus a complementary fixed or reflowable representation is preserved when available."
                    : "The strongest preservation-oriented representation is selected."
            }
            return Selection(product: product, selectedVariantIDs: Set(chosen.map(\.id)), reason: reason, confidence: "High")
        }
    }

    private func preferred(product: Product, complementary: Bool) -> [DownloadVariant] {
        let ranking: [FileFormat] = switch product.contentType {
        case .comic: [.cbz, .cbr, .pdf]
        case .book: [.epub, .pdf, .mobi]
        case .audio: [.flac, .alac, .wav, .m4b, .mp3]
        case .video: [.mp4]
        case .software: [.dmg, .pkg, .zip]
        default: [.zip, .pdf, .epub]
        }
        let sorted = product.variants.sorted {
            (ranking.firstIndex(of: $0.format) ?? 999, -($0.fileSize ?? 0)) <
            (ranking.firstIndex(of: $1.format) ?? 999, -($1.fileSize ?? 0))
        }
        guard complementary, product.contentType == .book else { return Array(sorted.prefix(1)) }
        var result = Array(sorted.prefix(1))
        if let first = result.first, let complement = sorted.first(where: { $0.format != first.format && [.epub, .pdf].contains($0.format) }) {
            result.append(complement)
        }
        return result
    }
}
