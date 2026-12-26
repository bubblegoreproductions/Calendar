#!/bin/bash
# Builds "Dock Date.app" and Dock-Date.zip into build/. Needs macOS with
# Apple's command line tools (xcode-select --install).
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="${VERSION:-1.0.0}"
APP="build/Dock Date.app"
rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" build/icon.iconset

for arch in arm64 x86_64; do
  xcrun swiftc -O -swift-version 5 -target "$arch-apple-macos11.0" \
    Sources/*.swift -o "build/DockDate-$arch"
done
BIN="$APP/Contents/MacOS/DockDate"
lipo -create build/DockDate-arm64 build/DockDate-x86_64 -output "$BIN"

for size in 16 32 128 256 512; do
  "$BIN" --render blank "$size" "build/icon.iconset/icon_${size}x${size}.png"
  "$BIN" --render blank "$((size * 2))" "build/icon.iconset/icon_${size}x${size}@2x.png"
done
iconutil -c icns build/icon.iconset -o "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key><string>io.github.bubblegoreproductions.dockdate</string>
  <key>CFBundleName</key><string>Dock Date</string>
  <key>CFBundleDisplayName</key><string>Dock Date</string>
  <key>CFBundleExecutable</key><string>DockDate</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSMinimumSystemVersion</key><string>11.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.productivity</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSPrincipalClass</key><string>NSApplication</string>
</dict>
</plist>
PLIST
plutil -lint "$APP/Contents/Info.plist"

# "-" is an ad-hoc signature: enough to run, but not notarized by Apple.
codesign --force --sign - "$APP"
codesign --verify --strict "$APP"
ditto -c -k --keepParent "$APP" build/Dock-Date.zip
(cd build && shasum -a 256 Dock-Date.zip > Dock-Date.zip.sha256)
echo "Built $APP $VERSION"
