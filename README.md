# HumbleDown

A native macOS 27 app that signs in to your Humble Bundle library, lists a bundle's products and formats, recommends which formats to keep, and downloads them.

This is an early prototype. It is source only, with no prebuilt download, and it needs macOS 27 and Xcode 27.

## What it does

- Signs in to Humble Bundle in a built-in browser. The login is kept between launches.
- **Load This Bundle** reads the open bundle page and lists its products and formats.
- Selection profiles (Archival, Balanced, Compact, Everything) choose formats for each product. You can change any choice.
- **Test Small EPUB** downloads the smallest EPUB on the page to a folder you choose and checks its size.
- `humble-inventory` turns a saved bundle page into JSON.

## What it doesn't do yet

- **Download Selected downloads one file**: the first format of the first selected product. Everything else you selected is skipped.
- If the format you chose is not found, the download can fall back to a different format.
- Download links are read from inside Humble's web page. That will break when Humble changes its site.
- The Queued, Completed and Failed lists are always empty, and the Concurrent downloads setting does nothing.
- The download folder is not remembered between launches.
- Downloads are written to the folder you choose. An existing file is never overwritten; a number is added to the new file's name.

## Use

1. Open the project in Xcode, choose the **HumbleDown** scheme, and press Run.
2. Click **Connect to Humble…** and sign in.
3. Open a bundle you bought, then click **Load This Bundle**.
4. Check the formats in the inspector.
5. Click **Download Selected** and choose a folder.

## Build

The Xcode project is generated from `project.yml` with [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```sh
xcodegen generate
open HumbleDown.xcodeproj
```

The core library, command-line tool and tests also build with SwiftPM:

```sh
swift build
swift test
swift run humble-inventory "saved-bundle-page.html" > bundle-inventory.json
```

No prebuilt binaries are published.

## Versioning

HumbleDown uses [Semantic Versioning](https://semver.org/spec/v2.0.0.html). Changes are listed in [CHANGELOG.md](CHANGELOG.md).

## Licence

N©! Big Shame Software 2026. Public domain, via [the Unlicense](LICENSE).

a Big Shame Software app
