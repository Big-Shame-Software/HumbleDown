<p align="center"><img src=".github/big-shame-logo.png" alt="Big Shame Software" width="360"></p>

# HumbleDown: Download Whole Humble Bundles by Rule

<p><img src=".github/icon-512.png" alt="" width="96" align="right"></p>

*Filed under: Utilities, File Management*

HumbleDown is a native macOS app that signs in to your Humble Bundle library, lists a bundle you bought, picks one format per product by rules you can change, and downloads the files into a folder named after the bundle.

Humble's bundle page puts each file behind its own download button, and some bundles have a great many buttons. We wanted something else to do the clicking, and writing an app took much longer than the clicking would have. This is version 0.1.0, published as source only with no prebuilt download, so you'll need macOS 27 and Xcode 27 to build it.

HumbleDown is not made by, endorsed by or affiliated with Humble Bundle.

*Version 0.1.0.*

## What it does

- Signs in through Humble's own website, shown inside the app. HumbleDown never sees or stores your password, because you type it on Humble's page. The login is kept in the app's own website data between launches, and **Sign Out of Humble** in the File menu removes it. What HumbleDown connects to, reads, writes and remembers is listed in [PRIVACY.md](PRIVACY.md).
- Reads one open bundle with **Load This Bundle**: each product's formats, sizes and checksums.
- Chooses the files for you with a profile in **Choose Formats By**: **Best Quality** (the default), **Archival**, **Balanced**, **Compact** or **Everything**. **Best Quality** takes one file per product: the first format on a list for that kind of item (comics: CBZ, CBR, PDF, EPUB; books: EPUB, PDF, MOBI; audio: FLAC, ALAC, WAV, M4B, MP3). **Settings** has a **Formats** tab where you reorder the lists.
- Lets you change any choice by hand: tick or untick products, or tick single formats in the inspector. Choices you make by hand are kept when you change profile.
- Offers **PDF Backup Copy**, which also downloads each product's PDF when the chosen format is something else.
- Downloads through a queue. You can add another bundle while files are downloading. Up to three files download at once by default; **Downloads at once** in Settings sets 1 to 8.
- Gets each file by clicking Humble's own download button on the bundle page, then catching the link Humble opens. Those signed links stay in memory only and are never written to disk or to logs.
- Checks every file: complete, not a web page, the size and MD5 Humble lists. When Humble's listing is out of date for a file, HumbleDown tests the file itself (EPUB, CBZ and ZIP: a full archive test; PDF: a header check) and keeps it with a note.
- Saves into a folder you choose, in a subfolder named after the bundle. It never overwrites a file: a number is added to the new file's name if the name is taken.
- Lists items that give a key instead of files, and never reveals or redeems a key.
- Includes `humble-inventory`, a command-line tool that turns a saved bundle page into JSON. It is for developers and is not part of the app.

## What it doesn't do yet

- HumbleDown depends on how Humble's website is built inside. It clicks Humble's buttons and reads the page's own data. When Humble changes its site, HumbleDown can stop working until it is updated.
- It has been tested on one Humble library only, on Apple silicon, on macOS 27: a bundle of books and comics (34 products, 55 files, about 10 GB, downloaded as a whole bundle, three at a time, every file checked), single files, and a book bundle tier that gives a key instead of files. Audio, video and software bundles, very large libraries and other accounts have not been tested.
- Some files' size or MD5 in Humble's own listing is out of date. This was seen on several re-uploaded comics; one was about 460 MB against a listed 83 MB. HumbleDown downloads those files, tests them itself and keeps them with a note. A file that is not an EPUB, CBZ, ZIP or PDF can't be tested that way, and is kept with a note saying so.
- It never reveals or redeems keys, because revealing a key on Humble can't be undone. You redeem keys on Humble's page; **Open on Humble to Redeem** takes you there.
- The queue is not saved when you quit. Files that were not finished have to be added again.
- It sorts products into comics, books and so on by the formats they offer, so a comic offered only as PDF and EPUB counts as a book.
- **Balanced** picks the same file as **Best Quality** in this version.
- It writes only into the folder you choose. It doesn't delete or rename your existing files.
- We don't know how long Humble's signed download links stay valid; Humble doesn't say. HumbleDown fetches a new link before a download starts if its link is more than 30 minutes old, and fetches another when Humble rejects one.
- HumbleDown clicks download buttons on Humble's own page for you. That automation may not fit Humble's terms of service; we haven't checked, and we make no claim either way. You use it with your own account, at your own risk.

