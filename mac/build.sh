#!/bin/bash
# Baut die Mac-App (Universal: Apple Silicon + Intel). Läuft auf macOS mit Xcode-Werkzeugen.
set -euo pipefail
cd "$(dirname "$0")/.."

OUT=build
APP="$OUT/Klassen-Timer.app"
BUILD_NO="${BUILD_NUMBER:-1}"

rm -rf "$OUT"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/web/icons"

for arch in arm64 x86_64; do
  swiftc -O -target "$arch-apple-macos12.0" -o "$OUT/kt-$arch" mac/main.swift -framework AppKit -framework WebKit
done
lipo -create -output "$APP/Contents/MacOS/Klassen-Timer" "$OUT/kt-arm64" "$OUT/kt-x86_64"

cp mac/Info.plist "$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILD_NO" "$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString 2.0.$BUILD_NO" "$APP/Contents/Info.plist"
# Stand der Mac-Hülle = Anzahl der Änderungen im Ordner mac/ (steigt automatisch, nur wenn sich die Hülle ändert).
# Die App vergleicht ihn mit version.json aus dem neuesten Release und bietet dann ein Update an.
SHELL_VER=$(git rev-list --count HEAD -- mac 2>/dev/null || echo 0)
/usr/libexec/PlistBuddy -c "Add :KTShellVersion string $SHELL_VER" "$APP/Contents/Info.plist"
printf '{"shell": %s, "build": %s}\n' "$SHELL_VER" "$BUILD_NO" > "$OUT/version.json"

# Offline-Kopie des Timers
cp index.html manifest.webmanifest "$APP/Contents/Resources/web/"
cp icons/*.png "$APP/Contents/Resources/web/icons/"
cp mac/statusbar-owl.png "$APP/Contents/Resources/"
cp mac/owl-buddy.png "$APP/Contents/Resources/"

# App-Symbol
ICONSET="$OUT/AppIcon.iconset"
mkdir -p "$ICONSET"
for s in 16 32 128 256 512; do
  sips -z $s $s mac/icon-1024.png --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
  d=$((s * 2))
  sips -z $d $d mac/icon-1024.png --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

# Ad-hoc-Signatur (nötig für Apple Silicon; keine Apple-Notarisierung)
codesign --force --deep --sign - "$APP"
codesign --verify --verbose=2 "$APP"

ditto -c -k --keepParent "$APP" "$OUT/Klassen-Timer-Mac.zip"
echo "Fertig: $OUT/Klassen-Timer-Mac.zip"
