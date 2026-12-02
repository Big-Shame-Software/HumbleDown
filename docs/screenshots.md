---
title: Screenshots manifest
verified_version: 0.1.0
verified_commit: 1ceff83
macos: "27"
status: draft
---

# Screenshots manifest (not published)

Capture date: not yet captured. App version 0.1.0 (build 1), commit `1ceff83`, macOS 27. The owner captures; nobody else drives the screen.

Method: window only, `screencapture -o -l <windowID>`, Retina PNG, light and dark for every shot (`name-light.png`, `name-dark.png`). No shadow, desktop, menu bar or Dock. No file pickers or Finder windows.

Window sizes (from the code):

- Main window: default 1200 by 780 points, minimum 960 by 600. Set the size explicitly before each shot.
- Settings: 500 points wide. Height follows the tab (the **Formats** tab asks for about 560).
- About window: 360 points wide, sized to its content, no title bar.

Samples: none are stored in the repository.

## Decision for the owner: what the shots show

The shots must not show the owner's real purchases. Real bundle titles and product titles appear in the window title, the product list, the inspector and the Downloads list. Options, to be chosen by the owner:

1. Use a bundle whose titles are fine to show (for example one made up of public-domain or free items).
2. Capture, then cover every title in the image before saving.

Also hide: the Humble account name or email in Humble's own page, the download folder's name in the bottom bar if it reveals a name, and any real file names. The step 1 and 2 shots show Humble's own page: capture them signed out or with the page's personal details cropped or covered. Shots of Humble's pages are shown for orientation only. [TODO: confirm: that showing Humble's page in a screenshot is acceptable to the owner.]

## Shot list

| File (add `-light` or `-dark`) | Window | What it shows | Alt text | Used on |
|---|---|---|---|---|
| `quick-start-1-sign-in` | Main, step 1 | The step bar with **Sign In** highlighted, the line "Sign in to Humble Bundle" and Humble's sign-in page, signed out | The HumbleDown window at step 1: a step bar with Sign In highlighted, then Humble's sign-in page | Quick Start step 1 |
| `quick-start-2-bundle-page` | Main, step 2 | A bundle's page open, the line "Load this bundle" and the **Load This Bundle** button available | The HumbleDown window at step 2 on a bundle's page, with the Load This Bundle button at top right | Quick Start step 3 |
| `quick-start-3-product-list` | Main, step 3 | The product list with the **Format**, **Size** and **Status** columns, the inspector open on one product, the bottom bar with **Download N Files** | The Download step: a product list with ticked boxes and formats, an inspector on the right and a Download button at the bottom | Quick Start step 4 |
| `quick-start-4-downloading` | Main, step 3 | Queue running: progress bar and progress line, mixed **Status** values (**Downloading**, **Queued**, **Downloaded**), **Stop All** | The product list during a download, with an overall progress bar, files in different states and a Stop All button | Quick Start step 7 |
| `download-queue-1-downloads-list` | Main, **Downloads** chosen | The Downloads list with two sample bundles' files grouped under their names, each with its progress or result | The Downloads list: files grouped under two bundle names, with progress bars and a Clear Finished button | Download queue guide step 4 |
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
