import Foundation
import Testing
@testable import HumbleCore

private let fetchedAt = Date(timeIntervalSince1970: 1_800_000_000)

private func parse(_ json: String, bundleID: String = "bundle-test") throws -> BundleInventory {
    try EntitlementParser().parse(data: Data(json.utf8), bundleID: bundleID, fetchedAt: fetchedAt)
}

private func expectImportError(_ expected: ImportError, _ json: String) {
    do {
        _ = try parse(json)
        Issue.record("Expected \(expected) to be thrown")
    } catch let error as ImportError {
        #expect(error == expected)
    } catch {
        Issue.record("Expected ImportError, got \(error)")
    }
}

private let happyPath = """
{
  "bundleTitle": "  Example Bundle  ",
  "entitlements": [
    {
      "id": "ent-1",
      "title": "  Example Book  ",
      "type": "ebook",
      "expired": false,
      "unavailableAfter": "2030-01-01T00:00:00Z",
      "downloads": [
        {
          "platform": "ebook",
          "downloadStruct": [
            {
              "id": "file-1",
              "name": "EPUB",
              "fileSize": 473309,
              "size": "462.2 KB",
              "md5": "0123456789ABCDEF0123456789ABCDEF",
              "sha1": null,
              "url": { "web": "https://cdn.humble.com/example/book.epub?t=1&h=x", "bittorrent": "https://cdn.humble.com/example/book.torrent" }
            },
            {
              "id": "file-2",
              "name": "PDF",
              "fileSize": 1200000,
              "size": "1.2 MB",
              "md5": null,
              "sha1": null,
              "url": { "web": "https://cdn.humble.com/example/book.pdf?t=2", "bittorrent": null }
            }
          ]
        }
      ]
    },
    {
      "id": "ent-2",
      "title": "Example Comic",
      "downloads": [
        {
          "platform": "comic",
          "downloadStruct": [
            {
              "id": "file-3",
              "name": "CBZ",
              "fileSize": 5000000,
              "size": "4.8 MB",
              "url": { "web": "https://cdn.humble.com/example/comic.cbz?t=3" }
            }
          ]
        }
      ]
    }
  ]
}
"""

@Test func parsesHappyPathIntoInventory() throws {
    let inventory = try parse(happyPath)
    #expect(inventory.id == "bundle-test")
    #expect(inventory.title == "Example Bundle")
    #expect(inventory.sourceFilename == "Live Humble Library")
    #expect(inventory.importedAt == fetchedAt)
    #expect(inventory.products.map(\.id) == ["ent-1", "ent-2"])
    #expect(inventory.products.map(\.title) == ["Example Book", "Example Comic"])

    let book = inventory.products[0]
    #expect(book.contentType == .book)
    #expect(book.variants.map(\.id) == ["file-1", "file-2"])
    #expect(book.variants.map(\.format) == [.epub, .pdf])
    #expect(book.variants.map(\.fileSize) == [473309, 1_200_000])
    #expect(book.variants.map(\.sizeLabel) == ["462.2 KB", "1.2 MB"])
    #expect(book.variants[0].md5 == "0123456789abcdef0123456789abcdef")
    #expect(book.variants[0].sha1 == nil)
    #expect(book.variants[0].platform == "ebook")
    #expect(book.variants[0].fetchedAt == fetchedAt)
    #expect(book.variants[0].downloadURL == URL(string: "https://cdn.humble.com/example/book.epub?t=1&h=x"))
    #expect(book.variants[1].md5 == nil)

    let comic = inventory.products[1]
    #expect(comic.contentType == .comic)
    #expect(comic.variants.map(\.format) == [.cbz])
    #expect(comic.variants[0].fileSize == 5_000_000)
    #expect(comic.variants[0].downloadURL == URL(string: "https://cdn.humble.com/example/comic.cbz?t=3"))
}

