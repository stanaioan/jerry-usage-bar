#!/bin/zsh
cd "$(dirname "$0")/../.."; mkdir -p .build/gifs; SRC=(JerryUsageBar/*.swift JerryUsageBar/Scenes/**/*.swift); SRC=(${SRC:#*/JerryUsageBarApp.swift})
swiftc -O -swift-version 6 -default-isolation MainActor -enable-upcoming-feature MemberImportVisibility -target $(uname -m)-apple-macos14.0 $SRC Tools/gifs/main.swift -o .build/gifs/gifs 2>&1 | grep -E 'error|warning: unre'; true
