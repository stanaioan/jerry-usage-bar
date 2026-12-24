#!/bin/bash
# photo.sh <dmg> <out.png>: opens the DMG in Finder, takes a picture of its window, ejects only this one
dmg=$1 out=$2; here=$(cd "$(dirname "$0")" && pwd); mkdir -p "$here/../../.build/dmg/out"; cd "$here/../../.build/dmg"; [ -x shot ] || swiftc "$here/shot.swift" -o shot
line=$(hdiutil attach "$dmg" -readonly -noautoopen 2>/dev/null | grep '/Volumes/'); dev=$(echo "$line" | awk '{print $1}'); vol=$(echo "$line" | sed 's|.*\(/Volumes/.*\)|\1|')
[ -n "$dev" ] || { echo "not mounted"; exit 1; }
trap 'hdiutil detach "$dev" >/dev/null 2>&1 && echo "ejected $dev"' EXIT
before=$(./shot JerryUsageBar | cut -d' ' -f1); open "$vol"
for i in $(seq 1 16); do sleep 0.5; w=$(./shot JerryUsageBar | grep -vwF "${before:-none}" | head -1); [ -n "$w" ] && break; done
sleep 1.5; w=$(./shot JerryUsageBar | grep -vwF "${before:-none}" | head -1)
echo "$vol on $dev, window (number x y width height): $w"
screencapture -x -o -l"${w%% *}" "$out"
