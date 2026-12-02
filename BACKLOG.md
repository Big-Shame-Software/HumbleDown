# HumbleDown backlog

Format statusque-backlog/1. Every known idea, task, bug and open question, one entry each. No ranking here. Sources: the 2026-11-28 code and compliance audit, docs/AUTHENTICATED-DOWNLOAD-INVESTIGATION.md, and the bss-release checklist.

## [bug] dl-first-only: Download Selected downloads only the first format of the first product {status: done, severity: major, area: downloads, opened: 2026-11-28, closed: 2026-11-28}
beginAutomatedDownloads takes plan.first and formats[0]; everything else selected is skipped without telling the user. Needs a queue over every selected variant, a limit on how many run at once, and a result for each item.
Source: Sources/HumbleApp/HumbleSession.swift:98

## [bug] dl-wrong-format: Link resolver can fall back to a different format {status: done, severity: major, area: downloads, opened: 2026-11-28, closed: 2026-11-28}
`urls.find(...) || urls[0]` returns any link when the wanted extension is missing, so a PDF can arrive when EPUB was chosen. Require a matching extension.
Source: Sources/HumbleApp/HumbleSession.swift:121

## [bug] dl-wrong-card: Link resolver can pick another product's button {status: done, severity: major, area: downloads, opened: 2026-11-28, closed: 2026-11-28}
It finds a div whose text equals the title, then walks up to 12 parents looking for any matching button, so it can reach a neighbouring card. Stops at the first button without signed data instead of trying further.
Source: Sources/HumbleApp/HumbleSession.swift:103-126

## [bug] filename-sanitize: Filenames are percent-encoded and only lightly cleaned {status: open, severity: minor, area: downloads, opened: 2026-11-28}
Names come from the URL path undecoded (%20). Sanitizer.filename does not drop control characters or leading dots or cap the length.
Source: Sources/HumbleApp/HumbleSession.swift:122, 324

## [bug] name-collision: Unique-name check races once downloads run in parallel {status: done, severity: minor, area: downloads, opened: 2026-11-28, closed: 2026-12-02}
Fixed: name choice and move run on the main actor with no suspension between them (D-0009).
exists-then-move can collide when two downloads share a name.
Source: Sources/HumbleApp/HumbleSession.swift:195-201

## [question] error-url-leak: Can error messages contain a signed link? {status: done, area: privacy, opened: 2026-11-28, closed: 2026-12-02}
Answered: transfer errors go through Sanitizer.error, which removes URLs, before status or log.
error.localizedDescription is shown in the status line and log. Unconfirmed whether URLSession errors ever include the full URL; redact to be safe.
Source: Sources/HumbleApp/HumbleSession.swift:205

## [task] queue-sections: Queued, Completed and Failed lists are placeholders {status: done, area: app, opened: 2026-11-28, closed: 2026-12-02}
Done: replaced by the Status column and the Downloads list (D-0011, D-0012).
They always show nothing. Depends on dl-first-only.
Source: Sources/HumbleApp/AppModel.swift:32

## [task] concurrent-setting: Concurrent downloads setting is not used {status: done, area: app, opened: 2026-11-28, closed: 2026-12-02}
Done: Settings ▸ General ▸ Downloads at once drives the queue (D-0009).
Source: Sources/HumbleApp/SettingsView.swift:11

## [idea] remember-folder: Remember the download folder with a security-scoped bookmark {status: done, area: app, opened: 2026-11-28, closed: 2026-12-02}
Done: security-scoped bookmark (D-0011).
Source: Sources/HumbleApp/HumbleSession.swift:68

## [task] async-js: Move evaluateJavaScript callbacks to the async API {status: done, area: concurrency, opened: 2026-11-28, closed: 2026-12-02}
Done: link requests and page reads use callAsyncJavaScript; only the Debug Test Small EPUB tool still uses a callback.
The completion-handler and Task.detached pattern builds but is fragile under Swift 6.
Source: Sources/HumbleApp/HumbleSession.swift:78-89, 129, 165

## [task] tests-core: Add parser and selection tests {status: done, area: tests, opened: 2026-11-28, closed: 2026-12-02}
Done: 76 tests (parser, selection rules, queue, sample bundle).
Only one test exists. Cover the other three profiles, empty or garbled pages, HTML entities, duplicate titles, size parsing, Sanitizer, and a cleaned-up sample page.
Source: Tests/HumbleCoreTests/ParserTests.swift

## [task] build-system: Pick one build system as the source of truth {status: open, area: build, opened: 2026-11-28}
See DECISIONS.md D-0003.
Source: Package.swift, project.yml

## [task] live-d3-d5: Live gates D3 to D5 are not done {status: done, closed: 2026-11-28, area: downloads, opened: 2026-11-28}
Observe a native bulk download, then fetch three files with separate failure handling, then the same through Download Selected. Done differently: Download Selected fetched 18 of 19 EPUBs live, then the 19th (D-0006, D-0007).
Source: docs/AUTHENTICATED-DOWNLOAD-INVESTIGATION.md

## [task] gadgets-menus: Decide on Help menus (Gadgets feedback) {status: done, area: app, opened: 2026-11-28, closed: 2026-12-02}
Done: Help ▸ Report an Issue… via vendored Gadgets (D-0015).
HumbleDown is not listed in GADGETS-ADOPTION.json yet.
Source: feedback-menus skill

