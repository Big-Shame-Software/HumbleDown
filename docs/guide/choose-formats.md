---
title: Choose which formats to download
verified_version: 0.1.0
verified_commit: v0.1.0
macos: "27"
status: final
---

# Choose which formats to download

By the end you will have the files you want ticked, by profile or by hand. It takes a minute once a bundle is loaded.

A bundle often offers one product in several formats. HumbleDown ticks files for you, and you can change any of them.

*Describes HumbleDown 0.1.0.*

## Before you start

Load a bundle first: see the [Quick Start](../quick-start.md). These steps are for the **Download** step, with the product list on screen.

## 1. Pick a profile

Open the **Choose Formats By** menu in the toolbar and pick a profile.

You should see: the **Format** column and the bottom bar update. The bottom bar shows how many files are selected, from how many products, and their total size.

The same choice is in the **Bundle** menu (**Choose Formats By**) and in Settings (**Choose formats by**). They are one setting.

## 2. Read why a product got its format

Click a product.

You should see: the inspector on the right, with a checkbox for each file Humble offers and, under **Why These Formats**, a sentence such as "EPUB is the preferred format for books (EPUB › PDF › MOBI)."

## 3. Change a choice by hand

In the inspector, tick or untick a format's checkbox.

You should see: the product's **Format** column and the bottom bar's totals change at once.

**Note.** A product you changed by hand keeps your choice when you switch profile or reorder formats. Loading a bundle again starts every product from the profile.

## 4. Tick or untick whole products

Click a product's checkbox in the list. You can also use **Select All** or **Select None** above the list, or double-click a row.

You should see: ticking a product gives it the current profile's formats. Unticking clears them, and the **Format** column reads **Not selected**.

**Note.** **Select All** and **Select None** apply to the products currently listed, so a filter such as **Comics** in the sidebar limits them. They skip items that have no files.

## 5. Add a PDF as a backup (optional)

Turn on **PDF Backup Copy** in the toolbar. The same switch is **Add PDF Backup Copy** in the **Bundle** menu.

You should see: products whose chosen format is not PDF gain their largest PDF, and the file count in the bottom bar goes up.

**Note.** The backup is added only when the product offers a PDF and has no PDF ticked yet. Products you changed by hand don't get one added. The setting is remembered and is off until you turn it on.

## 6. Reorder the lists that **Best Quality** uses (optional)

Open Settings (HumbleDown menu ▸ **Settings…**, or ⌘, Command-Comma) and click the **Formats** tab. Under **Comics**, **Books**, **Audio** or **Video**, click the up or down arrow beside a format.

You should see: the format moves one place in its numbered list, and **Restore Default Order** becomes available. Products you haven't changed by hand are re-chosen at once, if a bundle is loaded.

<picture>
  <source srcset="../images/choose-formats-1-settings-formats-dark.png" media="(prefers-color-scheme: dark)">
  <img src="../images/choose-formats-1-settings-formats-light.png" alt="The Formats tab of Settings: the explanation of Best Quality, then numbered lists for Comics and Books, each row with up and down arrows" width="500">
</picture>

## What each profile picks

A product's kind (comic, book, audio and so on) comes from the formats it offers. See [Limitations](../limitations.md).

| Profile | What it ticks for each product |
|---|---|
| **Best Quality** (default) | One file: the first format on the list for that kind of item that the product offers. |
| **Archival** | For books, the best file plus a second copy in the other of EPUB or PDF, when the product offers one. For everything else, the same one file as **Best Quality**. |
| **Balanced** | The same one file as **Best Quality** in this version. |
| **Compact** | The smallest file, by the size Humble lists. Files with no listed size count last. |
| **Everything** | Every file the product offers. |

## The default lists

**Best Quality** (and the profiles built on it) walk down these lists. A format that isn't on a product's list ranks after every format that is.

| Kind | Default order, best first |
|---|---|
| Comics | CBZ, CBR, PDF, EPUB |
| Books | EPUB, PDF, MOBI |
| Audio | FLAC, ALAC, WAV, M4B, MP3 |
| Video | MP4 |

Within one format, a file whose label marks higher quality (such as HQ) comes first. A label that marks lower quality (such as LQ) comes last. Then the larger file wins. HumbleDown also keeps lists for software (DMG, PKG, ZIP), assets (ZIP, PDF, EPUB) and unknown items (ZIP, PDF, EPUB). Settings does not show those three.

## If this didn't work

If a product shows **Not selected** or the wrong format, click it and read **Why These Formats**. If Humble's listing gave a format HumbleDown doesn't recognise, it may be treated as unknown. Please file an issue with the kind of bundle and what the inspector showed.

## Where next

- [Download several bundles and manage the queue](download-queue.md)
- [Reference: the Bundle menu and Settings](../reference.md)
- [Find keys and items without files](keys.md)
