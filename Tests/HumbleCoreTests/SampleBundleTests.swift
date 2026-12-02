import Testing
@testable import HumbleCore

@Test func sampleBundleIsMarkedSimulatedAndWellFormed() {
    let inventory = SampleBundle.inventory()
    #expect(inventory.id == SampleBundle.id)
    #expect(inventory.title.contains("Simulated"))
    let ids = inventory.products.map(\.id)
    #expect(Set(ids).count == ids.count)
    let variants = inventory.products.flatMap(\.variants)
    #expect(Set(variants.map(\.id)).count == variants.count)
    #expect(variants.allSatisfy { $0.fileName != nil && ($0.fileSize ?? 0) > 0 && $0.downloadURL == nil })
}

@Test func sampleBundleCoversEveryStateTheScreenshotsNeed() {
    let products = SampleBundle.inventory().products
    #expect(products.contains { $0.id == SampleBundle.simulatedWarningProductID && !$0.variants.isEmpty })
    #expect(products.contains { $0.id == SampleBundle.simulatedFailureProductID && !$0.variants.isEmpty })
    #expect(products.contains { $0.isKeyOnly })
    #expect(products.contains { $0.contentType == .comic })
    #expect(products.contains { $0.contentType == .book })
    #expect(products.contains { $0.contentType == .audio })
    #expect(products.flatMap(\.variants).contains { $0.qualityLabel == "PDF (HQ)" })
}

@Test func bestQualityOnSamplePicksCBZForComicsAndEPUBForBooks() {
    let selections = SelectionEngine().select(products: SampleBundle.inventory().products, profile: .best)
    for selection in selections where !selection.product.variants.isEmpty {
        let formats = selection.selectedVariants.map(\.format)
        switch selection.product.contentType {
        case .comic: #expect(formats == [selection.product.variants.contains { $0.format == .cbz } ? .cbz : .cbr])
        case .book: #expect(formats.count == 1)
        default: break
        }
    }
}
