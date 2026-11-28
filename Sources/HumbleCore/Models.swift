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

    public init(id: String, title: String, contentType: ContentType, variants: [DownloadVariant]) {
        self.id = id
        self.title = title
        self.contentType = contentType
        self.variants = variants
    }
}

public struct DownloadVariant: Codable, Sendable, Identifiable, Hashable {
    public var id: String
    public var format: FileFormat
    public var fileSize: Int64?
    public var sizeLabel: String?
    public var qualityLabel: String?
    public var downloadURL: URL?

    public init(id: String, format: FileFormat, fileSize: Int64?, sizeLabel: String?, qualityLabel: String? = nil, downloadURL: URL? = nil) {
        self.id = id
        self.format = format
        self.fileSize = fileSize
        self.sizeLabel = sizeLabel
        self.qualityLabel = qualityLabel
        self.downloadURL = downloadURL
    }
}

public enum ContentType: String, Codable, Sendable, CaseIterable, Hashable {
    case book, comic, audio, video, asset, software, unknown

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
