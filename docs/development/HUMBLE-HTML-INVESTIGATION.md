# Humble HTML investigation

## Observed evidence

The sample was a SingleFile archive of a rendered Humble Library bundle page, saved in November 2026. It contains a visible bundle title plus repeated product title, format, and size labels. Duplicate title cards appear and must be merged before counting products. The page's format filter shows a per-format item count; this is a format availability count, not the total product count.

The visible inventory contains EPUB, PDF, and CBZ variants. It does not expose checksums, durable product identifiers, filenames, publisher metadata, or quality labels in the rendered product cards.

## Download mechanism

The download controls are rendered as buttons. The archive contains no direct file anchors for the visible variants. Only ordinary site-navigation URLs and the private library source URL are preserved. Therefore this archive supports offline cataloguing and selection, but it does not independently support downloading. No network probes were made and no archived scripts were executed.

## Parser architecture

`HumbleHTMLParser` removes script, style, SVG, and markup before examining visible text. A product is inferred from a title followed by a known format and a parenthesized size. Repeated titles are merged and identical variants deduplicated. Stable local identifiers are derived without retaining the private library URL.

This heuristic is intentionally isolated behind normalized `BundleInventory`, `Product`, and `DownloadVariant` models. A future structured JSON extractor can take precedence without changing the selection engine or UI.

## Limits and next step

The archive cannot establish whether live download endpoints are signed, expiring, or authenticated. Product grouping is reliable for repeated identical titles but may conflate different works sharing a title. Content type is inferred from formats: CBZ/CBR implies comic; EPUB/PDF/MOBI implies book.

This note predates the live sign-in flow. The app now reads the live, signed-in page instead of saved archives; see AUTHENTICATED-DOWNLOAD-INVESTIGATION.md for the download work.
