---
title: Find keys and items without files
verified_version: 0.1.0
verified_commit: 1ceff83
macos: "27"
status: draft
---

# Find keys and items without files

By the end you will know which items in a bundle give a key or have nothing to download, and how to redeem a key on Humble's page. It takes a minute.

Some bundle items give a key instead of files. HumbleDown lists them but never reveals or redeems a key, because revealing a key on Humble can't be undone.

*Describes HumbleDown 0.1.0 (unreleased).*

## Before you start

Load a bundle: see the [Quick Start](../quick-start.md).

**Heads up.** HumbleDown never clicks a key's button. You reveal or redeem keys yourself, on Humble's page.

## 1. Open the list of items without files

If the bundle has any, a link such as "1 item has no files" (or "3 items have no files") appears above the product list, with a key symbol. Click it. You can also click **Keys and No Files** in the sidebar, or press ⌘6 (Command-6).

You should see: the list shows only items that have no downloadable file. The **Keys and No Files** item appears in the sidebar only when the bundle has at least one.

## 2. Read an item's status

Look at the **Status** column.

You should see: **Key on Humble** for an item that gives a key, or **No files** for an item Humble lists with nothing to download. Their **Format** column reads **Key** or a dash, and they have no checkbox.

**Note.** **Select All** doesn't tick these items, and they are never downloaded.

## 3. Open an item to see its explanation

Click the item.

You should see: the inspector, headed **Key** or **No Files**. For a key it reads: "This item is a key, not a download. HumbleDown doesn't reveal or redeem keys, because revealing a key on Humble can't be undone. Open it on Humble to redeem it." For an item with nothing to download it reads "Humble offers no downloadable files for this item."

## 4. Redeem a key on Humble

Click **Open on Humble to Redeem** in the inspector. The same command is in the right-click menu of a key item.

You should see: the window returns to Humble's site, on that bundle's page, with a **Back to Download** button in the bar above it. Reveal or redeem the key there, by hand.

## 5. Return to your list

Click **Back to Download**.

You should see: the product list again, with the bundle's window title.

## Products that have files and a key

A product that offers files and also a key stays in the normal list, with a small key symbol beside its title. Hover over the symbol to read "This product also has a key on Humble." Its files download as usual. Its key is left alone.

## If this didn't work

If a key item shows no **Open on Humble to Redeem** button, it is probably listed as **No files**: Humble didn't mark it as redeemable. If an item you expected to see is missing, please file an issue and say what kind of bundle it was. The [Limitations page](../limitations.md) lists what has been tested.

## Where next

- [Choose which formats to download](choose-formats.md)
- [Reference: the inspector](../reference.md)
- [Troubleshooting](../troubleshooting.md)
