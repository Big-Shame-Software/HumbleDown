import Foundation

public enum SelectionProfile: String, CaseIterable, Identifiable, Sendable {
    case best = "Best Quality"
    case archival = "Archival"
    case balanced = "Balanced"
    case compact = "Compact"
    case everything = "Everything"
    public var id: Self { self }
}

public struct SelectionEngine: Sendable {
    public let rules: FormatRules

    public init(rules: FormatRules = .standard) {
        self.rules = rules
    }

    public func select(products: [Product], profile: SelectionProfile) -> [Selection] {
        products.map { product in
            let result = choose(product, profile: profile)
            return Selection(product: product, selectedVariantIDs: Set(result.variants.map(\.id)), reason: result.reason, confidence: "High")
        }
    }

    private func choose(_ product: Product, profile: SelectionProfile) -> (variants: [DownloadVariant], reason: String) {
        let noFiles = "No downloadable files."
        guard !product.variants.isEmpty else { return ([], noFiles) }
        switch profile {
        case .everything:
            return (product.variants, "Every available representation is included.")
        case .compact:
            let smallest = Array(product.variants.sorted { ($0.fileSize ?? .max) < ($1.fileSize ?? .max) }.prefix(1))
            return (smallest, "The smallest available representation is selected.")
        case .best, .balanced:
            guard let top = ordered(product).first else { return ([], noFiles) }
            return ([top], bestReason(product, top: top))
        case .archival:
            let ranked = ordered(product)
            guard let top = ranked.first else { return ([], noFiles) }
            if product.contentType == .book,
               let complement = ranked.first(where: { $0.format != top.format && [.epub, .pdf].contains($0.format) }) {
                let text = "\(top.format.label) plus \(complement.format.label) as a second copy\(orderSuffix(for: product.contentType))."
                return ([top, complement], text)
            }
            return ([top], bestReason(product, top: top))
        }
    }

    /// Variants best first: known formats only when any exist, then by rule rank, quality score,
    /// and file size (largest first). Ties keep the original order.
    private func ordered(_ product: Product) -> [DownloadVariant] {
        let known = product.variants.filter { $0.format != .unknown }
        let pool = known.isEmpty ? product.variants : known
        let type = product.contentType
        return pool.enumerated().sorted { lhs, rhs in
            let a = lhs.element
            let b = rhs.element
            let rankA = rules.rank(a.format, for: type)
            let rankB = rules.rank(b.format, for: type)
            if rankA != rankB { return rankA < rankB }
            let qualityA = qualityScore(a)
            let qualityB = qualityScore(b)
            if qualityA != qualityB { return qualityA > qualityB }
            let sizeA = a.fileSize ?? 0
            let sizeB = b.fileSize ?? 0
            if sizeA != sizeB { return sizeA > sizeB }
            return lhs.offset < rhs.offset
        }.map { $0.element }
    }

    private func qualityScore(_ variant: DownloadVariant) -> Int {
        let label = (variant.qualityLabel ?? "").lowercased()
        let higher = ["hq", "high", "hd", "1080", "4k", "lossless"].contains { label.contains($0) }
        let lower = ["lq", "low", "mobile", "small", "sd"].contains { label.contains($0) }
        return (higher ? 1 : 0) - (lower ? 1 : 0)
    }

    private func bestReason(_ product: Product, top: DownloadVariant) -> String {
        let type = product.contentType
        var text = "\(top.format.label) is the preferred format for \(pluralNoun(for: type))\(orderSuffix(for: type))."
        if let quality = top.qualityLabel,
           product.variants.filter({ $0.format == top.format }).count > 1 {
            text += " Chose \(quality) over other \(top.format.label) files."
        }
        return text
    }

    /// " (CBZ › CBR › PDF › EPUB)" for the type's rule list, or "" when the list is empty.
    private func orderSuffix(for type: ContentType) -> String {
        let labels = rules.formats(for: type).map(\.label)
        return labels.isEmpty ? "" : " (\(labels.joined(separator: " › ")))"
    }

    private func pluralNoun(for type: ContentType) -> String {
        switch type {
        case .book: "books"
        case .comic: "comics"
        case .audio: "audio"
        case .video: "video"
        case .software: "software"
        case .asset: "assets"
        case .unknown: "other items"
        }
    }
}
