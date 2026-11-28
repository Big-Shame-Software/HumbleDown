import Foundation

public enum ImportError: LocalizedError {
    case unreadable
    case noProducts

    public var errorDescription: String? {
        switch self {
        case .unreadable: "The archive is not readable as HTML."
        case .noProducts: "No downloadable products were found in this archive."
        }
    }
}

public struct HumbleHTMLParser: Sendable {
    public init() {}

    public func parse(url: URL) throws -> BundleInventory {
        guard let data = try? Data(contentsOf: url),
              let html = String(data: data, encoding: .utf8) else { throw ImportError.unreadable }
        return try parse(html: html, sourceFilename: url.lastPathComponent)
    }

    public func parse(html: String, sourceFilename: String = "Imported Archive.html") throws -> BundleInventory {
        let title = capture(#"<title[^>]*>(.*?)</title>"#, in: html)
            .map(cleanText) ?? capture(#"<next-route-announcer[^>]*>.*?<div[^>]*>(.*?)</div>"#, in: html)
            .map(cleanText) ?? "Imported Humble Bundle"

        var inert = html
        inert = replacing(#"(?is)<style\b[^>]*>.*?</style>"#, in: inert, with: "\n")
        inert = replacing(#"(?is)<script\b[^>]*>.*?</script>"#, in: inert, with: "\n")
        inert = replacing(#"(?is)<svg\b[^>]*>.*?</svg>"#, in: inert, with: "\n")
        inert = replacing(#"(?is)<[^>]+>"#, in: inert, with: "\n")
        let lines = inert.components(separatedBy: .newlines)
            .map(cleanText)
            .filter { !$0.isEmpty }

        let formats = Set(FileFormat.allCases.filter { $0 != .unknown }.map(\.label))
        var gathered: [(String, FileFormat, String)] = []
        var index = 0
        while index + 2 < lines.count {
            let productTitle = lines[index]
            let firstFormat = lines[index + 1].uppercased()
            guard formats.contains(firstFormat), isSize(lines[index + 2]),
                  !productTitle.localizedCaseInsensitiveContains("download type") else {
                index += 1
                continue
            }
            var variantIndex = index + 1
            while variantIndex + 1 < lines.count {
                let formatText = lines[variantIndex].uppercased()
                guard formats.contains(formatText), isSize(lines[variantIndex + 1]) else { break }
                gathered.append((productTitle, FileFormat(label: formatText), trimSize(lines[variantIndex + 1])))
                variantIndex += 2
            }
            index = variantIndex
        }

        guard !gathered.isEmpty else { throw ImportError.noProducts }
        var order: [String] = []
        var grouped: [String: (title: String, variants: [DownloadVariant])] = [:]
        for (productTitle, format, size) in gathered {
            let key = productTitle.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            if grouped[key] == nil { order.append(key); grouped[key] = (productTitle, []) }
            let variantID = stableID("\(key)-\(format.rawValue)-\(size)")
            if grouped[key]?.variants.contains(where: { $0.id == variantID }) == false {
                grouped[key]?.variants.append(.init(id: variantID, format: format, fileSize: parseSize(size), sizeLabel: size))
            }
        }

        let products = order.compactMap { key -> Product? in
            guard let value = grouped[key] else { return nil }
            let type = classify(value.variants.map(\.format))
            return Product(id: stableID(key), title: value.title, contentType: type, variants: value.variants)
        }
        return BundleInventory(id: stableID(title), title: title, sourceFilename: sourceFilename, products: products)
    }

    private func classify(_ formats: [FileFormat]) -> ContentType {
        if formats.contains(.cbz) || formats.contains(.cbr) { return .comic }
        if formats.contains(where: { [.flac, .alac, .wav, .m4b, .mp3].contains($0) }) { return .audio }
        if formats.contains(where: { [.epub, .mobi, .pdf].contains($0) }) { return .book }
        if formats.contains(.mp4) { return .video }
        if formats.contains(where: { [.dmg, .pkg].contains($0) }) { return .software }
        if formats.contains(.zip) { return .asset }
        return .unknown
    }

    private func isSize(_ value: String) -> Bool {
        value.range(of: #"^\(?\s*[0-9]+(?:\.[0-9]+)?\s*(?:KB|MB|GB|TB)\s*\)?$"#, options: [.regularExpression, .caseInsensitive]) != nil
    }

    private func trimSize(_ value: String) -> String {
        value.trimmingCharacters(in: CharacterSet(charactersIn: "() "))
    }

    private func parseSize(_ value: String) -> Int64? {
        let parts = value.uppercased().split(separator: " ")
        guard parts.count == 2, let number = Double(parts[0]) else { return nil }
        let multiplier: Double = switch parts[1] { case "KB": 1_000; case "MB": 1_000_000; case "GB": 1_000_000_000; case "TB": 1_000_000_000_000; default: 1 }
        return Int64(number * multiplier)
    }

    private func capture(_ pattern: String, in text: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range(at: 1), in: text) else { return nil }
        return String(text[range])
    }

    private func replacing(_ pattern: String, in text: String, with replacement: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return text }
        return regex.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: replacement)
    }

    private func cleanText(_ value: String) -> String {
        value.replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&#x27;", with: "'")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func stableID(_ value: String) -> String {
        String(value.utf8.reduce(UInt64(14_695_981_039_346_656_037)) { ($0 ^ UInt64($1)) &* 1_099_511_628_211 }, radix: 16)
    }
}
