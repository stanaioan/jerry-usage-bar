#!/bin/zsh
cd "$(dirname "$0")/../../.."; mkdir -p .build/dmg/draw; SRC=(JerryUsageBar/*.swift JerryUsageBar/Scenes/**/*.swift); SRC=(${SRC:#*/JerryUsageBarApp.swift})
swiftc -Onone -swift-version 6 -default-isolation MainActor -enable-upcoming-feature MemberImportVisibility -target $(uname -m)-apple-macos14.0 $SRC Tools/dmg/draw/main.swift -o .build/dmg/draw/draw 2>&1 | grep -E 'error' ; true
