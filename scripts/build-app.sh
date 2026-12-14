#!/bin/bash
# Compila KoboDo e crea build/KoboDo.app (nessun Xcode richiesto, bastano i Command Line Tools).
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="${VERSION:-0.4.0}"
APP="build/KoboDo.app"

ARCHS=(--arch "$(uname -m)")
if [ "${UNIVERSAL:-0}" = "1" ]; then ARCHS=(--arch arm64 --arch x86_64); fi

swift build -c release "${ARCHS[@]}"
BIN="$(swift build -c release "${ARCHS[@]}" --show-bin-path)/KoboDo"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/KoboDo"
# Tutti i temi vivono in un solo JSON, letto a runtime.
cp Resources/themes.json "$APP/Contents/Resources/themes.json"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>KoboDo</string>
  <key>CFBundleDisplayName</key><string>KoboDo</string>
  <key>CFBundleIdentifier</key><string>org.kobodo.app</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundleExecutable</key><string>KoboDo</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>${VERSION}</string>
  <key>CFBundleVersion</key><string>${VERSION}</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
EOF

# Firma ad-hoc: sufficiente per girare in locale. Per la distribuzione usa un Developer ID.
codesign --force --deep --sign "${CODESIGN_IDENTITY:--}" "$APP"
echo "OK: $APP"
