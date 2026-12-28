//
//  JerryUsageBarApp.swift
//  JerryUsageBar
//
//  Created by Stana ioan on 21/12/2026.
//

import ServiceManagement
import SwiftUI

/// The real login item. Not part of the tests, so they cannot register it.
extension SMAppService: LoginItemService {}

@main
struct JerryUsageBarApp: App {
    @State private var store: UsageStore
    @State private var setup: SetupModel
    @AppStorage(MenuBarSetting.key) private var menuBar = MenuBarSetting.initial()
    #if DEBUG
    @State private var fake: FakeState?
    #endif

    init() {
        let script = Bundle.main.url(forResource: "jerryusagebar-statusline", withExtension: "sh")
        let installer = StatusLineInstaller(
            home: UsageReader.realHome,
            bundledScript: script.flatMap { try? Data(contentsOf: $0) } ?? Data())
        let setup = SetupModel(installer: installer, loginItem: LoginItem(service: SMAppService.mainApp))
        Task { await setup.start() }
        _setup = State(initialValue: setup)

        let store = UsageStore(folder: installer.folder)
        store.start()
        _store = State(initialValue: store)
    }

    /// Without the status line there are no new numbers, so old ones are not shown.
    private var liveUsage: UsageSnapshot { setup.needsInstall ? UsageSnapshot() : store.usage }

    /// The live numbers. Debug builds can show a fake state instead.
    private var usage: UsageSnapshot {
        #if DEBUG
        fake?.makeUsage(now: store.now) ?? liveUsage
        #else
        liveUsage
        #endif
    }

    var body: some Scene {
        MenuBarExtra {
            Group {
                #if DEBUG
                DebugPopover(usage: usage, now: store.now, setup: setup, fake: $fake)
                #else
                UsagePopover(usage: usage, now: store.now, setup: setup)
                #endif
            }
            // A fresh look at everything when the popover opens.
            .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
                store.refresh()
                Task { await setup.start() }
            }
        } label: {
            MenuBarLabel(usage: usage, now: store.now, setting: setup.menuBar(menuBar, usage: usage))
        }
        .menuBarExtraStyle(.window)
    }
}
