---
title: Limitations
verified_version: 0.1.0
verified_commit: v0.1.0
macos: "27"
status: final
---

# Limitations

What HumbleDown 0.1.0 doesn't do, or hasn't been tested on. Each limitation is stated once here, and the other pages link to it.

## Not affiliated with Humble Bundle

HumbleDown is not made by, endorsed by or affiliated with Humble Bundle.

## Source only, macOS 27, Xcode 27

There is no prebuilt download. You build HumbleDown yourself, and it needs macOS 27 and Xcode 27 (built with Xcode 27.2). See [Build](build.md).

## It depends on how Humble's site is built

HumbleDown signs in through Humble's own website inside the app. It gets each file by clicking Humble's own download button on the bundle page and catching the link the page opens. It reads a bundle's products and sizes from the page's own data. None of that is a public interface, so when Humble changes its site, HumbleDown can stop working until it is updated.

## Terms of service

HumbleDown clicks download buttons on Humble's own page for you. That automation may not fit Humble's terms of service; we haven't checked, and we make no claim either way. You use it with your own account, at your own risk.

## How long signed links last

We don't know how long Humble's signed download links stay valid; Humble doesn't say. HumbleDown fetches a new link before a download starts if its link is more than 30 minutes old, and fetches another when Humble rejects one.

## Tested on one library only

HumbleDown has been tested by its owner on one Humble library, on Apple silicon, on macOS 27. That covered:

- a bundle of books and comics (34 products, 55 files, about 10 GB), downloaded as a whole bundle, three files at a time, every file checked;
- single files;
- a book bundle tier that gives a key instead of files.

Nothing else has been tested: no audio, video or software bundles, no very large libraries and no other accounts. Only Apple silicon has been tested.

## Keys are never revealed or redeemed

HumbleDown never reveals or redeems keys, because revealing a key on Humble can't be undone. It lists such items and offers **Open on Humble to Redeem**, which shows the bundle's page. You redeem the key there. See [Find keys and items without files](guide/keys.md).

## Humble's file listing is sometimes out of date

Some files' size or MD5 in Humble's own listing is out of date, seen on several re-uploaded comics. HumbleDown then tests the file itself and keeps it with a note: EPUB, CBZ and ZIP files get a full archive test, and PDFs a header check. Any other kind of file can't be tested this way, and is kept with a note saying so. A file that fails its own test is deleted and shown as **Failed**.

## The queue is not saved

The queue is lost when you quit HumbleDown. Files already downloaded stay in your folder. You add unfinished files again after relaunching.

## Links are collected one page at a time

HumbleDown collects each file's link from its bundle's page on Humble, one file at a time. While it does, the page can't be used for something else. Files whose links are still needed when you leave the page show "Waiting until you're back in the download list." and carry on when you return. See [Troubleshooting](troubleshooting.md).

## Products are sorted by their formats

HumbleDown decides whether a product is a comic, a book, audio and so on from the formats it offers. A comic offered only as PDF and EPUB counts as a book. This affects which list **Best Quality** uses, and which filter in the sidebar shows the product.

## Balanced and Best Quality pick the same file

In this version **Balanced** picks the same file as **Best Quality**.

## Settings shows four format lists

Settings ▸ **Formats** lets you reorder lists for comics, books, audio and video. Software, assets and unknown items use fixed default lists you can't change.

## No resume

A stopped or failed file starts again from the beginning. HumbleDown doesn't resume part of a file.

## No help inside the app

The Help menu has one item, **Report an Issue…**, which opens a new issue on GitHub. The documentation is these pages; there is no help window inside the app yet.

## What HumbleDown changes on your Mac

HumbleDown writes new files only into the folder you choose, in a subfolder named after the bundle. It never overwrites a file and doesn't delete or rename your existing files. A file that is stopped, fails or fails its test leaves no partial file in your folder. It keeps your Humble login in the app's own website data until you choose File ▸ **Sign Out of Humble**, and it remembers its settings and the folder you chose.

## The command-line tool is for developers

`humble-inventory` reads a saved bundle page and writes JSON. A saved page holds no download links, so the tool can't download anything. It is not part of the app. See [Build](build.md).

## Debug builds

Debug builds add a **Debug** menu and a **Diagnostics** window for developers. They are not part of a normal build and are not documented.
