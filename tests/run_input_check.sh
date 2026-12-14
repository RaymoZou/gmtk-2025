#!/usr/bin/env bash
# Boots the real game (autoloads included) in a throwaway copy of the project
# with tests/input_check.gd attached as an extra autoload, so the check can
# inject synthetic input through the real Input -> Window -> Viewport pipeline.
# The copy is throwaway: nothing in this checkout is modified.
#
# Usage: tests/run_input_check.sh   (exit 0 = all scenarios passed)
set -euo pipefail

src="$(cd "$(dirname "$0")/.." && pwd)"
dst="${TMPDIR:-/tmp/opencode}/gmtk-input-check"

rm -rf "$dst"
mkdir -p "$dst"
cp -a "$src/." "$dst/"
rm -rf "$dst/.godot" "$dst/.git" "$dst/build" "$dst/.superpowers"

# Register the check as an extra autoload in the copy only.
sed -i 's|^AudioManager=.*|&\nInputCheck="*res://tests/input_check.gd"|' "$dst/project.godot"

# Import resources in the copy (resolves UIDs, imports icon.svg, etc.).
timeout 120 godot --headless --path "$dst" --import > /dev/null 2>&1

timeout 120 godot --headless --path "$dst" res://scenes/main.tscn
