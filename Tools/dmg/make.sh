#!/bin/bash
# make.sh <version> <background.tiff> <window height> <icon middle y> <out.dmg>: makes a fresh Release build and packs it
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); mkdir -p "$here/../../.build/dmg/out"; cd "$here/../../.build/dmg"
version=$1 app=$PWD/release/Build/Products/Release/JerryUsageBar.app
rm -rf release
xcodebuild -project ../../JerryUsageBar.xcodeproj -scheme JerryUsageBar -configuration Release -destination generic/platform=macOS -derivedDataPath release build >release.log 2>&1 || { grep 'error:' release.log; exit 1; }
built=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app/Contents/Info.plist")
[ "$built" = "$version" ] || { echo "the project has version $built, not $version"; exit 1; }
archs=$(lipo -archs "$app/Contents/MacOS/JerryUsageBar"); [[ $archs == *arm64* && $archs == *x86_64* ]] || { echo "not built for both architectures"; exit 1; }
./venv/bin/dmgbuild --no-hidpi -s "$here/settings.py" -D app="$app" -D background="$2" -D height="$3" -D y="$4" "JerryUsageBar $version" "$5" 2>&1 | grep -viE 'deprecated' || true
ls -l "$5"
