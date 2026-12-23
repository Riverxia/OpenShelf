#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
args=(-c release --arch arm64 --arch x86_64 --product OpenShelf)
swift build "${args[@]}"
bin=$(swift build "${args[@]}" --show-bin-path)
app=.build/OpenShelf.app
mkdir -p "$app/Contents/MacOS"
cp "$bin/OpenShelf" "$app/Contents/MacOS/"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleName</key><string>OpenShelf</string>
<key>CFBundleExecutable</key><string>OpenShelf</string>
<key>CFBundleIdentifier</key><string>org.openshelf.desktop</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>NSAppleEventsUsageDescription</key><string>Control playback and show the current track in your selected music player.</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
lipo "$app/Contents/MacOS/OpenShelf" -verify_arch arm64 x86_64
codesign --force --sign - "$app"
codesign --verify "$app"
