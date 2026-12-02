# Authenticated Download Investigation

## Status

D0 through D2 are verified with purchased content. The app can resolve one live variant and transfer it natively. Multi-file selection and the production **Download Selected** path remain unverified.

## Confirmed root cause

The original `WKWebView` was created by `NSViewRepresentable`. Loading an inventory removed that view, and its dismantle hook stopped the browser and detached its navigation delegate. Download automation ran only from `updateNSView`, while the inventory branch prevented the browser view from mounting. Consequently, **Download Selected could not invoke the download path after inventory import**.

## Corrected ownership

`HumbleSession` now creates and retains one `WKWebView`, its persistent `WKWebsiteDataStore`, WebKit delegates, active `WKDownload` objects, destination access and diagnostic events. SwiftUI can attach or detach the retained browser for presentation but does not create, stop, replace or operate it.

Browser visibility and the observed session state are separate. Importing inventory hides the browser presentation but retains the browser object and website data. The toolbar switches between browser and inventory without deleting either.

## Diagnostic coverage

Observed metadata includes:

- Fetch and XHR initiation visible to page-world instrumentation.
- Form submission method, sanitized endpoint and field names.
- WebKit navigation actions and responses.
- Native `WKDownload` creation, destination, completion and failure.
- Browser process termination and recovery.

Queries and fragments are removed before display. Request bodies, field values, cookies, authorization headers, CSRF values and signed URL queries are not recorded.

This is not comprehensive HTTP interception. Workers, service workers, other execution contexts and browser-internal resource loading may not be visible to JavaScript instrumentation. `WKNavigationDelegate` observes navigations, not arbitrary HTTP traffic.

## Observed facts

- The supplied offline archive contains a hidden `POST /api/library/bulk-download` form.
- The archived form does not contain the live payload needed to reproduce that request.
- A live format button's React entitlement data contains a short-lived signed `cdn.humble.com` URL.
- The signed URL returns the file without Humble browser cookies; authorization is carried by its query parameters.
- The app resolved the smallest visible EPUB from the live page and downloaded it using `URLSession` with cookie handling disabled.
- The resulting file (an EPUB of about 470 KB) had the expected size, was identified as an EPUB, and passed a complete ZIP integrity test.
- Signed query parameters remain in memory only and are never written to the diagnostic log.

## Live gates

1. D0: **passed** — authenticate, import inventory, switch back to the browser, and retain the page/session.
2. D1: **passed** — inspect one small live Humble file and verify its independently authorized signed URL.
3. D2: **passed** — resolve and retrieve that variant programmatically; verify HTTP status, MIME, byte count, file type, and archive integrity.
4. D3: observe a small native Humble bulk operation and document its sanitized request/response structure.
5. D4: retrieve and verify three selected files with isolated failure handling.
6. D5: repeat D4 through **Download Selected**.

## Unresolved questions

- The bulk request's live field structure, response type, limits and retry behavior.
- Reliable stable identifiers for reconciling offline inventory with live variants.
- Whether every format represented by the offline inventory maps unambiguously to the live React entitlement structure.

No native request reconstruction or cookie copying will be implemented until a live observation demonstrates it is required.
