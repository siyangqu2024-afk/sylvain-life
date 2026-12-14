#!/bin/zsh
# Builds "Sylvain Life.app" for this Mac with only the Command Line Tools (no Xcode).
# Usage: zsh scripts/build-mac.sh   → build/Sylvain Life.app
set -e
cd "$(dirname "$0")/.."

# Newer SDKs turn @State into a macro whose plugin ships only with Xcode; use the newest SDK that works.
SDK=""
for s in /Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk "$(xcrun --show-sdk-path)"; do
  [[ -d "$s" ]] && { SDK="$s"; break; }
done

APP="build/Sylvain Life.app"
rm -rf "$APP" build/icons build/AppIcon.iconset
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" build/icons build/AppIcon.iconset

swiftc -sdk "$SDK" -parse-as-library -swift-version 5 -target arm64-apple-macos14 -O \
  Sources/*.swift -o "$APP/Contents/MacOS/SylvainLife"

swift scripts/make-icon.swift build/icons >/dev/null
for p in 16 32 128 256 512; do
  cp build/icons/icon-mac-$p.png build/AppIcon.iconset/icon_${p}x${p}.png
  cp build/icons/icon-mac-$((p*2)).png build/AppIcon.iconset/icon_${p}x${p}@2x.png
done
iconutil -c icns build/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Sylvain Life</string>
  <key>CFBundleDisplayName</key><string>Sylvain Life</string>
  <key>CFBundleIdentifier</key><string>life.sylvain.mac</string>
  <key>CFBundleExecutable</key><string>SylvainLife</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.productivity</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>CFBundleDevelopmentRegion</key><string>zh-Hans</string>
</dict></plist>
PLIST

codesign --force --sign - "$APP"
echo "Built: $APP"
