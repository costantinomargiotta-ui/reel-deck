#!/bin/bash
# Compila Reel Deck e assembla "build/Reel Deck.app".
# Requisiti: macOS 14 o successivo con Xcode oppure gli strumenti a riga di comando (xcode-select --install).
set -euo pipefail
cd "$(dirname "$0")"

echo "Compilo..."
swift build -c release --arch arm64 --arch x86_64
BIN="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/ReelDeck"

APP="build/Reel Deck.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/ReelDeck"
cp Resources/Info.plist "$APP/Contents/Info.plist"
if [ -f Resources/AppIcon.icns ]; then cp Resources/AppIcon.icns "$APP/Contents/Resources/"; fi

# Firma locale (ad hoc): basta per usarla sul proprio Mac.
codesign --force --deep --sign - --entitlements Resources/ReelDeck.entitlements "$APP"
echo "Fatto: $APP"
