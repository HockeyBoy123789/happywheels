#!/usr/bin/env bash
# Build a standalone macOS .app and a distributable zip.
# Requires Godot 4.7.2 export templates installed at:
#   ~/Library/Application Support/Godot/export_templates/4.7.2.stable/
#
# The app is staged outside the project folder because building inside an
# iCloud-synced Desktop adds FinderInfo xattrs that break code signing.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT="${GODOT:-$HOME/Applications/Godot.app/Contents/MacOS/Godot}"
if [ ! -x "$GODOT" ]; then
  GODOT="$(command -v godot4 || command -v godot || true)"
fi
if [ -z "${GODOT:-}" ] || [ ! -x "$GODOT" ]; then
  echo "Godot 4.7 not found. Set GODOT=/path/to/Godot" >&2
  exit 1
fi

STAGE="${TMPDIR:-/tmp}/happywheels-macos-build"
APP="$STAGE/Happy Wheels.app"
ZIP="$DIR/build/HappyWheels-PainEdition-macOS.zip"

cd "$DIR"
mkdir -p "$DIR/build"
rm -rf "$STAGE"
mkdir -p "$STAGE"

echo "Importing assets…"
"$GODOT" --headless --path "$DIR" --import >/dev/null 2>&1 || true

echo "Exporting macOS app (universal)…"
"$GODOT" --headless --path "$DIR" --export-release "macOS" "$APP"

if [ ! -d "$APP" ]; then
  echo "Export failed: $APP was not created." >&2
  exit 1
fi

# Ad-hoc sign after export, then verify.
echo "Signing (ad-hoc)…"
xattr -cr "$APP"
codesign --force --deep --sign - "$APP"
codesign --verify --deep --strict "$APP"

echo "Zipping…"
rm -f "$ZIP"
ditto -c -k --sequesterRsrc --keepParent "$APP" "$ZIP"

echo "Verifying the zip round-trip…"
rm -rf "$STAGE/verify"
mkdir -p "$STAGE/verify"
ditto -x -k "$ZIP" "$STAGE/verify"
codesign --verify --deep --strict "$STAGE/verify/Happy Wheels.app"

echo "Done:"
echo "  app: $APP"
echo "  zip: $ZIP ($(du -h "$ZIP" | cut -f1))"
shasum -a 256 "$ZIP" | sed 's| .*|  HappyWheels-PainEdition-macOS.zip|'
