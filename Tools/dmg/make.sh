#!/bin/bash
# make.sh <background.tiff> <window height> <icon middle y> <out.dmg>
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); mkdir -p "$here/../../.build/dmg/out"; cd "$here/../../.build/dmg"
src=$PWD/mnt-src; mkdir -p "$src"
trap 'hdiutil detach "$src" >/dev/null 2>&1 || true' EXIT
hdiutil attach ../../dist/JerryUsageBar-0.2.0.dmg -readonly -nobrowse -noautoopen -mountpoint "$src" >/dev/null 2>&1
./venv/bin/dmgbuild --no-hidpi -s "$here/settings.py" -D app="$src/JerryUsageBar.app" -D background="$1" -D height="$2" -D y="$3" "JerryUsageBar 0.2.0" "$4" 2>&1 | grep -viE 'deprecated' || true
ls -l "$4"
