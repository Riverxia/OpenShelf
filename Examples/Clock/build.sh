#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
root=.build/Clock.droplet/Contents
app=$root/Applications/OpenShelf.app
mkdir -p "$app/Contents/MacOS" "$root/Resources"
for arch in arm64 x86_64; do
  xcrun swiftc -parse-as-library -target "$arch-apple-macos13.0" Examples/Clock/Clock.swift -o ".build/clock-$arch"
done
lipo -create .build/clock-arm64 .build/clock-x86_64 -output "$app/Contents/MacOS/Clock"
cat > "$app/Contents/Info.plist" <<'PLIST'
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>org.openshelf.clock</string>
<key>CFBundleName</key><string>Clock</string>
<key>CFBundleExecutable</key><string>Clock</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
</dict></plist>
PLIST
echo '{"id":"org.openshelf.clock","version":"1.0.0","name":"World Clock","summary":"Check the time in another city."}' > "$root/Resources/droplet.json"
codesign -fs - "$app"
codesign --verify "$app"
