#!/bin/zsh
# Captures HumbleDown's documentation screenshots (docs/screenshots.md) from a separate copy of the Debug build
# with its own bundle ID and a private web store: signed out, no settings, no login, nothing saved. Launch
# arguments put it into each state (Debug screenshot mode, Sources/HumbleApp/ScreenshotMode.swift), so nothing
# is clicked. Only that copy's window is captured, never the desktop.
# Warn the owner before running it: windows come to the front for about 3 minutes (bss-docs, Warning and control).
# Usage: Scripts/screenshots/take-screenshots.sh   (build the Debug scheme first; ONLY="name ..." re-shoots some)
set -eu
S=$(cd "$(dirname "$0")" && pwd); REPO=$(cd "$S/../.." && pwd); OUT=$REPO/docs/images
SRC=$(ls -d ~/Library/Developer/Xcode/DerivedData/HumbleDown-*/Build/Products/Debug/HumbleDown.app | head -1)
WORK=$(mktemp -d); trap "rm -rf $WORK" EXIT
COPY=$WORK/HumbleDown.app; mkdir -p $OUT
cp -R "$SRC" "$COPY"
/usr/libexec/PlistBuddy -c 'Set :CFBundleIdentifier io.github.big-shame-software.HumbleDown.Screenshots' "$COPY/Contents/Info.plist"
codesign --force -s - --entitlements "$REPO/HumbleDown/HumbleDown.entitlements" "$COPY" 2>/dev/null
swiftc -O -o $WORK/window-for-pid $S/window-for-pid.swift 2>/dev/null
swiftc -O -o $WORK/crop-top $S/crop-top.swift 2>/dev/null
shot() { # name state kind wait appearance [crop-height-px]
  [[ -n ${ONLY:-} && " $ONLY " != *" $1 "* ]] && return 0
  local name=$1 state=$2 kind=$3 wait=$4 look=$5 crop=${6:-}
  open -n "$COPY" --args -ScreenshotState $state -ScreenshotAppearance $look -ApplePersistenceIgnoreState YES
  local pid=""; for i in {1..20}; do pid=$(pgrep -f "$COPY/Contents/MacOS/HumbleDown" | head -1 || true); [[ -n $pid ]] && break; sleep 0.5; done
  sleep $wait
  local id=""; for i in {1..20}; do id=$($WORK/window-for-pid $pid $kind || true); [[ -n $id ]] && break; sleep 0.5; done
  [[ -n $id ]] || { echo "no $kind window for $name" >&2; kill $pid; return 1 }
  local file=$OUT/$name-$look.png
  screencapture -x -o -l $id "$file"
  kill $pid; sleep 1
  if [[ -n $crop ]]; then $WORK/crop-top "$file" $crop; fi
  sips --deleteColorManagementProperties "$file" >/dev/null
  echo "captured $name-$look ($(sips -g pixelWidth -g pixelHeight "$file" | awk '/pixel/{printf "%s ", $2}'))"
}
for look in light dark; do
  shot quick-start-1-sign-in        sign-in          main     14 $look
  shot quick-start-2-bundle-page    bundle-strip     main     3  $look 175
  shot quick-start-3-product-list   product-list     main     3  $look
  shot quick-start-4-downloading    downloading      main     5  $look
  shot download-queue-1-downloads-list downloads-list main  14  $look
  shot choose-formats-1-settings-formats settings-formats settings 4 $look
  shot about-1-window               about            about    4  $look
done
echo done
