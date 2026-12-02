# Decisions

Decisions that matter later for HumbleDown. Newest last. Numbers are never reused.

## D-0001 — Big Shame identity settings
Date: 2026-11-28
Status: Implemented
Approval: User-approved
Made by: lead (Claude Opus 5.5)

**Decision:** Bundle IDs `io.github.big-shame-software.HumbleDown`, `.HumbleDown.Core` (framework) and `.HumbleDownTests`; empty `DEVELOPMENT_TEAM`; ad hoc signing (`CODE_SIGN_IDENTITY "-"`); the N©! copyright line; Unlicense; version 0.1.0, build 1. They replace the `com.bigshamesoftware.*` IDs the prototype started with.
**Why:** Required by the Big Shame identity rules, and bundle IDs must be right before the first push, because changing them later resets users' settings.
**Alternatives:** None; the rules fix these values.
**Consequences:** The sandbox container and the saved Humble login from earlier prototype builds belong to the old bundle ID. The first build with the new ID starts signed out.
**Verified:** `xcodegen generate`, Debug build and tests, and `bss-check.sh` on the repo (2026-11-28).

## D-0002 — Read download links from the live, signed-in page
Date: 2026-11-28
Status: Superseded by D-0005 and D-0006
Approval: Agent-selected, not user-approved
Made by: earlier prototype work (another coding tool); recorded by lead

**Decision:** The app signs in through a WKWebView kept for the whole session and reads each format's short-lived signed `cdn.humble.com` link from the page's React component data with injected JavaScript. Files are fetched with `URLSession`, cookies off, only from `https://cdn.humble.com`.
**Why:** Saved pages contain no download links. The signed link carries its own authorization, so no cookies or passwords need copying out of the browser.
**Alternatives:** Saved-page import only (no downloads); rebuilding Humble's bulk-download request (not observed live yet); WebKit's own downloads (only for page-started downloads).
**Consequences:** Depends on undocumented page internals (`__reactFiber…`, `entitlement.signedUrls`), which will break when Humble changes its site. This must go on the Limitations page. Not a private Apple API.
**Verified:** One EPUB downloaded and checked (milestone D2 in docs). Multi-file download is not verified.

## D-0003 — Two build entry points for now
Date: 2026-11-28
Status: Proposed
Approval: Agent-selected, not user-approved
Made by: lead (Claude Opus 5.5)

**Decision:** Keep both `Package.swift` (core library, CLI, tests) and the XcodeGen `project.yml` (the sandboxed app) for now. `project.yml` is the source of truth for the app; regenerate the project with `xcodegen generate` after editing it.
**Why:** The prototype uses both; picking one is a separate change.
**Alternatives:** XcodeGen only; SwiftPM only (no sandbox or entitlements for the app).
**Consequences:** Swift settings can drift between the two (Package.swift tools 6.4, project.yml Swift 6.0).
**Verified:** Both build and test (2026-11-28).

## D-0004 — Download plan and live test of Humble's order data
Date: 2026-11-28
Status: Implemented (step 0 done; see D-0005)
Approval: User-approved (plan in docs/DOWNLOAD-PLAN.md)
Made by: lead (Claude Opus 5.5)

**Decision:** Follow docs/DOWNLOAD-PLAN.md: build the inventory from structured data and add a tested download queue. Step 0 adds a Debug-only button that fetches `/api/v1/user/order` and `/api/v1/order/<key>?all_tirage=true` from inside the signed-in web view (isolated content world) and saves only the response shape to the app's Caches folder.
**Why:** Text scraping and per-click title matching can't download a whole bundle reliably.
**Alternatives:** Option B, reading every product's React entitlement data in one pass; fixing the current per-click lookup.
**Consequences:** Option A relies on an undocumented Humble endpoint. Folder layout (`<Bundle>/<Product>/<file>`) and one-bundle scope are the plan's defaults; the owner has not chosen between them and the alternatives yet.
**Verified:** Debug build and tests pass with the button (2026-11-28). The live result is pending.

