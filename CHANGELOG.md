# Changelog

All notable changes to HumbleDown are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and HumbleDown uses [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2026-12-02

The first public version, build 1. Source only: no prebuilt download.

### Added

- Sign in to Humble Bundle in a built-in browser. The login is kept between launches.
- Load This Bundle reads each product's formats, exact sizes and MD5 checksums from the open bundle page.
- Best Quality, the default profile, downloads one file per product: the first format on that kind of item's preference list (comics CBZ › CBR › PDF › EPUB, books EPUB › PDF › MOBI, audio FLAC › ALAC › WAV › M4B › MP3), then a file labelled HQ, then the larger file. Settings ▸ Formats reorders the lists. Archival, Balanced, Compact and Everything are still available. Each product has a checkbox, with Select All and Select None.
- Download N Files downloads every ticked file by using Humble's own download buttons, up to 3 at once (Settings ▸ General, 1 to 8). A file whose link expired or whose download stopped partway gets up to two fresh links before it fails. Each file is checked for an exact size and Humble's MD5. Stop cancels the run. The status line shows progress.
- When a complete download's size or MD5 differs from Humble's listing, the file itself is checked: EPUB, CBZ and ZIP files must pass a full archive test, and PDFs must start as a PDF. Files that pass are kept and reported. Humble's listing is out of date for some re-uploaded files (one CBZ was 460 MB against a listed 83 MB). A download that stops partway is retried with a fresh link.
- Files go into a folder named after the bundle. PDF Backup Copy also downloads each product's PDF when the chosen format is something else.
- Failures and warnings from a run are listed on the table screen.
- `humble-inventory`, a command-line tool that turns a saved bundle page into JSON.

- A guided window: Sign In › Open a Bundle › Download, with a step indicator and one line saying what to do next.
- A Status column shows each product's download state. The download folder is remembered, with Change… and Show in Finder.
- Menus: File (Choose Bundle, Load This Bundle, Download Ticked Files, Stop All Downloads, Retry Failed and Stopped Downloads, Clear Finished Downloads, Change Download Folder…, Show Downloads in Finder, Sign Out of Humble), Bundle (Choose Formats By, Add PDF Backup Copy, Select All for Download, Select None for Download), View (filters, ⌘1 to ⌘7).
- Formats you change by hand are kept when you switch profile or reorder formats.

- A download queue: add bundles while others download. Each file has a progress bar; the queue shows total progress, speed and time left, with Stop All, Retry Failed and Clear Finished, and a Downloads list in the sidebar.

- Right-click menus on products (Download Now, Select for Download, Don't Download, Stop, Retry, Show in Finder, Copy Title) and on files in the Downloads list (Stop, Retry, Show in Finder, Copy File Name, Remove from List). Several rows can be selected at once.
- Select All and Select None above the product list.
- Items that give a key instead of files are listed under Keys and No Files. HumbleDown never reveals or redeems a key; Open on Humble to Redeem shows the bundle's page.

- An app icon, an About window and empty-state art (Big Shame Software, Library and Utilities).

- Help ▸ Report an Issue… opens a new GitHub issue with HumbleDown's and macOS's versions filled in. Nothing is sent until you submit it.

### Known issues

- The queue is not saved when you quit.
- Products are sorted into comics, books and so on by the formats they offer, so a comic offered only as PDF and EPUB counts as a book.
- Getting links depends on Humble's button labels and page internals, and will break when Humble changes its site.
