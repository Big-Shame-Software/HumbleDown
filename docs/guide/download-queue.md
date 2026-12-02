---
title: Download several bundles and manage the queue
verified_version: 0.1.0
verified_commit: v0.1.0
macos: "27"
status: final
---

# Download several bundles and manage the queue

By the end you will have added a second bundle while the first is still downloading, and know how to stop, retry and clear files. Files from every bundle share one queue.

*Describes HumbleDown 0.1.0.*

## Before you start

- Load a bundle and start its download: see the [Quick Start](../quick-start.md).
- **Limitation.** The queue is not saved when you quit HumbleDown. See [Limitations](../limitations.md).

## 1. Add a bundle's files to the queue

With a bundle loaded and its files ticked, click **Download N Files**. While the queue is busy, this button reads **Queue N Files**.

You should see: the files join the end of the queue. HumbleDown first collects a link for each file from the bundle's page on Humble, one at a time, so each file passes through **Waiting for link** and **Getting link** before it downloads.

## 2. Open another bundle

Click **Choose Bundle** (the back arrow at the top left of the toolbar), then click another bundle and **Load This Bundle**.

You should see: the second bundle's products. The **Downloads** item in the sidebar shows a number badge of files still to finish. Files from the first bundle keep downloading.

**Note.** If you leave a bundle's page before all its links are collected, those files show "Waiting until you're back in the download list." They carry on when you are back at the **Download** step. See [Troubleshooting](../troubleshooting.md).

## 3. Add the second bundle's files

Click **Queue N Files**.

You should see: the progress bar and totals above the bottom bar now include both bundles.

If every ticked file is already queued or downloaded, an alert reads "Every ticked file is already in the queue or downloaded." Files already queued or finished are skipped, so you can press the button again without getting duplicates.

## 4. Watch the Downloads list

Click **Downloads** in the sidebar (or press ⌘7, Command-7).

You should see: every file you've added, grouped under its bundle's name. Each row shows the product, its format, a progress bar while it downloads, and a line such as "1.2 GB of 2.4 GB". Finished rows read "Downloaded" and the size.

<picture>
  <source srcset="../images/download-queue-1-downloads-list-dark.png" media="(prefers-color-scheme: dark)">
  <img src="../images/download-queue-1-downloads-list-light.png" alt="The Downloads list for the simulated sample: files grouped under the bundle's name, most Downloaded, one Failed with a Retry button, one with a note about Humble's listing, and the overall progress bar" width="1200">
</picture>

*Simulated sample bundle: the downloads are simulated.*

The line under the progress bar shows bytes done and total, files finished, speed and time left while files are downloading. When nothing is left it ends with "all done", or "finished with problems" if any file failed.

## 5. Stop a file or everything

Click the stop button (a circled cross) on a row, or click **Stop All** in the bottom bar. **Stop All** is also File ▸ **Stop All Downloads** (⌘., Command-Period).

You should see: stopped files read **Stopped**. A stopped or failed file leaves no partial file in your folder.

## 6. Retry failed or stopped files

Click **Retry** on a row. To retry them all, click **Retry Failed** in the bottom bar, or choose File ▸ **Retry Failed and Stopped Downloads**.

You should see: the file goes back to **Waiting for link**, gets a fresh link and downloads again from the start.

**Note.** If the file's bundle isn't the page on screen, HumbleDown opens that bundle's page itself, but only while you are not in steps 1 or 2.

## 7. Clear what has finished

Click **Clear Finished** at the top of the Downloads list, or choose File ▸ **Clear Finished Downloads**.

You should see: rows that read **Downloaded** or **Downloaded, see note** leave the list. Failed and stopped rows stay. To remove one, right-click it and choose **Remove from List**.

Clearing the list doesn't delete any file from your disk.

## Where the files go

- HumbleDown saves into the folder you chose, in a folder named after the bundle: `<chosen folder>/<bundle name>/<file name>`.
- A `/` or `:` in a bundle or file name is replaced by `-`.
- If a folder with the bundle's name already exists, HumbleDown uses it and adds new files beside what's there.
- HumbleDown never overwrites a file. If the name is taken, it adds a number before the extension, so `book.epub` becomes `book 2.epub`, then `book 3.epub`.
- To change the folder, choose File ▸ **Change Download Folder…** or click **Change…** in the bottom bar. It applies to files you add from then on.
- To see the files, click **Show in Finder** in the bottom bar, or File ▸ **Show Downloads in Finder**.

## Expired links

Each file is fetched with a signed link from Humble. HumbleDown fetches a fresh link when a link is more than 30 minutes old before its turn to download, and when Humble rejects a link or a download stops partway. A file gets up to two fresh links this way. After that it shows **Failed** with a message ending "Tried 3 times." Click **Retry** to start it again.

We don't know how long Humble's signed download links stay valid; Humble doesn't say. HumbleDown fetches a new link before a download starts if its link is more than 30 minutes old, and fetches another when Humble rejects one.

## If this didn't work

If files sit at **Waiting for link**, the cause is usually the page: HumbleDown needs a bundle's page on Humble to collect links. Open [Troubleshooting](../troubleshooting.md) and look for the line shown under the file.

## Where next

- [Troubleshooting](../troubleshooting.md)
- [Reference: the Downloads list](../reference.md)
- [Choose which formats to download](choose-formats.md)