## D-0005 — Build the inventory from the page's entitlement data (option B)
Date: 2026-11-28
Status: Implemented (inventory); link part superseded by D-0006
Approval: User-approved (works, 2026-11-29)
Made by: lead (Claude Opus 5.5)

**Decision:** Read every distinct `entitlement` object from the bundle page's React props in one pass and build the inventory from it: product IDs, titles, formats, exact byte sizes, MD5s and signed web links. Stop parsing visible text for the app (the text parser stays for the CLI). Refresh expired links by reloading the page and reading again.
**Why:** The step 0 live test found Humble's old order API returns 404, and the new Next.js library exposes no JSON API to the page. The entitlement data has everything the order API had.
**Alternatives:** Parsing Next.js server-component payloads (undocumented, harder); text scraping (no IDs, sizes or checksums).
**Consequences:** Depends on React internals (`__reactFiber…`, `memoizedProps.entitlement`) and Humble's prop names; must go on the Limitations page. Signed links are held only in memory.
**Verified:** Live shape report on one bundle (2026-11-28): 34 entitlements, 55 formats, fields as listed in docs/DOWNLOAD-PLAN.md. No download from this data yet. Works in use: Load This Bundle read 34 products and 55 files live, with sizes and MD5s, 2026-11-28 and 2026-11-29.

## D-0006 — Get each link by clicking Humble's own format button
Date: 2026-11-28
Status: Implemented
Approval: User-approved (works, 2026-11-29)
Made by: lead (Claude Opus 5.5)

**Decision:** For each selected file, run Humble's own format button click in the retained page, catch the signed `cdn.humble.com` link the page opens with `window.open` (WKUIDelegate `createWebViewWith`, no second window), match it to the file by Humble's file name, and download it natively. `javaScriptCanOpenWindowsAutomatically` is on so automated clicks may open the link. Late links are kept by file name; one retry after a 30-second timeout.
**Why:** Live tests showed `entitlement.url.web` holds only a bare file name, and signed links exist in `entitlement.signedUrls` only after a click. A click sends a server action, then opens the signed link in a new window, which WebKit dropped without a UI delegate.
**Alternatives:** Calling Humble's server action directly (undocumented); clicking every button, reloading and reading `signedUrls` (slower, depends on server caching).
**Consequences:** Depends on Humble's button text starting with the format name and on its React props (`entitlement.id`). Downloads run one at a time.
**Verified:** Live, 2026-11-28: 18 of 19 EPUBs downloaded with exact size and MD5. Whole-bundle run 2026-11-29: 34 files fetched this way.

## D-0007 — Keep files whose MD5 differs from Humble's listing when the size matches
Date: 2026-11-28
Status: Implemented; extended by D-0010
Approval: User-approved (works, 2026-11-29)
Made by: lead (Claude Opus 5.5)

**Decision:** If a file's exact size matches Humble's listing but its MD5 does not, keep it and report it in the log and the final status, rather than discarding it.
**Why:** Two files failed the MD5 check twice each. Both are served from a different CDN path than the rest. The one examined is an intact EPUB (`unzip -t` passes, correct mimetype), so Humble's listed MD5 looks out of date.
**Alternatives:** Discard and fail (loses good files); ignore MD5 entirely (loses a real check).
**Consequences:** A file corrupted without changing its size would be kept, but flagged.
**Verified:** Build and tests only. Kept files that pass an archive test in the 2026-11-29 runs.

## D-0008 — Best Quality profile with editable format rules
Date: 2026-11-28
Status: Implemented
Approval: User-approved (works, 2026-11-29)
Made by: lead (Claude Opus 5.5); engine and tests by implementation-engineer (Haiku)

