---
title: Troubleshooting
verified_version: 0.1.0
verified_commit: 1ceff83
macos: "27"
status: draft
---

# Troubleshooting

Something not working is usually our doing, or Humble's page changing under us. Find your symptom, then try the checks in order: the cheapest comes first.

*Written for HumbleDown 0.1.0 (unreleased) on macOS 27.*

HumbleDown works by driving Humble's own website, so when Humble changes its site, several of these can start to fail until HumbleDown is updated. See [Limitations](limitations.md).

## Symptoms

- [Humble's page didn't load](#humbles-page-didnt-load)
- [Load This Bundle is unavailable](#load-this-bundle-is-unavailable)
- [I clicked Load This Bundle and nothing changed](#i-clicked-load-this-bundle-and-nothing-changed)
- [A file shows Failed](#a-file-shows-failed)
- [A file shows Downloaded, see note](#a-file-shows-downloaded-see-note)
- [Files say "Waiting until you're back in the download list."](#files-say-waiting-until-youre-back-in-the-download-list)
- [Files say "Sign in to Humble again to continue."](#files-say-sign-in-to-humble-again-to-continue)
- [Files say "Humble's page didn't show this bundle's formats. Open the bundle again to continue."](#files-say-humbles-page-didnt-show-this-bundles-formats-open-the-bundle-again-to-continue)
- [HumbleDown has no permission to save into the folder](#humbledown-has-no-permission-to-save-into-the-folder)
- ["Every ticked file is already in the queue or downloaded."](#every-ticked-file-is-already-in-the-queue-or-downloaded)
- [Sign Out of Humble is unavailable](#sign-out-of-humble-is-unavailable)
- [My queue is gone after I quit](#my-queue-is-gone-after-i-quit)
- [The app icon is blank after building](#the-app-icon-is-blank-after-building)

### Humble's page didn't load
Why it happens: the page couldn't be fetched, or the connection dropped. The headline reads "Humble's page didn't load" and the line under it gives the system's reason.

Try this:

1. Click **Reload** in the bar above the page.
2. Check that your Mac is online.
3. If it still fails, quit and reopen HumbleDown.

Still stuck: open an issue and include the reason shown under the headline. Leave out account details.

### Load This Bundle is unavailable
Why it happens: **Load This Bundle** works only when the page open in HumbleDown is a single bundle's page in your library. A library list, a sign-in page or a product page doesn't count. Humble changes pages without a full reload, so HumbleDown watches the page's address.

Try this:

1. Check the step bar. If it reads **Sign In**, sign in first.
2. At **Open a Bundle**, click one bundle in your library.
3. Hover over the button. Its help says "Open one bundle from your library first." until a bundle's page is open.
4. Wait for the page to finish loading, then try again.

Still stuck: open an issue and say which Humble page was on screen.

### Load This Bundle says it found no products
Why it happens: HumbleDown reads the products from the page's own data. If the page hasn't finished showing its formats, there is nothing to read yet, and an alert says HumbleDown found no products on this page.

Try this:

1. Wait until the formats have appeared on Humble's bundle page.
2. Click **Load This Bundle** again.
3. Go back to your library, open the bundle again, wait, and click once more.

Still stuck: open an issue with the kind of bundle (books, games, software and so on).

### A file shows Failed
Why it happens: the file was not saved. Its row in the **Downloads** list says why, and so does the **Failed** button beside the progress line.

Try this:

1. Click the **Failed** button beside the progress line (it may read "2 Failed, 3 Notes") and read the message for the file.
2. Click **Retry** on the file's row in the **Downloads** list, or **Retry Failed** to retry them all. HumbleDown fetches a fresh link and starts the file again.
3. Match the message to this list:
   - "Humble's download link expired or was rejected." or "The download stopped partway.", ending "Tried 3 times.": HumbleDown asked for fresh links twice and the file still failed. Retry later.
   - "Humble's page didn't provide a download link for this file.": the click on Humble's button gave no link. Retry. If it repeats for every file, Humble's page may have changed.
   - "Humble doesn't list a file name for this format.": Humble's listing lacks a name for this file, so HumbleDown can't match it. Untick that format.
   - "The file differs from Humble's listing and failed its own check": the file was damaged. HumbleDown deleted it. Retry.
   - "Couldn't open this bundle's page on Humble to get a fresh link.": see the Waiting entries below.
   - "Refused a download from an unexpected address.": HumbleDown only downloads from Humble's download server, and the link pointed elsewhere. Please file an issue.

Still stuck: open an issue with the message, the file's format and what kind of bundle it was. Leave out download links.

### A file shows Downloaded, see note
Why it happens: the file was downloaded in full and kept, but its size or MD5 differs from what Humble's listing says. Humble's listing is out of date for some re-uploaded files. One comic was about 460 MB against a listed 83 MB.

Try this:

1. Click the **Note** button beside the progress line, or hover over the file's status, to read the note. It says "Complete and intact, but differs from Humble's listing", followed by what differs (size, MD5, or both).
2. For an EPUB, CBZ or ZIP, "intact" means it passed a full archive test. For a PDF, it means it starts like a PDF.
3. If the note says "this kind of file can't be checked", HumbleDown couldn't test it. Open the file to see whether it is fine.

Still stuck: if a kept file won't open, please file an issue with the format and the note.

### Files say "Waiting until you're back in the download list."
Why it happens: a file needs a fresh link from its bundle's page on Humble, and HumbleDown won't take over the browser while you are using it at steps 1 or 2.

Try this:

1. Click **Back to Download** in the bar above the page. If you loaded a second bundle, you are already back and nothing more is needed.
2. Wait a moment. HumbleDown opens the bundle's page itself and collects the links.

Still stuck: open an issue and say which steps you took.

### Files say "Sign in to Humble again to continue."
Why it happens: Humble's page asked for sign-in while HumbleDown was collecting links, so your login on Humble has ended.

Try this:

1. Sign in on Humble's page when it appears in the HumbleDown window.
2. Click **Back to Download** if it is shown. If no bundle is loaded, open the bundle and click **Load This Bundle**.
3. Wait for the waiting files to start. (This recovery hasn't been tried on a real expired sign-in yet.)

Still stuck: open an issue.

### Files say "Humble's page didn't show this bundle's formats. Open the bundle again to continue."
Why it happens: HumbleDown waited for the bundle's page to show its format buttons, and they didn't appear in time.

Try this:

1. Click **Choose Bundle**.
2. Open that bundle in your library and wait for its formats to appear.
3. Click **Load This Bundle**.

Still stuck: open an issue with the kind of bundle.

### HumbleDown has no permission to save into the folder
Why it happens: macOS gave HumbleDown access to the folder you chose, and that access has gone, for example if the folder was moved or removed. The alert reads "HumbleDown no longer has permission to save into “folder name”. Choose the folder again with File ▸ Change Download Folder…"

Try this:

1. Click **OK**.
2. Choose File ▸ **Change Download Folder…**.
3. Choose the folder and click **Save Downloads Here**.
4. Start the download again.

Still stuck: choose a different folder, such as a new one in your Documents folder, and open an issue if that fails too. If the alert says "Could not create the folder for this bundle:", the reason after it comes from macOS; check that the chosen folder is writable and that the disk isn't full.

### "Every ticked file is already in the queue or downloaded."
Why it happens: every file you ticked is already queued or finished, so there was nothing new to add. HumbleDown skips duplicates.

Try this:

1. Click **Downloads** in the sidebar to see them.
2. To fetch a file again, remove it first: right-click the finished row and choose **Remove from List**, or click **Clear Finished**, then add it again. HumbleDown won't overwrite the first copy; the new one gets a number in its name.

Still stuck: open an issue.

### Sign Out of Humble is unavailable
Why it happens: signing out would break files still downloading, so File ▸ **Sign Out of Humble** is off while the queue is busy.

Try this:

1. Click **Stop All** in the bottom bar, or wait until the queue finishes.
2. Choose File ▸ **Sign Out of Humble** again.

### My queue is gone after I quit
Why it happens: HumbleDown doesn't save the queue when you quit. Files already downloaded stay in your folder.

Try this:

1. Open the bundle again with **Load This Bundle**.
2. Click **Download N Files**. Products whose files already exist get a numbered copy, so untick products you already have.

### The app icon is blank after building
Why it happens: macOS keeps an icon cache and may show a blank icon for a freshly built app.

Try this:

1. Quit HumbleDown and open it again.
2. If you build it yourself, register the built app again with `/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f`, followed by the app's path. You should see: the icon after you open HumbleDown again.

Still stuck: open an issue with your macOS version.

## Where to file an issue

Open an issue on the repository. Include what kind of bundle it was, what the progress line and the **Failed** or **Note** list said, and your macOS version. Leave out account details and download links.
