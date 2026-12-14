#!/usr/bin/env bash
# Boots the project's DEFAULT main scene in a throwaway copy with
# tests/menu_check.gd attached as an extra autoload.
set -euo pipefail

src="$(cd "$(dirname "$0")/.." && pwd)"
dst="${TMPDIR:-/tmp/opencode}/gmtk-menu-check"

rm -rf "$dst"
mkdir -p "$dst"
cp -a "$src/." "$dst/"
rm -rf "$dst/.godot" "$dst/.git" "$dst/build" "$dst/.superpowers"

sed -i 's|^AudioManager=.*|&\nMenuCheck="*res://tests/menu_check.gd"|' "$dst/project.godot"

timeout 120 godot --headless --path "$dst" --import > /dev/null 2>&1
timeout 120 godot --headless --path "$dst"