**Decision:** A new default profile, Best Quality, picks one file per product: the first format on the content type's preference list, then a file labelled HQ, then the larger file. The lists live in `FormatRules` (HumbleCore), are saved in UserDefaults, and can be reordered in Settings ▸ Formats. Defaults: comics CBZ › CBR › PDF › EPUB; books EPUB › PDF › MOBI; audio FLAC › ALAC › WAV › M4B › MP3; video MP4.
**Why:** The owner wants bulk downloads of the best format by rule (CBZ over PDF for comics, EPUB over PDF for text).
**Alternatives:** Keep Archival (two files per book) as the default; fixed rules with no setting.
**Consequences:** The content type comes from the formats a product offers. A profile or rule change re-applies selections and resets manual ticks.
**Verified:** 37 unit tests (15 for the engine) and Debug build, 2026-11-28. Works in use: whole-bundle Best Quality run on 2026-11-29 picked one file per product (34 of 34 ticked).

## D-0009 — Parallel transfers, sequential links
Date: 2026-11-28
Status: Implemented
Approval: User-approved (works, 2026-11-29)
Made by: lead (Claude Opus 5.5)

**Decision:** Links are fetched one at a time (one pending button click), and transfers run in a task group up to the Downloads at once setting (default 3, maximum 8). A 401/403/410 from the CDN marks the link as expired, and the file gets one fresh link at the end of the run. Transfers use an ephemeral URLSession with no cache and no cookies.
**Why:** Matching a caught link to its file needs one pending click at a time; transfers are where the time goes.
**Alternatives:** Fully sequential (slow); parallel clicks (links could not be matched reliably).
**Consequences:** Unique file names stay race-free because name choice and move run on the main actor with no suspension between them.
**Verified:** Build, tests and an independent review, 2026-11-28. Not live yet. Works in use: 34 files, 10 GB, 3 at a time in about 2 minutes, 2026-11-29.

## D-0010 — Check the file itself when Humble's listing disagrees
Date: 2026-11-29
Status: Implemented
Approval: User-approved (works, 2026-11-29)
Made by: lead (Claude Opus 5.5)

**Decision:** A download shorter or longer than the server's Content-Length is incomplete and gets one retry with a fresh link. A complete download whose size or MD5 differs from Humble's listing is checked on its own: EPUB, CBZ and ZIP must pass `unzip -t`, and a PDF must start with `%PDF-`. Files that pass are kept and listed as warnings; files that fail are deleted and listed as failures. Every failure and warning appears in a list on the table screen.
**Why:** In a whole-bundle run (34 files, 10 GB), 3 files differed from Humble's MD5 and 2 CBZs from its listed size. The same files differ on every run, and the ones examined are intact, so Humble's listing is out of date for some re-uploaded files.
**Alternatives:** Fail every mismatch (loses good files); trust the transfer alone (no check of the content).
**Consequences:** A damaged file in another format (for example audio) whose listing also differs is kept with a "file not checked" warning. Runs `/usr/bin/unzip` from the sandboxed app; if that can't start, the file is kept as "not checked".
**Verified:** Build and 37 tests, 2026-11-29. Works in use: the 4 problem CBZs downloaded, passed unzip -t and were kept with warnings, 2026-11-29.

## D-0011 — Guided three-step window and release menus
Date: 2026-12-01
Status: Implemented
Approval: User-approved (works, 2026-12-01)
Made by: lead (Claude Opus 5.5)

