import SwiftUI
import Testing

struct MenuBarTests {
    private let now = Date(timeIntervalSince1970: 1_900_000_000)

    private func known(_ percent: Double) -> UsageWindow { UsageWindow(percent: percent, resetsAt: now + 3600) }
    private func reset(_ percent: Double) -> UsageWindow { UsageWindow(percent: percent, resetsAt: now - 3600) }

    /// What each setting tells: "week 30%", "session reset" or "no data yet".
    private struct Example {
        let name: String
        let usage: UsageSnapshot
        let closest, session, week: String
    }

    private var examples: [Example] { [
        Example(name: "only week", usage: UsageSnapshot(week: known(30)),
                closest: "week 30%", session: "week 30%", week: "week 30%"),
        Example(name: "only session", usage: UsageSnapshot(session: known(49)),
                closest: "session 49%", session: "session 49%", week: "session 49%"),
        Example(name: "both, session higher", usage: UsageSnapshot(session: known(49), week: known(8)),
                closest: "session 49%", session: "session 49%", week: "week 8%"),
        Example(name: "both, week higher", usage: UsageSnapshot(session: known(12), week: known(91)),
                closest: "week 91%", session: "session 12%", week: "week 91%"),
        Example(name: "both the same", usage: UsageSnapshot(session: known(50), week: known(50)),
                closest: "session 50%", session: "session 50%", week: "week 50%"),
        // The other limit never takes the place of a chosen one that has reset.
        Example(name: "session reset", usage: UsageSnapshot(session: reset(95), week: known(30)),
                closest: "week 30%", session: "session reset", week: "week 30%"),
        Example(name: "week reset", usage: UsageSnapshot(session: known(20), week: reset(95)),
                closest: "session 20%", session: "session 20%", week: "week reset"),
        Example(name: "both reset", usage: UsageSnapshot(session: reset(95), week: reset(60)),
                closest: "session and week reset", session: "session reset", week: "week reset"),
        Example(name: "only session, reset", usage: UsageSnapshot(session: reset(95)),
                closest: "session reset", session: "session reset", week: "session reset"),
        Example(name: "only week, reset", usage: UsageSnapshot(week: reset(95)),
                closest: "week reset", session: "week reset", week: "week reset"),
        Example(name: "no data", usage: UsageSnapshot(),
                closest: "no data yet", session: "no data yet", week: "no data yet"),
    ] }

    @Test func everySettingInEveryState() {
        for example in examples {
            // "Jerry only" shows no number, but VoiceOver still reads the closest limit.
            let expected: [(MenuBarSetting, String)] = [
                (.closest, example.closest), (.session, example.session), (.week, example.week), (.jerryOnly, example.closest),
            ]
            for (setting, text) in expected {
                let isKnown = text.hasSuffix("%")
                let shown = isKnown ? String(text.split(separator: " ")[1]) : "–"
                let ending = isKnown ? " used" : text.hasSuffix("reset") ? ", waiting for new data" : ""
                #expect(UsageText.menuBar(example.usage, setting: setting, now: now) == shown, "\(example.name), \(setting)")
                #expect(UsageText.spokenMenuBar(example.usage, setting: setting, now: now) == "JerryUsageBar, " + text + ending, "\(example.name), \(setting)")
            }
        }
    }

    /// Every pair of percentages around the borders, with and without a reset.
    @Test func closestLimitAndMoodAlwaysAgree() {
        let windows = [nil] + [0.0, 49, 50, 89, 90, 100].flatMap { [known($0), reset($0)] }
        for session in windows {
            for week in windows {
                let usage = UsageSnapshot(session: session, week: week)
                let percent = Int(UsageText.menuBar(usage, setting: .closest, now: now).dropLast())
                let hasReset = [session, week].contains { $0?.hasReset(at: now) == true }
                let expected: Mood = switch percent {
                case let percent? where percent >= 90: .empty
                case _ where hasReset: .refueled
                case nil: .asleep
                case let percent?: percent >= 50 ? .busy : .calm
                }
                #expect(Mood(usage: usage, now: now) == expected, "\(usage)")
            }
        }
    }

