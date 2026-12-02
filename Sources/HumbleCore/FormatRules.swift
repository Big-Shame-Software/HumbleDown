import Foundation

/// Preferred file formats per content type, used to pick the best-quality download for each product.
public struct FormatRules: Codable, Sendable, Equatable {
    /// Preferred formats per content type, best first. Formats not listed rank after all listed ones.
    public var order: [ContentType: [FileFormat]]

    public init(order: [ContentType: [FileFormat]]) {
        self.order = order
    }

    public static let standard = FormatRules(order: [
        .comic: [.cbz, .cbr, .pdf, .epub],
        .book: [.epub, .pdf, .mobi],
        .audio: [.flac, .alac, .wav, .m4b, .mp3],
        .video: [.mp4],
        .software: [.dmg, .pkg, .zip],
        .asset: [.zip, .pdf, .epub],
        .unknown: [.zip, .pdf, .epub]
    ])

    /// 0-based position of `format` in `order[type]`; `Int.max` when absent (or the type is absent).
    public func rank(_ format: FileFormat, for type: ContentType) -> Int {
        order[type]?.firstIndex(of: format) ?? Int.max
    }

    /// The ordered list for a type (empty if none).
    public func formats(for type: ContentType) -> [FileFormat] {
        order[type] ?? []
    }
}
