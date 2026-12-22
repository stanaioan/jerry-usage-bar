//
//  FuelApp.swift
//  Fuel
//
//  Created by Stana ioan on 21/12/2026.
//

import SwiftUI

@main
struct FuelApp: App {
    // Step 3 will fill this with real data. Until then only Debug builds show numbers.
    #if DEBUG
    @State private var usage = FakeState.normal.makeUsage()
    #else
    @State private var usage = UsageSnapshot()
    #endif

    @AppStorage(SettingsKey.showsPercentage) private var showsPercentage = true

    var body: some Scene {
        MenuBarExtra {
            #if DEBUG
            DebugPopover(usage: $usage)
            #else
            UsagePopover(usage: usage)
            #endif
        } label: {
            MenuBarLabel(session: usage.session, showsPercentage: showsPercentage)
        }
        .menuBarExtraStyle(.window)
    }
}