    // MARK: - Before and after Install

    /// Jerry's picture, whatever the setting says.
    private func showsOnlyJerry(_ setup: SetupModel, _ usage: UsageSnapshot) -> Bool {
        MenuBarSetting.allCases.allSatisfy { choice in
            let setting = setup.menuBar(choice, usage: usage)
            return setting == nil && UsageText.spokenMenuBar(usage, setting: setting, now: now) == "JerryUsageBar, not connected to Claude Code yet"
        }
    }

    private func followsTheSetting(_ setup: SetupModel, _ usage: UsageSnapshot) -> Bool {
        MenuBarSetting.allCases.allSatisfy { setup.menuBar($0, usage: usage) == $0 }
    }

    private var numbers: UsageSnapshot { UsageSnapshot(session: known(49), week: known(8)) }

    @Test func notInstalled() throws {
        for settings in [nil, TemporaryHome.sample, "{\"statusLine\": \(TemporaryHome.otherEntry)}"] {
            let home = try TemporaryHome(settings: settings)
            #expect(showsOnlyJerry(SetupModel(installer: home.installer), UsageSnapshot()))
            #expect(home.settings == settings)
        }
    }

    @Test func installedWithoutNumbers() throws {
        let home = try TemporaryHome()
        try home.installer.install()
        #expect(followsTheSetting(SetupModel(installer: home.installer), UsageSnapshot()))
    }

    @Test func installedWithNumbers() throws {
        let home = try TemporaryHome()
        try home.installer.install()
        #expect(followsTheSetting(SetupModel(installer: home.installer), numbers))
    }

    @Test func afterAnUninstall() async throws {
        let home = try TemporaryHome()
        let setup = SetupModel(installer: home.installer)
        setup.ask(.install)
        await setup.confirm()
        #expect(followsTheSetting(setup, numbers))
        setup.ask(.uninstall)
        await setup.confirm()
        #expect(showsOnlyJerry(setup, numbers)) // the old numbers do not come back
        #expect(home.settings == TemporaryHome.sample)
    }

    /// Without a .claude folder there is nothing to install into yet. Numbers mean that it worked before.
    @Test func settingsThatCannotBeUsed() throws {
        let home = try TemporaryHome(settings: nil, claudeFolder: false)
        let setup = SetupModel(installer: home.installer)
        #expect(setup.status == .unavailable(.claudeFolderMissing))
        #expect(showsOnlyJerry(setup, UsageSnapshot()) && followsTheSetting(setup, numbers))
        #expect(home.settings == nil)
    }

    // MARK: - The setting after an update

    /// Settings in a made-up place, never the real ones.
    private func withDefaults(_ test: (UserDefaults) throws -> Void) throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("JerryUsageBarTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        // A full path keeps the file out of ~/Library/Preferences.
        try test(#require(UserDefaults(suiteName: folder.appendingPathComponent("settings").path)))
    }

    @Test(arguments: [(nil, .closest), (true, .closest), (false, .jerryOnly)] as [(Bool?, MenuBarSetting)])
    func theOldSwitchDecidesAtFirst(old: Bool?, expected: MenuBarSetting) throws {
        try withDefaults { defaults in
            if let old { defaults.set(old, forKey: "showsPercentageInMenuBar") } // as version 0.2.1 saved it
            #expect(MenuBarSetting.initial(in: defaults) == expected)
        }
    }

    @Test(arguments: MenuBarSetting.allCases)
    func aNewChoiceWinsOverTheOldSwitch(choice: MenuBarSetting) throws {
        try withDefaults { defaults in
            defaults.set(false, forKey: "showsPercentageInMenuBar")
            defaults.set(choice.rawValue, forKey: MenuBarSetting.key)
            let saved = AppStorage(wrappedValue: MenuBarSetting.initial(in: defaults), MenuBarSetting.key, store: defaults)
            #expect(saved.wrappedValue == choice)
        }
    }
}
