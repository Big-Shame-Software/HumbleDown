# HumbleDown privacy

HumbleDown has no analytics, no accounts of its own and no Big Shame Software servers. It sends nothing to Big Shame Software. It talks only to Humble Bundle, to download the files you choose, and to GitHub when you choose **Help ▸ Report an Issue…**.

HumbleDown is not made by, endorsed by or affiliated with Humble Bundle.

## What it connects to

- **Humble Bundle's website** (`www.humblebundle.com` and `auth.humblebundle.com`), shown inside the app. You sign in on Humble's own page; HumbleDown never sees or stores your password. Humble's pages run Humble's own scripts and set Humble's own cookies, as they would in a browser, and Humble's privacy policy covers what Humble collects.
- **Humble's download servers** (`cdn.humble.com`), for the files you download. The signed download links stay in memory only. They are never written to disk, to logs or to the system's web cache.
- **GitHub**, only when you choose **Help ▸ Report an Issue…**. Your browser opens a new issue with HumbleDown's version and build and your macOS version filled in. Nothing is sent until you submit the issue on GitHub yourself.

## What it reads

- The bundle page you open, to list its products, formats, sizes and checksums. It reads the page's own data in the app's browser; it doesn't read anything else from your Humble account.
- The files it has just downloaded, to check their size and checksum, and, when Humble's listing disagrees, to test them with the system's `unzip` tool or check that a PDF is a PDF.

## What it writes

- The files you download, into the folder you choose, inside a folder named after the bundle. Existing files are never overwritten or deleted; a new file gets a number added to its name if the name is taken.
- Temporary download files in the app's own temporary folder. Each is moved into place or deleted when its download finishes, fails or is stopped.

## What it remembers

Stored on your Mac, in the app's own sandbox:

- Your Humble login, in the app's own website data (cookies and site storage), until you choose **File ▸ Sign Out of Humble**.
- Your settings: the profile in **Choose Formats By**, the format order in Settings ▸ Formats, **Downloads at once**, and **PDF Backup Copy**.
- Your download folder, as a security-scoped bookmark, so macOS lets HumbleDown save there again after a restart.

The download queue and its event log are kept in memory only and are gone when you quit.

## Keys

HumbleDown never reveals, copies or redeems keys. It lists items that come as a key and offers **Open on Humble to Redeem**, which shows the bundle's page.

## Changes

This page describes HumbleDown 0.1.0. If a later version changes what HumbleDown connects to, reads, writes or remembers, this page changes with it, and the changelog says so.

N©! Big Shame Software 2026. Public domain, via [the Unlicense](LICENSE).