@Test func labelWithQualityKeepsFormatAndQualityLabel() throws {
    let json = """
    {"entitlements": [{"id": "ent-1", "title": "Guide", "downloads": [{"platform": "ebook", "downloadStruct": [
      {"id": "file-1", "name": "PDF (HQ)", "fileSize": 10, "size": "10 B", "url": {"web": "https://cdn.humble.com/example/guide.pdf"}}
    ]}]}]}
    """
    let variant = try parse(json).products[0].variants[0]
    #expect(variant.format == .pdf)
    #expect(variant.qualityLabel == "PDF (HQ)")
}

@Test func unknownLabelFallsBackToURLExtension() throws {
    let json = """
    {"entitlements": [{"id": "ent-1", "title": "Guide", "downloads": [{"downloadStruct": [
      {"id": "file-1", "name": "Download", "url": {"web": "https://cdn.humble.com/example/guide.MOBI?token=abc.pdf"}}
    ]}]}]}
    """
    let variant = try parse(json).products[0].variants[0]
    #expect(variant.format == .mobi)
    #expect(variant.qualityLabel == "Download")
}

@Test func unknownLabelAndNoKnownExtensionIsUnknown() throws {
    let json = """
    {"entitlements": [{"id": "ent-1", "title": "Mystery", "downloads": [{"downloadStruct": [
      {"id": "file-1", "name": "Thing", "url": {"web": "https://cdn.humble.com/example/file.xyz"}}
    ]}]}]}
    """
    let product = try parse(json).products[0]
    #expect(product.variants[0].format == .unknown)
    #expect(product.contentType == .unknown)
}

@Test func nonHTTPSURLIsDroppedButFormatIsKept() throws {
    let json = """
    {"entitlements": [{"id": "ent-1", "title": "Guide", "downloads": [{"downloadStruct": [
      {"id": "file-1", "name": "EPUB", "url": {"web": "http://cdn.humble.com/example/book.epub"}}
    ]}]}]}
    """
    let variant = try parse(json).products[0].variants[0]
    #expect(variant.downloadURL == nil)
    #expect(variant.format == .epub)
}

@Test func missingOptionalFieldsDoNotThrow() throws {
    let json = """
    {"entitlements": [
      {"id": "ent-empty", "title": "No Downloads"},
      {"id": "ent-null", "title": "Null Pieces", "downloads": null, "expired": null, "type": null},
      {"id": "ent-bare", "title": "Bare File", "downloads": [{"downloadStruct": [
        {"name": null, "url": null}
      ]}]}
    ]}
    """
    let inventory = try parse(json)
    #expect(inventory.title == "Humble Bundle")
    #expect(inventory.products.count == 3)
    #expect(inventory.products[0].variants.isEmpty)
    #expect(inventory.products[0].contentType == .unknown)
    #expect(inventory.products[1].variants.isEmpty)

    let bare = inventory.products[2].variants
    #expect(bare.count == 1)
    #expect(bare[0].format == .unknown)
    #expect(bare[0].qualityLabel == nil)
    #expect(bare[0].downloadURL == nil)
    #expect(bare[0].fileSize == nil)
    #expect(bare[0].sizeLabel == nil)
    #expect(bare[0].md5 == nil)
}

@Test func blankBundleTitleFallsBackToDefault() throws {
    let json = #"{"bundleTitle": "   ", "entitlements": [{"id": "ent-1", "title": "A"}]}"#
    #expect(try parse(json).title == "Humble Bundle")
}

@Test func duplicateEntitlementIDKeepsFirstOnly() throws {
    let json = """
    {"entitlements": [
      {"id": "ent-dup", "title": "First"},
      {"id": "ent-other", "title": "Other"},
      {"id": "ent-dup", "title": "Second"}
    ]}
    """
    let products = try parse(json).products
    #expect(products.map(\.id) == ["ent-dup", "ent-other"])
    #expect(products[0].title == "First")
}

