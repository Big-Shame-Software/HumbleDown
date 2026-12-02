import Foundation

public struct BundleInventory: Codable, Sendable, Identifiable {
    public var id: String
    public var title: String
    public var sourceFilename: String
    public var importedAt: Date
    public var products: [Product]

    public init(id: String, title: String, sourceFilename: String, importedAt: Date = .now, products: [Product]) {
        self.id = id
        self.title = title
        self.sourceFilename = sourceFilename
        self.importedAt = importedAt
        self.products = products
    }
}

public struct Product: Codable, Sendable, Identifiable, Hashable {
    public var id: String
    public var title: String
    public var contentType: ContentType
    public var variants: [DownloadVariant]
    /// The entitlement can be redeemed for a key. The app does not show or redeem keys yet.
    public var isRedeemable: Bool
    /// Humble's raw entitlement `type`, unchanged.
    public var entitlementType: String?
    /// Humble marks the entitlement as expired.
    public var isExpired: Bool

    /// A product with a redeemable key and no downloadable files.
    public var isKeyOnly: Bool { variants.isEmpty && isRedeemable }

    public init(id: String, title: String, contentType: ContentType, variants: [DownloadVariant], isRedeemable: Bool = false, entitlementType: String? = nil, isExpired: Bool = false) {
        self.id = id
        self.title = title
        self.contentType = contentType
        self.variants = variants
        self.isRedeemable = isRedeemable
        self.entitlementType = entitlementType
        self.isExpired = isExpired
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, contentType, variants, isRedeemable, entitlementType, isExpired
    }

    /// The three entitlement fields are optional on decode so JSON written before they existed still loads.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        contentType = try container.decode(ContentType.self, forKey: .contentType)
        variants = try container.decode([DownloadVariant].self, forKey: .variants)
        isRedeemable = try container.decodeIfPresent(Bool.self, forKey: .isRedeemable) ?? false
        entitlementType = try container.decodeIfPresent(String.self, forKey: .entitlementType)
        isExpired = try container.decodeIfPresent(Bool.self, forKey: .isExpired) ?? false
    }
}

public struct DownloadVariant: Codable, Sendable, Identifiable, Hashable {
    public var id: String
    public var format: FileFormat
    public var fileSize: Int64?
    public var sizeLabel: String?
    public var qualityLabel: String?
    /// Signed web link. Never encoded (see `CodingKeys`).
    public var downloadURL: URL?
    public var md5: String?
    public var sha1: String?
    public var platform: String?
    /// Import time of the signed link. Never encoded (see `CodingKeys`).
    public var fetchedAt: Date?
    /// Humble's file name for this format (e.g. `book.epub`); the signed CDN link ends with it.
    public var fileName: String?

    public init(id: String, format: FileFormat, fileSize: Int64?, sizeLabel: String?, qualityLabel: String? = nil, downloadURL: URL? = nil, md5: String? = nil, sha1: String? = nil, platform: String? = nil, fetchedAt: Date? = nil, fileName: String? = nil) {
        self.id = id
        self.format = format
        self.fileSize = fileSize
        self.sizeLabel = sizeLabel
        self.qualityLabel = qualityLabel
        self.downloadURL = downloadURL
        self.md5 = md5
        self.sha1 = sha1
        self.platform = platform
        self.fetchedAt = fetchedAt
        self.fileName = fileName
    }

    /// `downloadURL` and `fetchedAt` are deliberately absent so signed links are never serialized.
    /// They decode as nil.
    private enum CodingKeys: String, CodingKey {
        case id, format, fileSize, sizeLabel, qualityLabel, md5, sha1, platform, fileName
    }
}

public enum ContentType: String, Codable, Sendable, CaseIterable, Hashable, CodingKeyRepresentable {
    case book, comic, audio, video, asset, software, unknown

    public static func classify(_ formats: [FileFormat]) -> ContentType {
        if formats.contains(.cbz) || formats.contains(.cbr) { return .comic }
        if formats.contains(where: { [.flac, .alac, .wav, .m4b, .mp3].contains($0) }) { return .audio }
        if formats.contains(where: { [.epub, .mobi, .pdf].contains($0) }) { return .book }
        if formats.contains(.mp4) { return .video }
        if formats.contains(where: { [.dmg, .pkg].contains($0) }) { return .software }
        if formats.contains(.zip) { return .asset }
        return .unknown
    }

    public var label: String { rawValue.capitalized }
    public var symbol: String {
        switch self {
        case .book: "books.vertical"
        case .comic: "rectangle.stack"
        case .audio: "waveform"
        case .video: "film"
        case .asset: "archivebox"
        case .software: "macwindow"
        case .unknown: "doc"
        }
    }
}

public enum FileFormat: String, Codable, Sendable, CaseIterable, Hashable {
    case epub, pdf, mobi, cbz, cbr, flac, alac, wav, m4b, mp3, mp4, zip, dmg, pkg, unknown

    public init(label: String) { self = Self(rawValue: label.lowercased()) ?? .unknown }
    public var label: String { rawValue.uppercased() }
}

public struct Selection: Sendable, Identifiable {
    public var id: String { product.id }
    public let product: Product
    public var selectedVariantIDs: Set<String>
    public let reason: String
    public let confidence: String

    public var selectedVariants: [DownloadVariant] {
        product.variants.filter { selectedVariantIDs.contains($0.id) }
    }
}
