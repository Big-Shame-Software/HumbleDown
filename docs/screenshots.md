---
title: Screenshots manifest
verified_version: 0.1.0
verified_commit: v0.1.0
macos: "27"
status: draft
---

# Screenshots manifest (not published)

Captured 2026-12-02 by Claude, after warning the owner and with their go-ahead (bss-docs, Warning and control). App version 0.1.0 (build 1), Debug build of the working tree after commit `168621c` (screenshot mode added in the same change), macOS 27, Apple silicon.

How: `Scripts/screenshots/take-screenshots.sh`. It runs a separate copy of the Debug build with its own bundle ID and a private web store (signed out, nothing saved), puts it into each state with launch arguments (`-ScreenshotState`, `-ScreenshotAppearance`; `Sources/HumbleApp/ScreenshotMode.swift`), so nothing is clicked, and captures only that copy's window. The step 2 shot is cropped to the top 175 pixels. Re-shoot after any change to these screens: warn the owner first, build the Debug scheme, then run the script (`ONLY="name …"` re-shoots some).

If `bss-check.sh` flags a PNG under "binary strings", the compressed bytes happened to match an identity pattern by chance: re-encode that file with `pngquant --quality 90-100 --speed 1 --force --ext .png <file>` and run the check again.

Still to shoot: none. All seven shots exist in light and dark in `docs/images/`.

Method: window only, `screencapture -o -l <windowID>`, Retina PNG, light and dark for every shot (`name-light.png`, `name-dark.png`). No shadow, desktop, menu bar or Dock. No file pickers or Finder windows.

Window sizes (from the code):

- Main window: default 1200 by 780 points, minimum 960 by 600. Set the size explicitly before each shot.
- Settings: 500 points wide. Height follows the tab (the **Formats** tab asks for about 560).
- About window: 360 points wide, sized to its content, no title bar.

Samples: the screenshots use the **simulated sample bundle** built into Debug builds: **Debug ▸ Load Sample Bundle (Simulated)**. Its titles, sizes and files are made up, and its downloads are simulated: progress runs without any network use, and no files are written. One product ends with a note and one with a failure, so every state can be shown. The window shows a "Simulated Sample" tag (its tooltip and VoiceOver label say "made-up titles, nothing is downloaded"), and the bundle is called "Sample Bundle (Simulated)", so the shots say themselves that they are simulated. Each caption that uses it should say so too, for example "(simulated sample bundle)".

## What the shots show

Steps 3 and later use the simulated sample bundle (above), never a real library. Humble's own pages may appear only where they are general and the same for everyone: the signed-out sign-in page is fine (owner decision, 2026-12-02). Your library page and any bundle's page are specific to an account, so they are never shown: the step 2 shot is cropped to HumbleDown's step bar and its buttons, with none of the web page below.

## Shot list

| File (add `-light` or `-dark`) | Window | What it shows | Alt text | Used on |
|---|---|---|---|---|
| `quick-start-1-sign-in` | Main, step 1 | The step bar with **Sign In** highlighted, the line "Sign in to Humble Bundle" and Humble's sign-in page, signed out | The HumbleDown window at step 1: a step bar with Sign In highlighted, then Humble's sign-in page | Quick Start step 1 |
| `quick-start-2-bundle-page` | Main, step 2, cropped to the top strip | Only HumbleDown's step bar, the line "Load this bundle" and the **Load This Bundle** button, cropped above the web page so no library or bundle content shows | The top of the HumbleDown window at step 2: the step bar with Open a Bundle highlighted and the Load This Bundle button at right | Quick Start step 3 |
| `quick-start-3-product-list` | Main, step 3 | The product list with the **Format**, **Size** and **Status** columns, the inspector open on one product, the bottom bar with **Download N Files** | The Download step: a product list with ticked boxes and formats, an inspector on the right and a Download button at the bottom | Quick Start step 4 |
| `quick-start-4-downloading` | Main, step 3 | Queue running: progress bar and progress line, mixed **Status** values (**Downloading**, **Queued**, **Downloaded**), **Stop All** | The product list during a download, with an overall progress bar, files in different states and a Stop All button | Quick Start step 7 |
| `download-queue-1-downloads-list` | Main, **Downloads** chosen | The Downloads list with the sample bundle's files, some downloading, one with a note and one failed, each with its progress or result | The Downloads list: files grouped under two bundle names, with progress bars and a Clear Finished button | Download queue guide step 4 |
| `choose-formats-1-settings-formats` | Settings, **Formats** tab | The explanatory text, the **Comics**, **Books**, **Audio** and **Video** lists with arrows and **Restore Default Order** | The Formats tab of Settings: four numbered format lists, each row with up and down arrows | Choose formats guide step 6 |
| `about-1-window` | About window | The icon with the starburst, "HumbleDown", the version, the description, the shelf line, the publisher mark and the N©! line | The About window: the HumbleDown icon, version 0.1.0 (1), the Big Shame Software mark and the N©! line | Reference (About window); optional |

Callouts, if any are drawn, use a high-contrast colour plus a number, never colour alone.

## Placeholders in pages

Pages carry `[SHOT: name, what it shows]` until the files exist:

- `docs/quick-start.md`: `quick-start-1-sign-in`, `quick-start-2-bundle-page`, `quick-start-3-product-list`, `quick-start-4-downloading`
- `docs/guide/download-queue.md`: `download-queue-1-downloads-list`
- `docs/guide/choose-formats.md`: `choose-formats-1-settings-formats`
- `docs/reference.md`: `about-1-window`

The finalize check fails a release if a placeholder remains in a bundled page.

## Still to shoot

Everything above.

## Never shoot

- The full screen, the desktop, the menu bar or the Dock.
- File pickers and Finder windows (their sidebars show personal folders and paths).
- Anything showing a real Humble purchase title, account name, email, order key, download link or key.
- A key that has been revealed. HumbleDown never reveals keys, and neither should a capture.
- Humble's account pages.
