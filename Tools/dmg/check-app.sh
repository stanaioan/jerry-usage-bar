#!/bin/bash
here=$(cd "$(dirname "$0")" && pwd); mkdir -p "$here/../../.build/dmg/out"; cd "$here/../../.build/dmg"; mkdir -p mnt-a mnt-b try
cp JerryUsageBar-0.2.0-test.dmg try/copy.dmg; cp ../../dist/JerryUsageBar-0.2.0.dmg try/dist-copy.dmg
trap 'for m in mnt-a mnt-b; do hdiutil detach "$PWD/$m" >/dev/null 2>&1; done; rm -f try/dist-copy.dmg' EXIT
hdiutil attach try/dist-copy.dmg -readonly -nobrowse -noautoopen -mountpoint "$PWD/mnt-a" >/dev/null 2>&1; hdiutil attach try/copy.dmg -readonly -nobrowse -noautoopen -mountpoint "$PWD/mnt-b" >/dev/null 2>&1
[ -d mnt-a/JerryUsageBar.app ] && [ -d mnt-b/JerryUsageBar.app ] || { echo "mount failed"; exit 1; }
diff -r mnt-a/JerryUsageBar.app mnt-b/JerryUsageBar.app && echo "app: every file identical"
list() { (cd $1/JerryUsageBar.app && find . -exec stat -f '%Sp %z %m %N' {} \; | grep -v '^d' | sort; find . -type d -exec stat -f '%Sp %N' {} \; | sort; xattr -r . | grep -v com.apple.provenance); }
diff <(list mnt-a) <(list mnt-b) && echo "app: same rights, sizes, dates and no extra attributes"
codesign --verify --strict --deep --all-architectures mnt-b/JerryUsageBar.app && echo "app: signature valid"
for m in mnt-a mnt-b; do codesign -dvvv $m/JerryUsageBar.app 2>&1 | grep '^CDHash='; done
ls -lA mnt-b; hdiutil verify try/copy.dmg 2>&1 | grep -E 'VALID'