## [task] user-docs: Write user docs (Quick Start, Limitations, Build) {status: done, area: docs, opened: 2026-11-28, closed: 2026-12-02}
Done: README, Quick Start, guides, Reference, Troubleshooting, Limitations, Build, screenshots.
Do this after downloads work. Limitations must name the dependence on Humble's page internals (D-0002).
Source: bss-docs skill

## [task] rel-identity: Identity settings are the BSS ones {status: done, area: Release, tags: release, opened: 2026-11-28, closed: 2026-11-28}
Bundle IDs io.github.big-shame-software.<App>, empty DEVELOPMENT_TEAM, ad hoc signing, N©! copyright line, Unlicense LICENSE. Not copied from a private project.
Source: bss-release SKILL.md §A

## [task] rel-repo: Repo uses the bot identity and pre-push hook {status: done, area: Release, tags: release, opened: 2026-11-28, closed: 2026-11-28}
Repo-local user.name, user.email, commit.gpgsign=false; bss-check.sh --install-hook done.
Source: bss-release SKILL.md §A

## [task] rel-sanitize: Source, fixtures, comments and sample data sanitized {status: done, area: Release, tags: release, opened: 2026-11-28, closed: 2026-12-02}
Checked 2026-12-02: no purchase titles, ids, names or home paths in tracked or new files; sample data only.
No personal names, paths, real data or private notes (Spikes/, notes, PROJECT_STATUS). Sample data only.
Source: bss-release SKILL.md §B.2

## [task] rel-backlog: Backlog is clear for release {status: done, area: Release, tags: release, opened: 2026-11-28, closed: 2026-12-02}
Checked 2026-12-02: no open blocker or major bug; open minor items are filename-sanitize and build-system.
No open blocker or major bug; every UNVERIFIED item verified, failed, or open with a reason; no untracked or stale code markers; private backlog and .statusque are not in the repo.
Source: StatusQué docs/BACKLOG-FORMAT.md

## [task] rel-brand: Brand checklist passed {status: done, area: Release, tags: release, opened: 2026-11-28, closed: 2026-12-02}
Icon (light, dark, tinted), About window, empty state, README with N©! footer (D-0014).
Shelf confirmed and registered, icon, About window with the N©! line, empty states, bss-brand §12.
Source: bss-brand

## [task] rel-version: Version bumped and changelog written {status: done, area: Release, tags: release, opened: 2026-11-28, closed: 2026-12-02}
0.1.0 (build 1); CHANGELOG [0.1.0] - 2026-12-02.
MARKETING_VERSION and build number, CHANGELOG.md entry, no Unreleased section left behind.
Source: bss-version

## [task] rel-tests: Tests pass in Debug {status: done, area: Release, tags: release, opened: 2026-11-28, closed: 2026-12-02}
76 tests pass in Debug (swift test and xcodebuild test), 2026-12-02.
All unit tests green, no new warnings.
Source: bss-release SKILL.md §B.5

## [task] rel-build: Release build from a neutral path {status: done, area: Release, tags: release, opened: 2026-11-28, closed: 2026-12-02}
Built 2026-12-02 under /Users/Shared/bss-release, Release, ad hoc, coverage off; bss-check --app clean (no identity strings, no team).
Built under /Users/Shared/bss-release, ad hoc signed, coverage off; bss-check.sh --app on the .app is clean (no username in the binary).
Source: bss-release SKILL.md §B.5

## [task] rel-screens: Screenshots taken with shot.sh {status: done, area: Release, tags: release, opened: 2026-11-28, closed: 2026-12-02}
Taken 2026-12-02 with Scripts/screenshots/take-screenshots.sh (window only, sample data, profile stripped); D-0016.
Window only, sample data, ICC profile stripped from all art.
Source: bss-release SKILL.md §B.6

## [task] rel-readme: README written in the standard order {status: done, area: Release, tags: release, opened: 2026-11-28, closed: 2026-12-02}
Standard order; barker-check passes with no blocking findings; no [TODO: confirm] left.
Source only, requirements, what it doesn't do yet, how to help (issues only), credits and AI disclosure, versioning line, N©! footer. No invented facts; no [TODO: confirm] left.
Source: bss-release SKILL.md §B.7

## [task] rel-commit: One bot commit in UTC {status: done, area: Release, tags: release, opened: 2026-11-28, closed: 2026-12-02}
Bot commit in UTC for 0.1.0, 2026-12-02; lightweight tag v0.1.0.
TZ=UTC git commit. Lightweight tag vX.Y.Z only.
Source: bss-release SKILL.md §B.8

## [task] rel-gate: bss-check.sh --push is clean {status: done, area: Release, tags: release, opened: 2026-11-28, closed: 2026-12-02}
bss-check.sh clean on the repo and the built app, 2026-12-02; the pre-push hook runs it with --push.
The identity gate passes with no findings (source, settings, git, built app).
Source: bss-release SKILL.md §B.9

## [task] rel-push: Owner approved the push; gh user is big-shame-bot {status: done, area: Release, tags: release, opened: 2026-11-28, closed: 2026-12-02}
Owner asked to push, 2026-12-02; gh user is big-shame-bot.
Public action: ask first.
Source: bss-release SKILL.md §B.10

## [task] rel-org: Org profile updated if the app list changed {status: done, area: Release, tags: release, opened: 2026-11-28, closed: 2026-12-02}
HumbleDown added to the org profile (Big-Shame-Software/.github, commit 13ce0c0), gated and pushed 2026-12-02.
BigShame/org-profile, gated too.
Source: bss-release SKILL.md §B.11
