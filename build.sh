#!/bin/zsh
# Builds "Real Book Finder.app" and installs it into /Applications (so it shows in Launchpad).
set -e
cd "$(dirname "$0")"
APP="Real Book Finder.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
swiftc -O -parse-as-library RealBookFinder.swift -o "$APP/Contents/MacOS/RealBookFinder"
cp songs.json AppIcon.icns "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Real Book Finder</string>
  <key>CFBundleDisplayName</key><string>Real Book Finder</string>
  <key>CFBundleIdentifier</key><string>local.realbookfinder</string>
  <key>CFBundleExecutable</key><string>RealBookFinder</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.1</string>
  <key>CFBundleVersion</key><string>2</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.music</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$APP" >/dev/null 2>&1 || true

# Install
pkill -x RealBookFinder 2>/dev/null || true
rm -rf "/Applications/$APP"
cp -R "$APP" /Applications/
rm -rf "$APP"   # keep a single copy, the one in /Applications
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "/Applications/$APP"
touch "/Applications/$APP"
echo "Installed /Applications/$APP"
