---
title: Reference
verified_version: 0.1.0
verified_commit: v0.1.0
macos: "27"
status: final
---

# Reference

Every menu item, button, setting and shortcut in HumbleDown 0.1.0, in the order you meet them. For steps, see the [Quick Start](quick-start.md) and the task guides.

Debug builds, made from the source in the Debug configuration, add a **Debug** menu and a **Diagnostics** window for developers. They are not part of a normal build and are not described here.

## Quick reference: keyboard shortcuts

| Shortcut | Command | Where |
|---|---|---|
| ⌘O (Command-O) | **Choose Bundle** | File menu |
| ⌘L (Command-L) | **Load This Bundle** | File menu |
| ⌘D (Command-D) | **Download Ticked Files** | File menu |
| ⌘. (Command-Period) | **Stop All Downloads** | File menu |
| ⌘1 to ⌘7 (Command-1 to Command-7) | Show **All Items**, **Books**, **Comics**, **Audio**, **Other**, **Keys and No Files**, **Downloads**, in that order | View menu |
| ⌘, (Command-Comma) | Open Settings. This is the standard macOS shortcut for the **Settings…** item. | HumbleDown menu |

## HumbleDown menu

### About HumbleDown
Where: HumbleDown menu ▸ About HumbleDown
What it does: opens the About window, which replaces the standard About panel.
Default: none.
Shortcut: none.

