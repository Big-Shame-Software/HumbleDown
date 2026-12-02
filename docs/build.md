---
title: Build
verified_version: 0.1.0
verified_commit: 1ceff83
macos: "27"
status: draft
---

# Build

How to build HumbleDown 0.1.0 (unreleased) from source and run its tests. No prebuilt binaries are published, so this is the only way to get the app.

## Requirements

- macOS 27 or later (the deployment target is 27.0).
- Xcode 27. HumbleDown is built with Xcode 27.2.
- [XcodeGen](https://github.com/yonaskolb/XcodeGen), which generates `HumbleDown.xcodeproj` from `project.yml`.
- Apple silicon. It has been built and tested only there.
- No Apple developer account. The app is signed ad hoc, and `DEVELOPMENT_TEAM` is empty.

## Build the app

1. Generate the Xcode project from `project.yml`.

   ```bash
   xcodegen generate
   ```

   You should see: `HumbleDown.xcodeproj` in the repository folder.

2. Open it in Xcode.

   ```bash
   open HumbleDown.xcodeproj
   ```

   You should see: Xcode with the **HumbleDown** project.

3. Choose the **HumbleDown** scheme, then choose Product ▸ **Run**.

   You should see: the HumbleDown window, with **Sign In** highlighted in the step bar.

To find the built app, choose Product ▸ **Show Build Folder in Finder** in Xcode.

**Note.** `project.yml` is the source of truth for the app. After you edit it, run `xcodegen generate` again. The Debug configuration adds a **Debug** menu and a **Diagnostics** window for developers. The Release configuration doesn't have them.

## What the app is allowed to do

The app runs in the macOS sandbox, with these entitlements: the app sandbox, outgoing network connections, read and write access to folders you choose, and app-scoped bookmarks (to remember the download folder). It runs `/usr/bin/unzip` to test EPUB, CBZ and ZIP files.

## Build and test with SwiftPM

SwiftPM builds the core library (`HumbleCore`), the `humble-inventory` command-line tool and the tests. Package tools version 6.4 is set in `Package.swift`.

```bash
swift build
```

```bash
swift test
```

The test target has 73 unit tests. A passing run reports no failures. The Xcode project also runs them: the **HumbleDown** scheme's test action uses the same test target.

## The humble-inventory tool

`humble-inventory` turns a saved Humble bundle page (an HTML file) into JSON. It is a developer tool and is not part of the app.

```bash
swift run humble-inventory "saved-bundle-page.html" > bundle-inventory.json
```

A saved page contains no download links, so the tool can't download anything.

## Development notes

The `docs/development` folder holds developer notes:

- [Download plan](development/DOWNLOAD-PLAN.md)
- [Authenticated download investigation](development/AUTHENTICATED-DOWNLOAD-INVESTIGATION.md)
- [Humble HTML investigation](development/HUMBLE-HTML-INVESTIGATION.md)

They are working notes, not user documentation, and may not match what 0.1.0 does. `DECISIONS.md` at the repository root records the decisions behind the design.

## If the icon looks blank

macOS caches icons. Quit and reopen HumbleDown. If it is still blank, register the built app again, replacing the path with your build's:

```bash
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f path/to/HumbleDown.app
```

## Contributing

Open an issue. The repository doesn't take pull requests: it accepts commits only from its own bot, with UTC time stamps, and outside commits would break that and need public-domain dedications. See [Limitations](limitations.md) for what is known to be missing.

No prebuilt binaries are published.
