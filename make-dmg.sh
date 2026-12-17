#!/bin/bash
# makes Build/SoundConsole.dmg from the newest exported app in Build/
# usage: bash make-dmg.sh   (needs: brew install create-dmg)

set -euo pipefail
cd "$(dirname "$0")"

OUT="Build/SoundConsole.dmg"
BACKGROUND="dmg-background.png"   # optional, 600x400

# newest SoundConsole.app anywhere in Build/ (Xcode's Copy App nests it in a dated folder)
APP="$(find Build -maxdepth 4 -type d -name SoundConsole.app -print0 | xargs -0 ls -td 2>/dev/null | head -1 || true)"

if [ -z "$APP" ]; then
  echo "no app in Build/. export it first: Product → Archive → Distribute App → Custom → Copy App"
  exit 1
fi
if ! command -v create-dmg >/dev/null; then
  echo "create-dmg isn't installed. run: brew install create-dmg"
  exit 1
fi
echo "using: $APP"

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
cp -R "$APP" "$STAGE/"

ARGS=(
  --volname "Sound Console"
  --volicon "$APP/Contents/Resources/AppIcon.icns"
  --window-size 600 400
  --icon-size 128
  --icon "SoundConsole.app" 150 190
  --hide-extension "SoundConsole.app"
  --app-drop-link 450 190
)
if [ -f "$BACKGROUND" ]; then
  ARGS+=(--background "$BACKGROUND")
fi

rm -f "$OUT"
create-dmg "${ARGS[@]}" "$OUT" "$STAGE/"
echo "done: $OUT"