### Settings…
Where: HumbleDown menu ▸ Settings…
What it does: opens the Settings window. This item is the standard macOS Settings item. It is described under [Settings](#settings).
Shortcut: ⌘, (Command-Comma).

## File menu

### Choose Bundle
Where: File ▸ Choose Bundle
What it does: shows Humble's library so you can open another bundle.
Shortcut: ⌘O (Command-O).
Heads up: unavailable until you are signed in. Files in the queue keep downloading while you choose.

### Load This Bundle
Where: File ▸ Load This Bundle
What it does: reads the open bundle page's products, formats, sizes and checksums, and moves to the **Download** step.
Shortcut: ⌘L (Command-L).
Heads up: available only at the **Open a Bundle** step, with a single bundle's page open.

### Download Ticked Files
Where: File ▸ Download Ticked Files
What it does: adds every ticked file to the download queue. The first time, it asks for a folder.
Shortcut: ⌘D (Command-D).
Heads up: unavailable unless you are at the **Download** step with at least one file ticked.

### Stop All Downloads
Where: File ▸ Stop All Downloads
What it does: stops every file still to finish: links being fetched, files waiting and files downloading.
Shortcut: ⌘. (Command-Period).
Heads up: available only while the queue is busy.

### Retry Failed and Stopped Downloads
Where: File ▸ Retry Failed and Stopped Downloads
What it does: sends every failed or stopped file back to get a fresh link and download again.
Shortcut: none.
Heads up: available only when at least one file is failed or stopped.

### Clear Finished Downloads
Where: File ▸ Clear Finished Downloads
What it does: removes finished files from the Downloads list. It doesn't delete them from your disk.
Shortcut: none.
Heads up: available only when at least one file has finished (**Downloaded** or **Downloaded, see note**).

### Change Download Folder…
Where: File ▸ Change Download Folder…
What it does: opens a folder dialog to choose where downloads are saved. The dialog says "Choose where HumbleDown saves your downloads. Each bundle gets its own folder inside it." and its button reads **Save Downloads Here**.
Shortcut: none.
Default: none until you choose one. The folder is remembered between launches.

### Show Downloads in Finder
Where: File ▸ Show Downloads in Finder
What it does: shows in Finder the folder files were last added to (the bundle's folder), or the download folder if nothing has been added.
Shortcut: none.
Heads up: unavailable until a download folder is set.

### Sign Out of Humble
Where: File ▸ Sign Out of Humble
What it does: removes Humble's cookies and website data from HumbleDown, clears the loaded bundle and product list, and shows Humble's sign-in page.
Shortcut: none.
Heads up: unavailable while the queue is busy. Stop or finish the downloads first.

## Bundle menu

### Choose Formats By
Where: Bundle ▸ Choose Formats By
What it does: sets the profile that decides which files are ticked: **Best Quality**, **Archival**, **Balanced**, **Compact** or **Everything**. See [Choose which formats to download](guide/choose-formats.md).
Default: **Best Quality**.
Heads up: the same setting as the toolbar menu **Choose Formats By** and the Settings picker **Choose formats by**. It is remembered.

### Add PDF Backup Copy
Where: Bundle ▸ Add PDF Backup Copy
What it does: when on, also ticks each product's largest PDF if its chosen format is something else and no PDF is ticked.
Default: off. It is remembered.
Heads up: the same setting as the toolbar switch **PDF Backup Copy**.

### Select All for Download
Where: Bundle ▸ Select All for Download
What it does: ticks every product currently listed that has files.
Heads up: available only at the **Download** step, and not in the **Downloads** list.

### Select None for Download
Where: Bundle ▸ Select None for Download
What it does: unticks every product currently listed.
Heads up: available only at the **Download** step, and not in the **Downloads** list.

## View menu

### All Items, Books, Comics, Audio, Other, Keys and No Files, Downloads
Where: View ▸ (the first seven items)
What it does: chooses what the middle column shows: all products, only one kind, only items without files, or the **Downloads** list. A checkmark shows the current one.
Shortcut: ⌘1 to ⌘7 (Command-1 to Command-7), in that order.
Heads up: available only at the **Download** step, and only for kinds the loaded bundle contains. **All Items** and **Downloads** are always available there. The system's own View items follow them.

## Help menu

### Report an Issue…

Opens a new issue for HumbleDown on GitHub in your browser, with HumbleDown's version and build and your macOS version filled in, and headings for what happened, what you expected and the steps to see it again. HumbleDown sends nothing itself: you read and edit the issue, then submit it on GitHub, or close the page.

## Windows and steps

### Step bar
Where: top of the window at steps 1 and 2, and above the product list at step 3
What it does: shows **Sign In**, **Open a Bundle** and **Download**, with the current step highlighted and finished steps checked. VoiceOver reads it as "Step N of 3" and the step's name.

### Sign in to Humble Bundle (step 1)
Where: main window, **Sign In** step
What it does: shows Humble's sign-in page. The line under the headline reads "Your login stays in HumbleDown. It is never sent anywhere except Humble."
Heads up: you type your password on Humble's page. HumbleDown never sees or stores it.

### Reload
Where: step 1 or 2, top right of the bar, shown only when Humble's page failed to load
What it does: loads the page again. The headline then reads "Humble's page didn't load" with the system's error text under it.

### Open the bundle you want to download (step 2)
Where: main window, **Open a Bundle** step
What it does: shows your Humble library. The line reads "Click a bundle in your library below." Once a bundle's page is open, the headline reads "Load this bundle" and the line reads "Click Load This Bundle when its formats have appeared."

### Load This Bundle
Where: step 2, top right of the bar
What it does: the same as File ▸ **Load This Bundle**.
Default: unavailable until a single bundle's page is open. Its hover help reads "Open one bundle from your library first." until then, and "Read this bundle's products and formats." after.
Shortcut: ⌘L (Command-L).

### Back to Download
Where: steps 1 and 2, top right of the bar, shown once a bundle has been loaded
What it does: returns to the product list and lets the queue use the browser again.

## Download step: sidebar

### Show
Where: sidebar, first section
What it does: filters the product list. It holds **All Items**, **Books**, **Comics**, **Audio**, **Other** and **Keys and No Files**. A filter appears only if the bundle has products of that kind. **Other** holds items that are not books, comics or audio and do have files.
Shortcut: ⌘1 to ⌘6 (Command-1 to Command-6).

### Downloads
Where: sidebar ▸ Queue
What it does: shows the **Downloads** list. A number badge counts files still to finish.
Shortcut: ⌘7 (Command-7).

## Download step: toolbar

### Choose Bundle (toolbar)
Where: toolbar, top left (back arrow)
What it does: the same as File ▸ **Choose Bundle**. Hover help: "Go back to your Humble library to open another bundle."

### Choose Formats By (toolbar)
Where: toolbar menu
What it does: the same as Bundle ▸ **Choose Formats By**. Hover help: "How HumbleDown picks formats for each product. Best Quality follows Settings ▸ Formats."

### PDF Backup Copy
Where: toolbar switch
What it does: the same as Bundle ▸ **Add PDF Backup Copy**. Hover help: "Also download each product's PDF when the chosen format is something else."

## Download step: product list

### Summary line
Where: above the product list, right
What it does: reads "N products · M files available".

### Select All and Select None
Where: above the product list, left
What it does: **Select All** ticks every product listed that has files. **Select None** unticks every product listed. Hover help: "Select every product listed for download." and "Select no products for download."

### N items have no files
Where: above the product list, right of **Select None**, shown only when the bundle has such items and the **Keys and No Files** filter is not already chosen
What it does: switches the list to **Keys and No Files**. The text reads "1 item has no files" or "N items have no files", with a key symbol. Hover help: "Keys and other items without downloads. HumbleDown doesn't reveal or redeem keys."

### Product list columns
Where: product list
What it does: a checkbox column (for VoiceOver it is "Download" and the product's title) and these columns:

- **Product**: the title. A key symbol beside it means "This product also has a key on Humble."
- **Format**: the ticked formats joined with "+", or **Not selected**, **Key** or a dash for items without files.
- **Size**: the total size of the ticked files, or a dash.
- **Status**: **Key on Humble** or **No files** for items without files. Otherwise the file's queue state, or a progress bar with a percentage while downloading. Hover over a status to read its note.

Heads up: double-clicking a row ticks it, or unticks it if it was all ticked. Hold Command or Shift to highlight several rows.

### Product right-click menu
Where: right-click a highlighted product or products
What it does: offers these items.

- **Download Now** (**Download N Products Now** for several): ticks the products if needed and downloads only them.
- **Select for Download**: ticks the products with the current profile's formats.
- **Don't Download**: unticks them.
- **Stop Downloading**: stops their files that are still to finish.
- **Retry Download**: retries their failed or stopped files.
- **Show in Finder**: shows their downloaded files.
- **Open on Humble to Redeem**: shown only if one of them can give a key. See [Find keys and items without files](guide/keys.md).
- **Copy Title** (**Copy Titles** for several): copies the title or titles to the clipboard.

Heads up: items are unavailable when they don't apply, such as **Stop Downloading** when nothing is downloading.

## Download step: inspector

### Inspector
Where: right column, when one product is highlighted
What it does: shows the product's kind (or **Key** or **No Files**), its title, then:

- **Formats**: a checkbox for each file Humble offers, with its label or format, its size (or "Unknown size") and, if it is queued, its state symbol. Ticking and unticking changes what will download.
- **Open on Humble to Redeem**: shown for items that can give a key.
- **Why These Formats**: a sentence saying why the profile chose what it did.

When nothing is highlighted it reads **No Product Selected**, "Click a product to see its formats." When several are highlighted it reads "N Products Selected", "Right-click them to download, select or retry them together."

## Download step: bottom bar

### Selection summary
Where: bottom bar, left, in the product list
What it does: reads "N files selected from X of Y products · size".

### Folder line
Where: bottom bar, below the summary
What it does: reads "Saves to" and the folder's name, or "You'll choose a folder when you download." before one is set.

### Change…
Where: bottom bar, beside the folder line, once a folder is set
What it does: the same as File ▸ **Change Download Folder…**.

### Retry Failed
Where: bottom bar, shown when any file is failed or stopped
What it does: retries those files with fresh links. Hover help: "Download failed and stopped files again, with fresh links."

### Show in Finder
Where: bottom bar, shown once files have finished and the queue is idle
What it does: the same as File ▸ **Show Downloads in Finder**.

### Stop All
Where: bottom bar, shown while the queue is busy (stop symbol)
What it does: the same as File ▸ **Stop All Downloads**.

### Download N Files / Queue N Files
Where: bottom bar, right, in the product list (not in the **Downloads** list)
What it does: adds the ticked files to the queue. It reads **Queue N Files** while the queue is busy, and "1 File" when there is one.
Shortcut: ⌘D (Command-D), as File ▸ **Download Ticked Files**.
Heads up: unavailable when no file is ticked.

### Progress bar and line
Where: bottom bar, shown once anything is queued
What it does: the bar is overall progress. The line reads, for example, "3.2 GB of 10.1 GB · 12 of 34 files · 24 MB/s · about 4 min left". When the queue is idle it ends with "all done" or "finished with problems". Speed and time left show only while files are downloading.

### Failed and Note button
Where: beside the progress line, shown when any file failed or has a note
What it does: reads, for example, "2 Failed, 3 Notes" and opens a list with each file's name, format and message.

## Downloads list

### Downloads (list)
Where: middle column with **Downloads** chosen
What it does: lists every queued file from every bundle, grouped under the bundle's name. Each row shows the product, its format or quality label, a progress bar while downloading and a detail line. When empty it reads **Nothing Queued**, "Select products in a bundle and click Download."

### Clear Finished
Where: top right of the Downloads list
What it does: the same as File ▸ **Clear Finished Downloads**.
Heads up: unavailable when nothing has finished.

### Row buttons
Where: right end of each row
What it does: **Retry** on a failed or stopped file. A magnifier (**Show in Finder**) on a downloaded file. A circled cross (**Stop this file**) on a file still to finish.

### Downloads right-click menu
Where: right-click one or more highlighted files
What it does: offers these items.

- **Stop**: stops files still to finish.
- **Retry**: retries failed or stopped files.
- **Show in Finder**: shows downloaded files.
- **Copy File Name** (**Copy File Names** for several): copies the names to the clipboard.
- **Remove from List**: removes finished, failed or stopped files from the list. It doesn't delete the files.

## File states

| State shown | Meaning |
|---|---|
| **Waiting for link** | Waiting for its download link from Humble's page. A note may say why. |
| **Getting link** | HumbleDown is clicking Humble's button for this file. |
| **Queued** | Has a link; waiting for a free slot. |
| **Downloading** | Transferring. |
| **Checking** | Complete; being checked against Humble's listing and, if needed, tested itself. |
| **Downloaded** | Saved and checked. |
| **Downloaded, see note** | Saved and kept, with a note. See [Troubleshooting](troubleshooting.md). |
| **Failed** | Not saved. The note says why. |
| **Stopped** | You stopped it. Not saved. |

## Settings

Open Settings with HumbleDown menu ▸ **Settings…** or ⌘, (Command-Comma). It has two tabs.

### General ▸ Choose formats by
Where: Settings ▸ General
What it does: the same setting as Bundle ▸ **Choose Formats By**.
Default: **Best Quality**.

### General ▸ Downloads at once
Where: Settings ▸ General
What it does: sets how many files download at the same time, with a stepper from 1 to 8. It reads "Downloads at once: 3".
Default: 3. It is remembered. Links are still fetched one at a time.

### Formats
Where: Settings ▸ Formats
What it does: sets the order **Best Quality** (and **Balanced**, and **Archival**) uses. It opens with the text "Best Quality downloads the first format on each list that a product offers. Within one format it prefers a file labelled HQ, then the larger file." Sections **Comics**, **Books**, **Audio** and **Video** each list their formats, numbered, with an up arrow and a down arrow on each row (VoiceOver: "Move CBZ up", "Move CBZ down", and so on).
Default: comics CBZ, CBR, PDF, EPUB; books EPUB, PDF, MOBI; audio FLAC, ALAC, WAV, M4B, MP3; video MP4.
Heads up: your order is remembered. Changing it re-chooses files for products you haven't changed by hand.

### Restore Default Order
Where: Settings ▸ Formats, bottom
What it does: puts every list back to the default order.
Heads up: unavailable when the lists already match the default.

## Dialogs

### Choose where HumbleDown saves your downloads
Where: a folder dialog, opened by the first download, **Download Now**, **Change…** or File ▸ **Change Download Folder…**
What it does: asks for the folder. Its message reads "Choose where HumbleDown saves your downloads. Each bundle gets its own folder inside it." Its button reads **Save Downloads Here**.

### Something Went Wrong
Where: an alert over the main window, with an **OK** button
What it does: shows the reason. Messages you may meet:

- "Every ticked file is already in the queue or downloaded."
- "HumbleDown no longer has permission to save into “folder name”. Choose the folder again with File ▸ Change Download Folder…"
- "Could not create the folder for this bundle:" and the system's reason.

## About window

### About window
Where: HumbleDown menu ▸ About HumbleDown
What it does: shows the app icon, "HumbleDown", the version (for example "Version 0.1.0 (1)", version and build number), the line "Gets the bundles you bought off Humble's shelf and onto your disk, in the best format, all at once.", "Filed under: Utilities, File Management", the Big Shame Software mark, "N©! Big Shame Software 2026" and "a Big Shame Software app · public domain".

<picture>
  <source srcset="images/about-1-window-dark.png" media="(prefers-color-scheme: dark)">
  <img src="images/about-1-window-light.png" alt="The About window: the HumbleDown icon with a starburst, version 0.1.0 (1), the line Filed under: Utilities, File Management, the Big Shame Software mark and the N©! line" width="360">
</picture>

## What HumbleDown remembers

HumbleDown remembers these between launches: the profile, the format order, **PDF Backup Copy**, **Downloads at once** and the download folder (with the system's permission to write to it). It also keeps your Humble login in its own website data until you choose File ▸ **Sign Out of Humble**. It does not remember the queue.
