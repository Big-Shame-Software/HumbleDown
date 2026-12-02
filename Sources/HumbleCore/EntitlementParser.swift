import Foundation

/// Turns harvested Humble Bundle entitlement JSON into a `BundleInventory`.
public struct EntitlementParser: Sendable {
    public init() {}

    public func parse(data: Data, bundleID: String, fetchedAt: Date = .now) throws -> BundleInventory {
        let payload: Payload
        do {
            payload = try JSONDecoder().decode(Payload.self, from: data)
        } catch {
            throw ImportError.unreadable
        }
        guard !payload.entitlements.isEmpty else { throw ImportError.noProducts }

        let trimmedTitle = payload.bundleTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let title = trimmedTitle.isEmpty ? "Humble Bundle" : trimmedTitle

        var seenProductIDs = Set<String>()
        var products: [Product] = []
        for entitlement in payload.entitlements {
            guard seenProductIDs.insert(entitlement.id).inserted else { continue }
            let variants = makeVariants(for: entitlement, fetchedAt: fetchedAt)
            products.append(Product(
                id: entitlement.id,
                title: entitlement.title.trimmingCharacters(in: .whitespacesAndNewlines),
                contentType: ContentType.classify(variants.map(\.format)),
                variants: variants,
                isRedeemable: entitlement.redeemable ?? false,
                entitlementType: entitlementType(entitlement.type),
                isExpired: entitlement.expired ?? false
            ))
        }

        return BundleInventory(
            id: bundleID,
            title: title,
            sourceFilename: "Live Humble Library",
            importedAt: fetchedAt,
            products: products
        )
    }

    /// Humble's raw entitlement type, trimmed; blank becomes nil.
    private func entitlementType(_ raw: String?) -> String? {
        let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? nil : trimmed
    }

    private func makeVariants(for entitlement: Entitlement, fetchedAt: Date) -> [DownloadVariant] {
        var seenVariantIDs = Set<String>()
        var variants: [DownloadVariant] = []
        for download in entitlement.downloads ?? [] {
            for file in download.downloadStruct ?? [] {
                var variant = makeVariant(file: file, platform: download.platform, productID: entitlement.id, fetchedAt: fetchedAt)
                let composite = compositeID(productID: entitlement.id, platform: download.platform, file: file)
                // An exact repeat (same platform, name and size) is dropped.
                guard !seenVariantIDs.contains(composite) else { continue }
                // A repeated file id must not hide a different file: fall back to the composite id.
                if seenVariantIDs.contains(variant.id) { variant.id = composite }
                seenVariantIDs.insert(variant.id)
                seenVariantIDs.insert(composite)
                variants.append(variant)
            }
        }
        return variants
    }

    private func makeVariant(file: FileEntry, platform: String?, productID: String, fetchedAt: Date) -> DownloadVariant {
        let name = file.name
        let webURLString = file.url?.web
        let parsedWebURL = webURLString.flatMap { URL(string: $0) }

        let format = format(name: name, webURL: parsedWebURL)

        let trimmedName = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let qualityLabel: String? = (trimmedName.isEmpty || trimmedName.caseInsensitiveCompare(format.label) == .orderedSame)
            ? nil
            : trimmedName

        let downloadURL: URL? = {
            guard let url = parsedWebURL, url.scheme?.lowercased() == "https" else { return nil }
            return url
        }()

        let id: String = {
            if let fileID = file.id, !fileID.isEmpty { return fileID }
            return compositeID(productID: productID, platform: platform, file: file)
        }()

        return DownloadVariant(
            id: id,
            format: format,
            fileSize: file.fileSize,
            sizeLabel: file.size,
            qualityLabel: qualityLabel,
            downloadURL: downloadURL,
            md5: normalizedHash(file.md5),
            sha1: normalizedHash(file.sha1),
            platform: platform,
            fetchedAt: fetchedAt,
            fileName: fileName(from: webURLString)
        )
    }

    /// Humble's `url.web` holds a bare file name (or, in tests, a full link): keep its last path component.
    private func fileName(from web: String?) -> String? {
        guard let web = web?.trimmingCharacters(in: .whitespacesAndNewlines), !web.isEmpty else { return nil }
        let path = web.split(separator: "?", maxSplits: 1).first.map(String.init) ?? web
        let name = path.split(separator: "/").last.map(String.init) ?? path
        return name.isEmpty ? nil : (name.removingPercentEncoding ?? name)
    }

    private func compositeID(productID: String, platform: String?, file: FileEntry) -> String {
        "\(productID)|\(platform ?? "")|\(file.name ?? "")|\(file.fileSize.map(String.init) ?? "")"
    }

    /// Format from the first word of the label, falling back to the URL path extension.
    private func format(name: String?, webURL: URL?) -> FileFormat {
        let firstWord = name?
            .split(whereSeparator: \.isWhitespace)
            .first
            .map(String.init) ?? ""
        let fromLabel = FileFormat(label: firstWord)
        if fromLabel != .unknown { return fromLabel }
        if let webURL, let fromExtension = FileFormat(rawValue: webURL.pathExtension.lowercased()) {
            return fromExtension
        }
        return .unknown
    }

    private func normalizedHash(_ value: String?) -> String? {
        let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
        return trimmed.isEmpty ? nil : trimmed
    }
}

// MARK: - Wire format (private DTOs mirroring the harvested JSON)

private struct Payload: Decodable {
    let bundleTitle: String?
    let entitlements: [Entitlement]
}

private struct Entitlement: Decodable {
    let id: String
    let title: String
    let type: String?
    let expired: Bool?
    let redeemable: Bool?
    let unavailableAfter: String?
    let downloads: [Download]?
}

private struct Download: Decodable {
    let platform: String?
    let downloadStruct: [FileEntry]?
}

private struct FileEntry: Decodable {
    let id: String?
    let name: String?
    let fileSize: Int64?
    let size: String?
    let md5: String?
    let sha1: String?
    let url: Link?
}

private struct Link: Decodable {
    let web: String?
    let bittorrent: String?
}
