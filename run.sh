#!/usr/bin/env bash
# Launch Happy Wheels: Pain Edition.
# Uses ~/Applications/Godot.app, /Applications/Godot.app, or $GODOT.
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

GODOT="${GODOT:-}"
if [ -z "$GODOT" ]; then
  for candidate in \
    "$HOME/Applications/Godot.app/Contents/MacOS/Godot" \
    "/Applications/Godot.app/Contents/MacOS/Godot" \
    "$(command -v godot4 || true)" \
    "$(command -v godot || true)"; do
    if [ -n "$candidate" ] && [ -x "$candidate" ]; then GODOT="$candidate"; break; fi
  done
fi

if [ -z "${GODOT:-}" ] || [ ! -x "$GODOT" ]; then
  echo "Godot not found. Install it from https://godotengine.org or set GODOT=/path/to/Godot"
  exit 1
fi

# First run: import SVG/WAV assets so textures load correctly.
if [ ! -d "$DIR/.godot/imported" ]; then
  echo "Importing assets (first run)…"
  "$GODOT" --headless --path "$DIR" --import >/dev/null 2>&1 || \
    "$GODOT" --headless --path "$DIR" --editor --quit >/dev/null 2>&1 || true
fi

exec "$GODOT" --path "$DIR" "$@"
