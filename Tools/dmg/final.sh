#!/bin/bash
# final.sh <version>: mounts the release DMG read-only, checks the app, takes a picture of the window, ejects only this one
here=$(cd "$(dirname "$0")" && pwd); mkdir -p "$here/../../.build/dmg/out"; cd "$here/../../.build/dmg"; [ -x shot ] || swiftc "$here/shot.swift" -o shot; dmg="../../dist/JerryUsageBar-$1.dmg"
line=$(hdiutil attach "$dmg" -readonly -noautoopen 2>/dev/null | grep '/Volumes/'); dev=$(echo "$line" | awk '{print $1}'); vol=$(echo "$line" | sed 's|.*\(/Volumes/.*\)|\1|')
[ -n "$dev" ] || { echo "not mounted"; exit 1; }
trap 'hdiutil detach "$dev" >/dev/null 2>&1 && echo "ejected $dev" || echo "NOT ejected $dev"' EXIT
app="$vol/JerryUsageBar.app"; echo "mounted: $vol on $dev"; mount | grep "^$dev " | grep -o 'read-only'
codesign --verify --strict --deep --all-architectures "$app" && echo "signature valid"
codesign -dvvv "$app" 2>&1 | grep -E '^(CDHash|Signature|TeamId)'
echo "version $(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app/Contents/Info.plist") ($(/usr/libexec/PlistBuddy -c 'Print CFBundleVersion' "$app/Contents/Info.plist"))"
before=$(./shot JerryUsageBar | cut -d' ' -f1); open "$vol"
for i in $(seq 1 16); do sleep 0.5; w=$(./shot JerryUsageBar | grep -vwF "${before:-none}" | head -1); [ -n "$w" ] && break; done
sleep 1.5; w=$(./shot JerryUsageBar | grep -vwF "${before:-none}" | head -1); echo "window (number x y width height): $w"
screencapture -x -o -l"${w%% *}" "out/window-$1.png"
# Without the title bar (64 pixels), because the version is in there
content() { ffmpeg -v error -i "$1" -vf crop=iw:ih-64:0:64 -f md5 -; }
[ "$(content "out/window-$1.png")" = "$(content out/window-dark-real.png)" ] && echo "window content looks exactly like the approved one" || echo "window content DIFFERS from the approved one"
