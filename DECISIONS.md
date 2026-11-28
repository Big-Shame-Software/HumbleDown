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
Status: Implemented (prototype; recorded after the fact)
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