**Decision:** One window that follows the flow Sign In › Open a Bundle › Download. Steps 1 and 2 show the Humble site under a one-line instruction and step indicator; Load This Bundle is enabled only on a bundle page (the page URL is watched, because Humble's library changes pages without a navigation). Step 3 shows the products with a per-row status column, the inspector, and a bottom bar with the summary, the remembered download folder, progress, issues and Download/Stop. Menus: File (Choose Bundle ⌘O, Load This Bundle ⌘L, Download Ticked Files ⌘D, Stop Downloads ⌘., Change Download Folder…, Show Downloads in Finder, Sign Out of Humble), Bundle (how formats are chosen, PDF backup copy, Tick/Untick All), View (filters ⌘1–⌘5). Diagnostics move to a Debug menu and window that exist only in Debug builds. The download folder is remembered with a security-scoped bookmark (new entitlement `com.apple.security.files.bookmarks.app-scope`). Products the user edits by hand keep their choices when the profile or rules change.
**Why:** The prototype exposed debug controls (Destination…, Test Small EPUB, Clear Log, raw session state) and empty Queued/Completed/Failed lists, and the folder had to be picked from the browser view.
**Alternatives:** A separate onboarding sheet; keeping the three-column window for every step.
**Consequences:** `WindowGroup` became a single `Window`. Sign Out removes Humble's website data from the app.
**Verified:** Build, 37 tests and an independent review (2026-12-01). Checked on screen by the owner, 2026-12-01 ("Looks good").

## D-0012 — Download queue across bundles, with links fetched up front
Date: 2026-12-01
Status: Implemented
Approval: User-approved (works, 2026-12-01)
Made by: lead (Claude Opus 5.5); queue model tests by implementation-engineer (Haiku)

**Decision:** One download queue for the whole run. Adding a bundle's ticked files fetches their signed links straight away, one at a time on that bundle's page, so the browser is free again in about a second per file and another bundle can be opened and added while files download. Transfers run up to the Downloads at once setting. Each file shows a progress bar (from its URLSession task, sampled twice a second), and the queue shows overall bytes, files, speed and time left. A file whose link expired goes back for a fresh link once; if its bundle isn't the page on screen, the queue opens that page, but only while the user isn't using the browser. Stop All, Retry Failed, per-file Stop and Retry, and Clear Finished. The queue's rules live in `DownloadQueueState` (HumbleCore, unit-tested); `Downloader` (app) drives it. Folder access is kept for every folder chosen during a run.
**Why:** The owner wants a real progress bar and queue. Fetching links up front frees the browser for the next bundle.
**Alternatives:** One bundle at a time (simpler, but the browser stays busy for the whole download); fetching each link just before its transfer (links stay fresher, browser stays busy).
**Consequences:** Links fetched early can expire before a long queue reaches them; the expired-link retry covers that. The queue is not saved between launches.
**Verified:** Build, 66 tests (29 for the queue model), Debug build (2026-12-01). Works in use: the owner ran a whole bundle through the queue and confirmed it, 2026-12-01.

## D-0013 — Keys are labelled, never revealed
Date: 2026-12-01
Status: Implemented
Approval: User-approved (works, 2026-12-01)
Made by: lead (Claude Opus 5.5); model fields and tests by implementation-engineer (Haiku)

**Decision:** Products carry Humble's `redeemable`, `type` and `expired` flags. Items with no files are listed under Keys and No Files, marked "Key on Humble" or "No files", can't be selected for download, and offer Open on Humble to Redeem, which only shows the bundle's page. Products with files and a key show a key icon. HumbleDown never clicks a key's button: the format-click script skips any button whose text or label mentions reveal, redeem, claim, gift, key, Steam or activate. The page harvest now also reads links and `role=button` elements so key-only cards are found.
**Why:** Revealing or redeeming a key on Humble can't be undone, and some keys are meant to be gifted.
**Alternatives:** Reveal and export keys (irreversible, and against the owner's interest by default); ignore key-only items (they silently vanish from the list).
**Consequences:** Keys must be redeemed on Humble's page by hand. Whether Humble's key cards expose their entitlement on a button or link is not yet confirmed live; Debug ▸ Inspect Order Data now reports entitlement kinds (type, redeemable, has files) to check.
**Verified:** Build, 73 tests and an independent review, 2026-12-01. Works in use: a key-only bundle tier showed as "Key on Humble" with Open on Humble to Redeem, and nothing was revealed (owner, 2026-12-01).

## D-0014 — Brand: Utilities, File Management shelf; bundle-box marquee icon
Date: 2026-12-01
Status: Implemented
Approval: User-approved (works, 2026-12-01)
Made by: lead (Claude Opus 5.5)

**Decision:** HumbleDown is filed on the shelf "Utilities, File Management" in the Library and Utilities family (owner confirmed 2026-12-01). The icon is a cardboard bundle box with a cobalt download arrow, inside a yellow marquee frame with lights, on a cobalt field; dark appearance on Plum Ink; tinted by the system. It is drawn by `Scripts/make-icon.swift` into an Icon Composer document (`Packaging/HumbleDown.icon`) compiled by actool. The same script draws the empty-state box and the README icon. The About window replaces the standard panel: icon with starburst, one-line description, "Filed under", the publisher mark and the N©! line, on the Library and Utilities surface.
**Why:** Brand guide §7 and §9; matches Ledger and Tess, the other marquee-frame apps in this family.
**Alternatives:** A marquee sign alone (says less about the app); AI concept art (concept only under the guide).
**Consequences:** At 16 pt the icon is a silhouette (box and arrow), as §7 asks.
**Verified:** Rendered at 512, 32 and 16 px and inspected; Debug build shows the icon in the bundle (2026-12-01). Works in use: the owner saw the icon and About window on screen, 2026-12-01 (a stale macOS icon cache needed `lsregister -f` once).

## D-0015 — Help ▸ Report an Issue… and a simulated sample bundle for screenshots
Date: 2026-12-01
Status: Implemented
Approval: User-approved (works, 2026-12-01)
Made by: lead (Claude Opus 5.5)

**Decision:** Vendor Big Shame Gadgets into `Packages/Gadgets` (fingerprint ac05df893915, refreshed only with `Scripts/update-gadgets.sh`) and add `FeedbackCommands(repository: "Big-Shame-Software/HumbleDown")`, giving Help ▸ Report an Issue…, which opens a new GitHub issue with the app and macOS versions filled in and sends nothing itself. Recorded as `want` in the Gadgets adoption file. Add `SampleBundle` (HumbleCore): an invented 11-product bundle (books, comics, audio, an HQ PDF, a key-only item) loaded from Debug ▸ Load Sample Bundle (Simulated). Its downloads are simulated in `Downloader` (progress at about 40 MB/s, one note, one failure, no network, no files or folders written), and the window labels it "Simulated sample: made-up titles, nothing is downloaded".
**Why:** The feedback-menus skill's standard hookup for a published Big Shame app. Screenshots must not show the owner's real purchases.
**Alternatives:** Linking Gadgets by path (the skill prefers vendoring); covering real titles in screenshots (error-prone).
**Consequences:** The issue link only works once the public repository exists. The sample is Debug-only; steps 1 and 2 still show Humble's own pages.
**Verified:** Debug and Release builds, 76 tests (3 for the sample), identity gate clean, 2026-12-01. Works in use: the owner loaded the sample bundle and checked it on screen, 2026-12-01. The Report an Issue link itself is unchecked until the public repository exists.

## D-0016 — Screenshots by Debug screenshot mode; layout fixes found in them
Date: 2026-12-02
Status: Implemented
Approval: User-approved (owner asked Claude to take the screenshots and gave the go-ahead for the sequence, 2026-12-02)
Made by: lead (Claude Opus 5.5)

**Decision:** Debug builds read `-ScreenshotState` and `-ScreenshotAppearance` launch arguments and open straight into each documented state (sign-in, step 2 header, product list, downloading, Downloads list, Settings ▸ Formats, About), using the simulated sample bundle and a private web store. `Scripts/screenshots/take-screenshots.sh` runs a separate copy with its own bundle ID and captures only that copy's window. The shots showed real layout bugs, fixed in the app: the step bar wrapped letter by letter when the middle column was narrow (now never wraps), the inspector took too much width (now 240–380 pt), the bottom bar's summary wrapped, a clipped note line in the Downloads list, and "Add N Files to Queue" truncated (now "Queue N Files").
**Why:** The owner revised the rule (2026-12-02): Claude may shoot and drive the screen after warning, app window only, never the desktop. Launch-argument states need no clicks.
**Alternatives:** The owner shooting by hand; driving the app with clicks (takes the screen).
**Consequences:** Re-shoot after UI changes with the script, after warning the owner.
**Verified:** 14 shots captured and inspected (no account details: sign-in page signed out with a private store; step 2 cropped above the web page), identity gate clean, Debug and Release builds, 76 tests.
