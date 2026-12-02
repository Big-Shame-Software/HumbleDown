import Foundation
import Testing
@testable import HumbleCore

private func variant(_ id: String, _ format: FileFormat, size: Int64? = nil, quality: String? = nil) -> DownloadVariant {
    DownloadVariant(id: id, format: format, fileSize: size, sizeLabel: nil, qualityLabel: quality)
}

private func product(_ type: ContentType, _ variants: [DownloadVariant]) -> Product {
    Product(id: "made-up-product", title: "Made-up Product", contentType: type, variants: variants)
}

private func chosenIDs(_ products: [Product], _ profile: SelectionProfile, rules: FormatRules = .standard) -> [[String]] {
    SelectionEngine(rules: rules).select(products: products, profile: profile).map { $0.selectedVariants.map(\.id) }
}

@Test func bestPicksCBZOverPDFForComic() {
    let comic = product(.comic, [variant("pdf", .pdf, size: 900), variant("cbz", .cbz, size: 100)])
    #expect(chosenIDs([comic], .best) == [["cbz"]])
}

@Test func bestPicksEPUBOverPDFForBook() {
    let book = product(.book, [variant("pdf", .pdf, size: 900), variant("epub", .epub, size: 100)])
    #expect(chosenIDs([book], .best) == [["epub"]])
}

@Test func bestPicksCBROverPDFWhenNoCBZ() {
    let comic = product(.comic, [variant("pdf", .pdf, size: 900), variant("cbr", .cbr, size: 100)])
    #expect(chosenIDs([comic], .best) == [["cbr"]])
}

@Test func bestPrefersHighQualityLabelOverLargerPlainFile() {
    let book = product(.book, [
        variant("plain", .pdf, size: 5_000),
        variant("hq", .pdf, size: 1_000, quality: "PDF (HQ)")
    ])
    #expect(chosenIDs([book], .best) == [["hq"]])
}

@Test func bestPrefersLargerFileWhenQualityIsEqual() {
    let book = product(.book, [variant("small", .pdf, size: 1_000), variant("large", .pdf, size: 2_000)])
    #expect(chosenIDs([book], .best) == [["large"]])
}

@Test func bestDoesNotChooseUnknownFormatWhenKnownExists() {
    let book = product(.book, [variant("unknown", .unknown, size: 10_000), variant("epub", .epub, size: 100)])
    #expect(chosenIDs([book], .best) == [["epub"]])
}

@Test func bestPicksOneUnknownWhenOnlyUnknownExists() {
    let book = product(.book, [variant("unknown-small", .unknown, size: 50), variant("unknown-large", .unknown, size: 100)])
    #expect(chosenIDs([book], .best) == [["unknown-large"]])
}

@Test func customRulesChangeBestPick() {
    let rules = FormatRules(order: [.book: [.pdf, .epub]])
    let book = product(.book, [variant("epub", .epub, size: 100), variant("pdf", .pdf, size: 900)])
    #expect(chosenIDs([book], .best, rules: rules) == [["pdf"]])
}

@Test func balancedMatchesBest() {
    let book = product(.book, [variant("pdf", .pdf, size: 900), variant("epub", .epub, size: 100)])
    #expect(chosenIDs([book], .balanced) == chosenIDs([book], .best))
}

@Test func archivalBookKeepsEPUBAndPDF() {
    let book = product(.book, [variant("pdf", .pdf, size: 900), variant("epub", .epub, size: 100)])
    let selections = SelectionEngine().select(products: [book], profile: .archival)
    #expect(Set(selections[0].selectedVariants.map(\.format)) == [.epub, .pdf])
    #expect(selections[0].selectedVariants.count == 2)
}

@Test func archivalComicKeepsCBZOnly() {
    let comic = product(.comic, [variant("pdf", .pdf, size: 900), variant("cbz", .cbz, size: 100)])
    let selections = SelectionEngine().select(products: [comic], profile: .archival)
    #expect(selections[0].selectedVariants.map(\.format) == [.cbz])
}

@Test func compactPicksSmallestFile() {
    let book = product(.book, [variant("pdf", .pdf, size: 900), variant("epub", .epub, size: 100)])
    #expect(chosenIDs([book], .compact) == [["epub"]])
}

@Test func everythingKeepsAllVariants() {
    let book = product(.book, [variant("pdf", .pdf, size: 900), variant("epub", .epub, size: 100)])
    #expect(chosenIDs([book], .everything) == [["pdf", "epub"]])
}

@Test func comicReasonExplainsChoice() {
    let comic = product(.comic, [variant("pdf", .pdf, size: 900), variant("cbz", .cbz, size: 100)])
    let selections = SelectionEngine().select(products: [comic], profile: .best)
    #expect(selections[0].reason == "CBZ is the preferred format for comics (CBZ › CBR › PDF › EPUB).")
}

@Test func formatRulesEncodeAsObjectKeyedByContentType() throws {
    let data = try JSONEncoder().encode(FormatRules.standard)
    let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
    let order = object?["order"] as? [String: Any]
    #expect(order?["comic"] as? [String] == ["cbz", "cbr", "pdf", "epub"])
    #expect(order?["book"] as? [String] == ["epub", "pdf", "mobi"])
}

@Test func formatRulesRoundTrip() throws {
    let data = try JSONEncoder().encode(FormatRules.standard)
    let decoded = try JSONDecoder().decode(FormatRules.self, from: data)
    #expect(decoded == FormatRules.standard)
}

@Test func rankOfAbsentFormatIsIntMax() {
    #expect(FormatRules.standard.rank(.mp3, for: .comic) == Int.max)
    #expect(FormatRules.standard.rank(.cbz, for: .comic) == 0)
}

@Test func productWithNoVariantsSelectsNothing() {
    let empty = product(.book, [])
    let selections = SelectionEngine().select(products: [empty], profile: .best)
    #expect(selections[0].selectedVariants.isEmpty)
    #expect(selections[0].reason == "No downloadable files.")
}

@Test func bestProfileIsFirstCase() {
    #expect(SelectionProfile.allCases.first == .best)
    #expect(SelectionProfile.best.rawValue == "Best Quality")
}
