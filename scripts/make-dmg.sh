#!/bin/bash
# Crea build/KoboDo-<versione>.dmg con sfondo custom e icone posizionate.
# Richiede build/KoboDo.app (scripts/build-app.sh). Per il layout serve una sessione grafica:
# la prima volta macOS chiede di autorizzare il controllo di Finder.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="${VERSION:-0.4.0}"
VOL="KoboDo"
APP="build/KoboDo.app"
DMG="build/KoboDo-${VERSION}.dmg"
RW="build/rw.dmg"
STAGE="build/dmg-stage"

[ -d "$APP" ] || { echo "Manca $APP: esegui prima scripts/build-app.sh"; exit 1; }

rm -rf "$STAGE" "$RW" "$DMG"
mkdir -p "$STAGE/.background"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
swift scripts/make-dmg-background.swift "$STAGE/.background/background.png"

hdiutil create -srcfolder "$STAGE" -volname "$VOL" -fs HFS+ -format UDRW -ov "$RW" >/dev/null
MOUNT_OUT="$(hdiutil attach -readwrite -noverify -noautoopen "$RW")"
DEV="$(echo "$MOUNT_OUT" | grep -E '^/dev/' | head -1 | awk '{print $1}')"
sleep 2

# Layout della finestra (best effort: senza Finder disponibile il DMG funziona comunque)
osascript <<EOF || echo "Avviso: layout Finder non applicato (DMG comunque valido)."
tell application "Finder"
  tell disk "$VOL"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set the bounds of container window to {200, 120, 800, 520}
    set opts to the icon view options of container window
    set arrangement of opts to not arranged
    set icon size of opts to 112
    set background picture of opts to file ".background:background.png"
    set position of item "KoboDo.app" of container window to {150, 190}
    set position of item "Applications" of container window to {450, 190}
    update without registering applications
    delay 2
    close
  end tell
end tell
EOF

sync
hdiutil detach "$DEV" >/dev/null
hdiutil convert "$RW" -format UDZO -imagekey zlib-level=9 -o "$DMG" >/dev/null
rm -rf "$RW" "$STAGE"
echo "OK: $DMG"