@Test func repeatedFileIDKeepsDifferentFilesAndDropsExactRepeats() throws {
    let json = """
    {"entitlements": [{"id": "ent-1", "title": "Book", "downloads": [
      {"platform": "ebook", "downloadStruct": [
        {"id": "file-x", "name": "EPUB", "fileSize": 1},
        {"id": "file-x", "name": "EPUB", "fileSize": 1}
      ]},
      {"platform": "ebook", "downloadStruct": [
        {"id": "file-x", "name": "PDF", "fileSize": 2}
      ]}
    ]}]}
    """
    let variants = try parse(json).products[0].variants
    #expect(variants.map(\.id) == ["file-x", "ent-1|ebook|PDF|2"])
    #expect(variants.map(\.format) == [.epub, .pdf])
}

@Test func missingFileIDUsesCompositeID() throws {
    let json = """
    {"entitlements": [{"id": "ent-1", "title": "Book", "downloads": [
      {"platform": "ebook", "downloadStruct": [
        {"name": "EPUB", "fileSize": 473309, "size": "462.2 KB"},
        {"id": "", "name": "PDF", "fileSize": 99}
      ]}
    ]}]}
    """
    let variants = try parse(json).products[0].variants
    #expect(variants.map(\.id) == ["ent-1|ebook|EPUB|473309", "ent-1|ebook|PDF|99"])
}

