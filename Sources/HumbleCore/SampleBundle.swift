import Foundation

/// A made-up bundle for screenshots and demos. Every title, size and checksum is invented;
/// nothing here comes from Humble or from anyone's library. Downloads of it are simulated
/// by the app (no network, no files written).
public enum SampleBundle {
    /// The id the app uses to recognise the sample and simulate its downloads.
    public static let id = "sample-simulated-bundle"
    public static let title = "Sample Bundle (Simulated)"

    /// Product ids whose simulated download ends with a note (listing out of date) or a failure,
    /// so screenshots can show those states too.
    public static let simulatedWarningProductID = "sample-comic-2"
    public static let simulatedFailureProductID = "sample-book-4"

    public static func inventory(date: Date = .now) -> BundleInventory {
        let products: [Product] = [
            book("sample-book-1", "The Lighthouse Ledger", epub: 2_140_000, pdf: 9_800_000),
            book("sample-book-2", "Night Train to Nowhere in Particular", epub: 1_620_000, pdf: 7_400_000),
            book("sample-book-3", "A Field Guide to Imaginary Birds", epub: 4_850_000, pdf: 38_200_000, hqPDF: 92_500_000),
            book("sample-book-4", "The Quiet Cartographer", epub: 1_310_000, pdf: 6_050_000),
            book("sample-book-5", "Notes from a Floppy Disk", epub: 980_000, pdf: nil, mobi: 1_150_000),
            comic("sample-comic-1", "Starlight Courier Vol. 1", cbz: 312_000_000, pdf: 188_000_000),
            comic("sample-comic-2", "Starlight Courier Vol. 2", cbz: 296_000_000, pdf: 176_000_000),
            comic("sample-comic-3", "The Brass Detective", cbz: 241_000_000, pdf: nil, cbr: 239_000_000),
            comic("sample-comic-4", "Weather Station Seven", cbz: nil, pdf: 154_000_000),
            Product(id: "sample-audio-1", title: "Rain on a Tin Roof (Audiobook)", contentType: .audio,
                    variants: [variant("sample-audio-1", .mp3, 182_000_000, "rain-on-a-tin-roof.mp3"),
                               variant("sample-audio-1", .flac, 846_000_000, "rain-on-a-tin-roof.flac")]),
            Product(id: "sample-key-1", title: "Bonus Game Key (Simulated)", contentType: .unknown, variants: [],
                    isRedeemable: true, entitlementType: "key"),
        ]
        return BundleInventory(id: id, title: title, sourceFilename: "Simulated sample", importedAt: date, products: products)
    }

    private static func book(_ id: String, _ title: String, epub: Int64, pdf: Int64?, mobi: Int64? = nil, hqPDF: Int64? = nil) -> Product {
        let slug = fileSlug(title)
        var variants = [variant(id, .epub, epub, "\(slug).epub")]
        if let pdf { variants.append(variant(id, .pdf, pdf, "\(slug).pdf")) }
        if let hqPDF { variants.append(variant(id, .pdf, hqPDF, "\(slug)-hq.pdf", quality: "PDF (HQ)")) }
        if let mobi { variants.append(variant(id, .mobi, mobi, "\(slug).mobi")) }
        return Product(id: id, title: title, contentType: ContentType.classify(variants.map(\.format)), variants: variants)
    }

    private static func comic(_ id: String, _ title: String, cbz: Int64?, pdf: Int64?, cbr: Int64? = nil) -> Product {
        let slug = fileSlug(title)
        var variants: [DownloadVariant] = []
        if let cbz { variants.append(variant(id, .cbz, cbz, "\(slug).cbz")) }
        if let cbr { variants.append(variant(id, .cbr, cbr, "\(slug).cbr")) }
        if let pdf { variants.append(variant(id, .pdf, pdf, "\(slug).pdf")) }
        // Like real bundles, a comic offered only as PDF is classed by its formats, so Weather Station Seven
        // shows up as a book (a documented limitation).
        let type: ContentType = variants.contains { $0.format == .cbz || $0.format == .cbr } ? .comic : .book
        return Product(id: id, title: title, contentType: type, variants: variants)
    }

    private static func variant(_ productID: String, _ format: FileFormat, _ bytes: Int64, _ fileName: String, quality: String? = nil) -> DownloadVariant {
        DownloadVariant(id: "\(productID)-\(fileName)", format: format, fileSize: bytes,
                        sizeLabel: ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file),
                        qualityLabel: quality, downloadURL: nil, md5: nil, platform: "sample", fetchedAt: nil, fileName: fileName)
    }

    private static func fileSlug(_ title: String) -> String {
        title.lowercased().map { $0.isLetter || $0.isNumber ? $0 : "-" }
            .reduce(into: "") { result, c in if !(c == "-" && result.hasSuffix("-")) { result.append(c) } }
            .trimmingCharacters(in: CharacterSet(charactersIn: "-"))
    }
}
