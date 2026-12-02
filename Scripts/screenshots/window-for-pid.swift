import CoreGraphics
// Usage: window-for-pid <pid> <kind: main|settings|about>. Prints the window number of that process's matching window.
let pid = Int32(CommandLine.arguments[1])!, kind = CommandLine.arguments[2]
let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as! [[String: Any]]
let mine = list.filter { ($0[kCGWindowOwnerPID as String] as? Int32) == pid && ($0[kCGWindowLayer as String] as? Int) == 0 }
func width(_ w: [String: Any]) -> Double { ((w[kCGWindowBounds as String] as? [String: Any])?["Width"] as? Double) ?? 0 }
let pick: [String: Any]? = switch kind {
case "about": mine.first { abs(width($0) - 360) < 40 }
case "settings": mine.first { abs(width($0) - 500) < 60 }
default: mine.max { width($0) < width($1) }
}
if let pick { print(pick[kCGWindowNumber as String]!) }
