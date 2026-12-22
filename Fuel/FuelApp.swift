//
//  FuelApp.swift
//  Fuel
//
//  Created by Stana ioan on 21/12/2026.
//

import SwiftUI

@main
struct FuelApp: App {
    @State private var store: UsageStore
    @AppStorage(SettingsKey.showsPercentage) private var showsPercentage = true
    #if DEBUG
    @State private var fake: FakeState?
    #endif

    init() {
        let store = UsageStore(folder: UsageReader.realFolder)
        store.start()
        _store = State(initialValue: store)
    }

    /// The live numbers. Debug builds can show a fake state instead.
    private var usage: UsageSnapshot {
        #if DEBUG
        fake?.makeUsage(now: store.now) ?? store.usage
        #else
        store.usage
        #endif
    }

    var body: some Scene {
        MenuBarExtra {
            Group {
                #if DEBUG
                DebugPopover(usage: usage, now: store.now, fake: $fake)
                #else
                UsagePopover(usage: usage, now: store.now)
                #endif
            }
            // Fresh times every time the popover opens.
            .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
                store.refresh()
            }
        } label: {
            MenuBarLabel(session: usage.session, now: store.now, showsPercentage: showsPercentage)
        }
        .menuBarExtraStyle(.window)
    }
}
