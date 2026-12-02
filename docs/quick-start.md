---
title: Quick Start
verified_version: 0.1.0
verified_commit: v0.1.0
macos: "27"
status: final
---

# Quick Start: download a bundle

You will sign in to Humble, load one bundle you bought and download its files into a folder. The time depends on the bundle's size and your connection.

*Written for HumbleDown 0.1.0 on macOS 27.*

## Before you start

- **Limitation.** HumbleDown is source only. Build it first: see [Build](build.md). It needs macOS 27 and Xcode 27.
- **Limitation.** HumbleDown depends on how Humble's website is built inside, and can stop working when Humble changes its site. It is not made by, endorsed by or affiliated with Humble Bundle. See [Limitations](limitations.md).
- You need a Humble Bundle account with a bundle you bought.
- Choose a folder with room for the bundle. One bundle in testing was about 10 GB.
- HumbleDown saves files into a new folder inside the folder you choose. It never overwrites a file you already have.

## 1. Open HumbleDown

Open the **HumbleDown** app.

You should see: a window titled **HumbleDown**. At the top, a step bar reads **Sign In**, **Open a Bundle**, **Download**, with **Sign In** highlighted. Under it, the line "Sign in to Humble Bundle" and Humble's own page.

<picture>
  <source srcset="images/quick-start-1-sign-in-dark.png" media="(prefers-color-scheme: dark)">
  <img src="images/quick-start-1-sign-in-light.png" alt="The HumbleDown window at step 1: the step bar with Sign In highlighted, the line Sign in to Humble Bundle, and Humble's general sign-in page below it" width="1200">
</picture>

*Humble's own sign-in page, signed out.*

If you already signed in on an earlier launch, you will see step 2 instead. Go to step 3.

## 2. Sign in on Humble's page

Type your Humble details into Humble's sign-in page, inside the HumbleDown window.

You should see: the step bar moves to **Open a Bundle**, the line reads "Open the bundle you want to download", and your Humble library appears.

**Note.** You type your password on Humble's page. HumbleDown never sees or stores it.

## 3. Open one bundle

Click a bundle in your library.

You should see: the bundle's page. Wait until its formats have appeared on the page. The line reads "Load this bundle", and **Load This Bundle** is available.

<picture>
  <source srcset="images/quick-start-2-bundle-page-dark.png" media="(prefers-color-scheme: dark)">
  <img src="images/quick-start-2-bundle-page-light.png" alt="The top of the HumbleDown window at step 2: the step bar with Open a Bundle highlighted, the line Load this bundle, and the Load This Bundle button at the right" width="1200">
</picture>

*Cropped above the web page.*

## 4. Load the bundle

Click **Load This Bundle** (or press ⌘L, Command-L).

You should see: the step bar moves to **Download**, and the window title becomes the bundle's name. The list shows each product with a ticked box, its format in the **Format** column and its size. Above the list, a line such as "34 products · 55 files available".

<picture>
  <source srcset="images/quick-start-3-product-list-dark.png" media="(prefers-color-scheme: dark)">
  <img src="images/quick-start-3-product-list-light.png" alt="The Download step with the simulated sample bundle: a sidebar of filters, a product list with ticked checkboxes, formats and sizes, an inspector showing one book's formats, and a Download 10 Files button" width="1200">
</picture>

*Simulated sample bundle: made-up titles, nothing is downloaded.*

## 5. Look at one choice

Click one product in the list.

You should see: on the right, the inspector with the product's title, a **Formats** heading with a checkbox for each file Humble offers, and **Why These Formats** with a sentence about the choice.

**Note.** **Best Quality** is the default profile. It picks one file per product. To change how, see [Choose which formats to download](guide/choose-formats.md).

## 6. Start the download

Click **Download N Files** at the bottom right. N is the number of ticked files.

You should see: a folder dialog with the message "Choose where HumbleDown saves your downloads. Each bundle gets its own folder inside it." and a **Save Downloads Here** button.

## 7. Choose a folder

Pick a folder in the dialog, then click **Save Downloads Here**.

You should see: a progress bar above the bottom bar, with a line such as "3.2 GB of 10.1 GB · 12 of 34 files · 24 MB/s · about 4 min left". In the list, each product's **Status** changes as its files go through **Getting link**, **Queued**, **Downloading** and **Checking**. The bottom bar reads "Saves to" and your folder's name.

<picture>
  <source srcset="images/quick-start-4-downloading-dark.png" media="(prefers-color-scheme: dark)">
  <img src="images/quick-start-4-downloading-light.png" alt="The product list while the simulated sample downloads: per-row progress bars and states (Downloaded, Failed, Queued), an overall progress bar with size, files, speed and time left, and Retry Failed, Stop All and Queue 10 Files buttons" width="1200">
</picture>

*Simulated sample bundle: the downloads are simulated.*

## 8. Wait for the run to finish

Leave HumbleDown open while the files download.

You should see: the progress line ends with "all done", each product's **Status** reads **Downloaded**, and a **Show in Finder** button appears in the bottom bar. If some files need attention, a **Failed** or **Note** button appears beside the progress line. See [If this didn't work](#if-this-didnt-work).

## 9. Open the result

Click **Show in Finder**.

You should see: Finder showing your chosen folder, with a folder named after the bundle selected. Open it. It holds the bundle's files, one per product with the default profile. That is your first result.

## If this didn't work

HumbleDown depends on Humble's page, so some of these are ours to fix.

- If the first page didn't load, click **Reload** in the bar above it.
- If **Load This Bundle** stays unavailable, open one bundle from your library first.
- If a file shows **Failed** or a note, click the **Failed** or **Note** button beside the progress line to read why.

The [Troubleshooting page](troubleshooting.md) covers each of these.

## Where next

- [Choose which formats to download](guide/choose-formats.md)
- [Download several bundles and manage the queue](guide/download-queue.md)
- [Reference](reference.md)
