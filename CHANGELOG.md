# Changelog

All notable changes to HumbleDown are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and HumbleDown uses [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

Nothing has been published yet. The first public version will be 0.1.0 (build 1).

### Added

- Sign in to Humble Bundle in a built-in browser. The login is kept between launches.
- Load This Bundle reads the open bundle page and lists its products and formats.
- Selection profiles (Archival, Balanced, Compact, Everything) choose formats for each product, and you can change any choice.
- Test Small EPUB downloads the smallest EPUB on the page to a folder you choose, and checks its size.
- `humble-inventory`, a command-line tool that turns a saved bundle page into JSON.

### Known issues

- Download Selected downloads one file: the first format of the first selected product. Everything else you selected is skipped.
- If the requested format is not found, the download can fall back to a different format.
- Reading download links depends on how Humble's web page is built inside, and will break when Humble changes it.
- The Queued, Completed and Failed lists are always empty, and the Concurrent downloads setting does nothing.
- The download folder is not remembered between launches.
