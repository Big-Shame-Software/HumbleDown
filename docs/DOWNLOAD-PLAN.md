# Plan: make HumbleDown download a whole bundle

Status: Approved 2026-11-28. Step 0 done: option B chosen (see "Step 0 result").

## The goal

Downloading a Humble bundle should take four steps:

1. Sign in.
2. Pick a bundle from a list.
3. Check the formats.
4. Press **Download**.

Every chosen file then lands in one folder, already checked, with progress shown and failures listed. Running it again skips files that are already there.

## Why it doesn't work today

- **The product list comes from page text.** The parser guesses products from lines of visible text ("title, format, size"). It has no stable IDs, exact sizes or checksums, and it breaks if Humble adds a line to a card.
- **Each download link is looked up by title text.** It searches for a title, then walks up the page to a button, then into React's internal data. That can pick the wrong card or the wrong format, and it only runs for the first item.
- **There's no queue.** There's one transfer at a time, with no progress, no cancel, no retry and no record of what finished.
- **Signed links expire.** They're only good for a short time, so a long bundle download needs fresh links part-way through. Nothing handles that.

## The approach

Use one structured data source per bundle, read from inside the signed-in browser, and build a real download queue on top of it.

### Data source (decided by a live test, step 0)

- **A: Humble's order JSON (preferred).** Humble's own pages and several open-source downloaders use `GET /api/v1/order/<key>?all_tirage=true`. The bundle page URL carries `<key>`. It returns each product with its formats, exact byte sizes, MD5/SHA1 checksums and signed web links. `GET /api/v1/user/order` lists the account's bundle keys.
  - The app would call these with `fetch` from inside the signed-in web view. That is the page's own origin and cookies, so nothing is copied out.
  - **This is from memory of how Humble worked, not checked against today's site.** Step 0 confirms it.
- **B: fallback, the page's React data, read all at once.** The signed links we already proved in D1 and D2 come from the same entitlement data. Instead of searching by title for each click, read every product's entitlement object in one pass when the bundle loads. Use its IDs and links directly, with no text matching.

Both give the same model: product ID, title, format, exact size, checksum if present, and a signed link with the time it was fetched.

## Step 0 result (2026-11-28)

- **Option A is gone.** `/api/v1/user/order` returns 404 HTML. The library is now a Next.js app at `/home/library/<id>`, with no `?key=` and no JSON API visible to the page. Its data arrives as server-rendered components, not as JSON.
- **Option B has everything A would have had.** Every product card's React props hold an `entitlement` object, 10 fiber levels above its format button. On the test bundle there were 34 distinct entitlements (one per product) behind 55 format buttons (one per format), matching the product and format counts. Each entitlement has:
  - `id`, `title`, `type`, `expired`, `unavailableAfter`;
  - `downloads[]`, each with a `platform` and a `downloadStruct[]`;
  - in each `downloadStruct[]` entry: `id`, `name` (the format), `fileSize` (exact bytes), `size` (label), `md5`, `sha1` (null here), `timestamp`, and `url.web` (signed link) / `url.bittorrent`.
- **Decision:** use B. When a bundle loads, read every distinct entitlement in one pass and build the inventory from it, not from page text. To refresh expired links, reload the bundle page in the retained web view and read again.
- **Still to confirm:** whether long bundles render every card at once (this one did), and how long a signed link lasts.

## Steps

| # | Step | Who | Done when |
|---|---|---|---|
| 0 | **Live test.** Add a Debug-only "Inspect order data" button that fetches the order JSON for the open bundle. It records only its shape (field names, counts, link host), never links or values. You run it once while signed in. | Lead builds; you run it | We know whether A works. If it doesn't, B. One decision. |
| 1 | **Structured inventory.** Add `EntitlementParser` to HumbleCore: the entitlement JSON read from the page becomes `BundleInventory`. Add `machineName`, exact `bytes`, `md5`, `sha1` and `signedURL` + `fetchedAt` to `DownloadVariant`. Keep the text parser for the CLI. Tests use a made-up fixture, never real data. | Haiku, from a full spec | Parser tests cover formats, sizes, checksums, missing fields and unknown formats. |
| 2 | **Bundle picker.** Once signed in, show your bundles as a native list, read from the `/home/library` page's bundle links. Picking one loads it. The browser is only for signing in. | Haiku view, lead wiring | You never have to navigate Humble's site to load a bundle. |
| 3 | **Download queue.** A `DownloadQueue` actor in HumbleCore with a swappable transport so it can be tested without the network. Details below. | Sonnet or lead (concurrency, data integrity) | Tests with a fake transport cover success, a bad checksum, an expired link then refresh, cancel, skipping an existing file, and name collisions. |
| 4 | **UI.** A Download button shows the totals. Each row shows its state and progress. The Queued, Completed and Failed lists are real. The window title or Dock shows overall progress. The diagnostics buttons move to a Debug menu. | Haiku views, lead review | The whole flow works from one window. |
| 5 | **Live checks.** (1) Download a whole small bundle. (2) Quit halfway, relaunch, and confirm it resumes by skipping verified files. (3) Leave the bundle open past link expiry, then download, and confirm it refreshes. (4) Confirm every MD5 matches. | You and lead | All four pass. They replace gates D3 to D5. |
| 6 | **Docs.** README (Barker), user guide, Limitations, CHANGELOG, DECISIONS. | Sonnet, after the code is accepted | barker-check and bss-check are clean. |

### The download queue (step 3)

- **Concurrency:** up to the **Concurrent downloads** setting (default 3) runs at once. `URLSession` download tasks write to disk, never into memory.
- **Progress:** each item has a state: queued, downloading (bytes so far), verifying, done, skipped, or failed (with the reason). Progress comes from a `URLSession` delegate. There's per-item and overall cancel.
- **Checking each file:**
  - The HTTP status must be 200 and the response must not be HTML.
  - The byte count must match the exact size.
  - The MD5 must match when Humble provides one. It's hashed in chunks so memory stays flat.
  - The file must match the chosen format, with no fallback to another one.
- **Expired links:** on a 403 or 410, or when a link is older than a set age, fetch fresh links once and retry. Retry other failures twice, with a pause between tries.
- **Files on disk:**
  - Layout: `<folder>/<Bundle>/<Product>/<file>`.
  - Names are decoded and cleaned: no control characters, no leading dot, length capped.
  - Unique names are reserved inside the actor, so parallel downloads can't collide.
  - Downloads go to a temporary name and are moved into place when finished.
  - An existing file whose size and MD5 match is skipped. One that doesn't match is kept, and the new file gets a number added.
- **Folder:** remembered between launches with a security-scoped bookmark.
- **Privacy:** signed links stay in memory only. Error messages have URLs removed before they are shown or logged.

## Decisions for you

1. **Humble's order JSON:** may the app use it? It is undocumented and called from inside the signed-in page (option A). The fallback is option B.
2. **Folder layout:** `<Bundle>/<Product>/<file>`, or everything flat in one folder?
3. **Scope:** one bundle at a time for now, with "download my whole library" later. Or should the whole library be in scope?

## Not in this plan

- Browser games, Steam keys and other key-only items. Rows with no file are shown and skipped.
- The Humble "bulk download" feature (`/api/library/bulk-download`). It isn't needed if the order JSON works.
- Brand work (icon, About window, shelf). It's tracked in BACKLOG.md and done separately.