The full list is on the [Limitations page](docs/limitations.md).

## Use

There is no prebuilt download, so build the app first (see Build below).

1. Open **HumbleDown**. You should see: Humble's sign-in page, with **Sign In** highlighted in the step bar.
2. Sign in on Humble's page. You should see: the step bar moves to **Open a Bundle**, and your library appears.
3. Click a bundle in your library. You should see: **Load This Bundle** becomes available.
4. Click **Load This Bundle** once the bundle's formats have appeared on the page. You should see: the step bar moves to **Download**, and the bundle's products are listed with files already ticked.
5. Check the **Format** column, or click a product to see its formats in the inspector.
6. Click **Download N Files** (N is the number of ticked files). The first time, a folder dialog opens: choose a folder and click **Save Downloads Here**. You should see: a progress bar, and each product's **Status** change as its files download.
7. When the progress line ends with "all done", click **Show in Finder**. You should see: your chosen folder in Finder with the bundle's folder selected.

The [Quick Start](docs/quick-start.md) walks through the same steps with more detail.

## Documentation

- [Quick Start](docs/quick-start.md)
- [Choose which formats to download](docs/guide/choose-formats.md)
- [Download several bundles and manage the queue](docs/guide/download-queue.md)
- [Find keys and items without files](docs/guide/keys.md)
- [Reference: menus, buttons, settings and shortcuts](docs/reference.md)
- [Troubleshooting](docs/troubleshooting.md)
- [Limitations](docs/limitations.md)
- [Build](docs/build.md)

## Requirements

- macOS 27 or later
- Xcode 27 (built with Xcode 27.2)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen), which generates the Xcode project from `project.yml`
- A Humble Bundle account with a bundle you bought
- Built and tested on Apple silicon

## Build

```bash
xcodegen generate
```

```bash
open HumbleDown.xcodeproj
```

In Xcode, choose the **HumbleDown** scheme and press Run. The core library, the `humble-inventory` tool and the tests also build with SwiftPM:

```bash
swift build
```

```bash
swift test
```

The test target has 73 unit tests. The app is signed ad hoc, so no Apple developer account is needed. More detail is on the [Build page](docs/build.md). No prebuilt binaries are published.

## Versioning

HumbleDown uses [Semantic Versioning 2.0.0](https://semver.org/spec/v2.0.0.html). Changes are listed in [CHANGELOG.md](CHANGELOG.md).

## How to help

Please open an issue on this repository: **Help ▸ Report an Issue…** opens a new issue with HumbleDown's version and your macOS version filled in, and nothing is sent until you submit it on GitHub. The most useful report says what kind of bundle it was, and what the progress line under the progress bar and the issues list (the **Failed** or **Note** button beside it) said. Please leave out account details and download links. We don't take pull requests: the repository accepts commits only from its own bot, with UTC time stamps, and an outside commit would break that and would need a public-domain dedication. An issue is the way in.

Giving money is optional and unlocks nothing. If you'd like to anyway, the Bitcoin address is under **Support** on the [Big Shame Software profile](https://github.com/Big-Shame-Software).

## Credits and thanks

- No third-party code and no package dependencies. HumbleDown uses Apple's SwiftUI, AppKit and WebKit, and runs the system's `/usr/bin/unzip` to test archives.
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) generates the Xcode project. It is a build tool and is not part of the app.
- HumbleDown was written mostly with Claude (Anthropic). The first prototype was made with OpenAI's Codex. Grok was not used.

## Licence

N©! Big Shame Software 2026. Public domain, via [the Unlicense](LICENSE).

a Big Shame Software app
