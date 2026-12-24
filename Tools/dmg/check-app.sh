#!/bin/bash
# check-app.sh <version>: compares the app in the release DMG with the build that make.sh made
here=$(cd "$(dirname "$0")" && pwd); mkdir -p "$here/../../.build/dmg/out"; cd "$here/../../.build/dmg"; mkdir -p mnt-b try; a=release/Build/Products/Release
cp "../../dist/JerryUsageBar-$1.dmg" try/copy.dmg
trap 'hdiutil detach "$PWD/mnt-b" >/dev/null 2>&1' EXIT
hdiutil attach try/copy.dmg -readonly -nobrowse -noautoopen -mountpoint "$PWD/mnt-b" >/dev/null 2>&1
[ -d $a/JerryUsageBar.app ] && [ -d mnt-b/JerryUsageBar.app ] || { echo "no build or mount failed"; exit 1; }
diff -r $a/JerryUsageBar.app mnt-b/JerryUsageBar.app && echo "app: every file identical"
list() { (cd $1/JerryUsageBar.app && find . -exec stat -f '%Sp %z %m %N' {} \; | grep -v '^d' | sort; find . -type d -exec stat -f '%Sp %N' {} \; | sort; xattr -r . | grep -v com.apple.provenance); }
diff <(list $a) <(list mnt-b) && echo "app: same rights, sizes, dates and no extra attributes"
codesign --verify --strict --deep --all-architectures mnt-b/JerryUsageBar.app && echo "app: signature valid"
for m in $a mnt-b; do codesign -dvvv $m/JerryUsageBar.app 2>&1 | grep '^CDHash='; done
ls -lA mnt-b; hdiutil verify try/copy.dmg 2>&1 | grep -E 'VALID'
