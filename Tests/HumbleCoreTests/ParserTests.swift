import Testing
@testable import HumbleCore

@Test func parsesRenderedCardsAndSelectsArchivalFormats() throws {
    let html = """
    <title>Example Bundle</title><style>PDF (999 GB)</style><script>EPUB (999 GB)</script>
    <main><div>Guide</div><div>EPUB</div><div>(2.5 MB)</div><div>PDF</div><div>(20 MB)</div>
    <div>Comic</div><div>CBZ</div><div>(100 MB)</div><div>PDF</div><div>(80 MB)</div></main>
    """
    let inventory = try HumbleHTMLParser().parse(html: html)
    #expect(inventory.products.count == 2)
    #expect(inventory.products[0].variants.count == 2)
    let choices = SelectionEngine().select(products: inventory.products, profile: .archival)
    #expect(choices[0].selectedVariants.map(\.format) == [.epub, .pdf])
    #expect(choices[1].selectedVariants.map(\.format) == [.cbz])
}