@Test func emptyEntitlementsThrowNoProducts() {
    expectImportError(.noProducts, #"{"bundleTitle": "X", "entitlements": []}"#)
}

@Test func garbageDataThrowsUnreadable() {
    do {
        _ = try EntitlementParser().parse(data: Data("this is not json".utf8), bundleID: "b", fetchedAt: fetchedAt)
        Issue.record("Expected unreadable")
    } catch let error as ImportError {
        #expect(error == .unreadable)
    } catch {
        Issue.record("Expected ImportError, got \(error)")
    }
}

@Test func encodingVariantNeverIncludesSignedLink() throws {
    let variant = DownloadVariant(
        id: "file-1",
        format: .epub,
        fileSize: 10,
        sizeLabel: "10 B",
        downloadURL: URL(string: "https://cdn.humble.com/example/secret.epub?token=signed"),
        md5: "abc",
        platform: "ebook",
        fetchedAt: fetchedAt
    )
    let data = try JSONEncoder().encode(variant)
    let json = try #require(String(data: data, encoding: .utf8))
    #expect(!json.contains("downloadURL"))
    #expect(!json.contains("fetchedAt"))
    #expect(!json.contains("secret.epub"))
    #expect(!json.contains("token=signed"))
    #expect(json.contains("\"md5\""))
    #expect(json.contains("\"platform\""))
}

@Test func decodingVariantLeavesSignedLinkNil() throws {
    let json = #"{"id":"file-1","format":"epub","downloadURL":"https://cdn.humble.com/example/x.epub","fetchedAt":0,"md5":"abc"}"#
    let variant = try JSONDecoder().decode(DownloadVariant.self, from: Data(json.utf8))
    #expect(variant.downloadURL == nil)
    #expect(variant.fetchedAt == nil)
    #expect(variant.md5 == "abc")
}

@Test func classifyMatchesContentRules() {
    #expect(ContentType.classify([.epub, .pdf]) == .book)
    #expect(ContentType.classify([.cbr]) == .comic)
    #expect(ContentType.classify([.mp3, .pdf]) == .audio)
    #expect(ContentType.classify([.mp4]) == .video)
    #expect(ContentType.classify([.pkg]) == .software)
    #expect(ContentType.classify([.zip]) == .asset)
    #expect(ContentType.classify([]) == .unknown)
}

@Test func archivalSelectionOnParsedInventory() throws {
    let inventory = try parse(happyPath)
    let choices = SelectionEngine().select(products: inventory.products, profile: .archival)
    #expect(choices[0].selectedVariants.map(\.format) == [.epub, .pdf])
    #expect(choices[1].selectedVariants.map(\.format) == [.cbz])
}

@Test func bareFileNameInWebFieldIsKeptAsFileName() throws {
    let json = """
    {"entitlements": [{"id": "ent-1", "title": "Book", "downloads": [
      {"platform": "ebook", "downloadStruct": [
        {"id": "f1", "name": "EPUB", "fileSize": 10, "url": {"web": "examplebook.epub", "bittorrent": "examplebook.epub.torrent"}},
        {"id": "f2", "name": "PDF", "fileSize": 20, "url": {"web": "https://cdn.humble.com/example/path/example%20book.pdf?t=1"}},
        {"id": "f3", "name": "CBZ", "fileSize": 30}
      ]}
    ]}]}
    """
    let variants = try parse(json).products[0].variants
    #expect(variants.map(\.fileName) == ["examplebook.epub", "example book.pdf", nil])
    #expect(variants[0].downloadURL == nil)
    let encoded = String(decoding: try JSONEncoder().encode(variants[0]), as: UTF8.self)
    #expect(encoded.contains("examplebook.epub"))
}

@Test func keyOnlyEntitlementIsKeptWithNoVariants() throws {
    let json = """
    {"entitlements": [
      {"id": "ent-key", "title": "Key Game", "type": "game", "redeemable": true},
      {"id": "ent-key-empty", "title": "Key Game Empty", "redeemable": true, "downloads": []}
    ]}
    """
    let products = try parse(json).products
    #expect(products.map(\.id) == ["ent-key", "ent-key-empty"])
    for product in products {
        #expect(product.variants.isEmpty)
        #expect(product.isRedeemable)
        #expect(product.isKeyOnly)
    }
}

@Test func entitlementWithDownloadsAndKeyIsNotKeyOnly() throws {
    let json = """
    {"entitlements": [{"id": "ent-1", "title": "Book", "redeemable": true, "downloads": [{"platform": "ebook", "downloadStruct": [
      {"id": "file-1", "name": "EPUB", "url": {"web": "https://cdn.humble.com/example/book.epub"}}
    ]}]}]}
    """
    let product = try parse(json).products[0]
    #expect(product.variants.count == 1)
    #expect(product.isRedeemable)
    #expect(!product.isKeyOnly)
}

@Test func entitlementTypeIsPassedThroughAndBlankBecomesNil() throws {
    let json = """
    {"entitlements": [
      {"id": "ent-1", "title": "Game", "type": "game"},
      {"id": "ent-2", "title": "Blank", "type": "   \\t "},
      {"id": "ent-3", "title": "Missing"}
    ]}
    """
    let products = try parse(json).products
    #expect(products.map(\.entitlementType) == ["game", nil, nil])
}

@Test func expiredFlagIsMapped() throws {
    let json = #"{"entitlements": [{"id": "ent-1", "title": "Old", "expired": true}]}"#
    #expect(try parse(json).products[0].isExpired)
}

@Test func missingEntitlementFieldsDefaultToFalseAndNil() throws {
    let json = #"{"entitlements": [{"id": "ent-1", "title": "Plain"}]}"#
    let product = try parse(json).products[0]
    #expect(!product.isRedeemable)
    #expect(product.entitlementType == nil)
    #expect(!product.isExpired)
    #expect(!product.isKeyOnly)
}

@Test func productDecodesOldJSONShapeWithDefaults() throws {
    let json = #"{"id":"p-1","title":"Old Book","contentType":"book","variants":[]}"#
    let product = try JSONDecoder().decode(Product.self, from: Data(json.utf8))
    #expect(product.id == "p-1")
    #expect(product.title == "Old Book")
    #expect(product.contentType == .book)
    #expect(product.variants.isEmpty)
    #expect(!product.isRedeemable)
    #expect(product.entitlementType == nil)
    #expect(!product.isExpired)
}

@Test func keyOnlyProductSelectsNothingWithReason() {
    let product = Product(id: "p-key", title: "Key Only", contentType: .unknown, variants: [], isRedeemable: true)
    #expect(product.isKeyOnly)
    let selection = SelectionEngine().select(products: [product], profile: .best)
    #expect(selection.count == 1)
    #expect(selection[0].selectedVariantIDs.isEmpty)
    #expect(selection[0].selectedVariants.isEmpty)
    #expect(selection[0].reason == "No downloadable files.")
}
