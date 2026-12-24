import Foundation
import Testing

struct StatusLineInstallerTests {
    private let json = #"{"session_id": "sample", "rate_limits": {"five_hour": {"used_percentage": 42, "resets_at": 1900010000}}}"#

    private func problem(_ work: () throws -> Void) -> SetupProblem? {
        do { try work(); return nil } catch { return error as? SetupProblem }
    }

    // MARK: Install

    @Test func installAddsOnlyTheEntryAndWorks() throws {
        let home = try TemporaryHome()
        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: home.installer.settingsFile.path)
        #expect(home.installer.status() == .notInstalled(.noStatusLine))

        try home.installer.install()

        #expect(home.installer.status() == .installed)
        #expect(home.command == StatusLineInstaller.command)
        #expect(home.command?.hasPrefix("/bin/sh ") == true)
        let after = try home.parsed()
        #expect(after.removingEntry() == Data(TemporaryHome.sample.utf8))
        #expect(home.mode(home.installer.settingsFile) == 0o644)
        #expect(home.read(home.installer.backup) == TemporaryHome.sample)
        #expect(home.mode(home.installer.backup) == 0o600)
        #expect(home.mode(home.installer.folder) == 0o700)
        #expect(home.leftovers.isEmpty)

        #expect(try home.runStatusLine(json) == "⛽ Jerry\n")
        #expect(UsageReader.read(home.installer.folder.appendingPathComponent("usage.json"))?.session?.percent == 42)
    }

    @Test func missingSettingsFileIsCreated() throws {
        let home = try TemporaryHome(settings: nil)
        #expect(home.installer.status() == .notInstalled(.noFile))
        try home.installer.install()
        #expect(home.installer.status() == .installed)
        #expect(home.mode(home.installer.settingsFile) == 0o600)
        #expect(try home.runStatusLine(json) == "⛽ Jerry\n")
        #expect(home.leftovers.isEmpty)
    }

    @Test func missingClaudeFolderIsExplained() throws {
        let home = try TemporaryHome(settings: nil, claudeFolder: false)
        #expect(home.installer.status() == .unavailable(.claudeFolderMissing))
        #expect(problem { try home.installer.install() } == .claudeFolderMissing)
    }

    @Test(arguments: ["", "{", "[]", "{\"theme\": \"dark\",}", "// note\n{}"])
    func invalidJSONIsNotTouched(text: String) throws {
        let home = try TemporaryHome(settings: text)
        #expect(home.installer.status() == .unavailable(.notJSON))
        #expect(problem { try home.installer.install() } == .notJSON)
        #expect(home.settings == text)
        #expect(!FileManager.default.fileExists(atPath: home.installer.folder.path))
    }

    @Test func linkIsNotTouched() throws {
        let home = try TemporaryHome(settings: nil)
        let target = home.url.appendingPathComponent("dotfiles.json")
        try Data(TemporaryHome.sample.utf8).write(to: target)
        try FileManager.default.createSymbolicLink(at: home.installer.settingsFile, withDestinationURL: target)
        #expect(home.installer.status() == .unavailable(.isLink))
        #expect(problem { try home.installer.install() } == .isLink)
        #expect(home.read(target) == TemporaryHome.sample)
        #expect(try FileManager.default.destinationOfSymbolicLink(atPath: home.installer.settingsFile.path) == target.path)
    }

    @Test func hardLinkIsNotTouched() throws {
        let home = try TemporaryHome()
        let other = home.url.appendingPathComponent("dotfiles.json")
        try FileManager.default.linkItem(at: home.installer.settingsFile, to: other)
        #expect(home.installer.status() == .unavailable(.hasHardLink))
        #expect(problem { try home.installer.install() } == .hasHardLink)
        #expect(home.settings == TemporaryHome.sample)
        try Data("{}".utf8).write(to: other)
        #expect(home.settings == "{}", "both names must still be the same file")
    }

    @Test func folderInsteadOfFileIsNotTouched() throws {
        let home = try TemporaryHome(settings: nil)
        try FileManager.default.createDirectory(at: home.installer.settingsFile, withIntermediateDirectories: false)
        #expect(problem { try home.installer.install() } == .notAFile)
    }

    @Test func protectedFileIsNotTouched() throws {
        let home = try TemporaryHome()
        try FileManager.default.setAttributes([.posixPermissions: 0o444], ofItemAtPath: home.installer.settingsFile.path)
        #expect(problem { try home.installer.install() } == .cannotWrite)
        #expect(home.settings == TemporaryHome.sample)
    }

    @Test func scriptThatDoesNotRunStopsTheInstall() throws {
        for bad in ["", "#!/bin/sh\nexit 1\n", "#!/bin/sh\necho something else\n"] {
            let home = try TemporaryHome()
            let installer = StatusLineInstaller(home: home.url, bundledScript: Data(bad.utf8))
            #expect(problem { try installer.install() } == .scriptDoesNotRun)
            #expect(home.settings == TemporaryHome.sample)
            #expect(home.leftovers.isEmpty)
        }
    }

    // MARK: An earlier status line

    private func homeWithOtherStatusLine() throws -> TemporaryHome {
        try TemporaryHome(settings: "{\n  \"statusLine\": \(TemporaryHome.otherEntry),\n  \"theme\": \"dark\"\n}\n")
    }

    @Test func earlierStatusLineKeepsWorking() throws {
        let home = try homeWithOtherStatusLine()
        let before = home.settings
        #expect(home.installer.status() == .notInstalled(.otherStatusLine))
        try home.installer.install()
        #expect(home.settings?.contains("\"padding\": 0") == true)
        #expect(home.mode(home.installer.savedEntry) == 0o600)
        #expect(home.mode(home.installer.savedCommand) == 0o600)

        #expect(try home.runStatusLine(json) == "mine\nsecond line\n")
        #expect(home.read(home.url.appendingPathComponent("got")) == json + "\n")
        #expect(home.read(home.installer.folder.appendingPathComponent("usage.json")) == json)

        try home.installer.uninstall()
        #expect(home.settings == before)
    }

    /// For example when someone restores the backup from the uninstall.
    @Test func earlierStatusLineIsStillKnownWhenOurEntryComesBack() throws {
        let home = try homeWithOtherStatusLine()
        let before = home.settings
        try home.installer.install()
        let installed = try #require(home.settings)
        try home.installer.uninstall()
        try home.write(installed)
        #expect(try home.runStatusLine(json) == "mine\nsecond line\n")
        try home.installer.uninstall()
        #expect(home.settings == before)

        // A new install without an earlier status line does not bring the old one back.
        try home.write(TemporaryHome.sample)
        try home.installer.install()
        try home.installer.uninstall()
        #expect(home.settings == TemporaryHome.sample)
    }

    @Test func earlierStatusLineThatRunsOurScriptDoesNotLoop() throws {
        let home = try TemporaryHome()
        try home.installer.install()
        try Data((StatusLineInstaller.command + "\n").utf8).write(to: home.installer.savedCommand)
        #expect(try home.runStatusLine(json) == "⛽ Jerry\n")
    }

    /// Apple's reader takes the first of two equal keys, Claude Code the last one.
    @Test(arguments: [
        #"{"type": "command", "command": "echo one", "command": "echo two"}"#,
        #"{"type": "command", "command": "echo one", "c\u006fmmand": "echo two"}"#,
        #"{"type": "other", "command": "echo one", "type": "command"}"#,
    ])
    func doubledKeyInTheEntryIsRefused(entry: String) throws {
        let text = "{\"statusLine\": \(entry), \"theme\": \"dark\"}"
        let home = try TemporaryHome(settings: text)
        #expect(home.installer.status() == .unavailable(.doubledKey))
        #expect(problem { try home.installer.install() } == .doubledKey)
        #expect(home.settings == text)
        #expect(!FileManager.default.fileExists(atPath: home.installer.folder.path))
    }

    /// Two copies of the app, both installing at the same moment.
    @Test func failedInstallKeepsWhatIsStillNeeded() throws {
        let home = try homeWithOtherStatusLine()
        let before = home.settings, second = home.installer
        home.installer.atMoment = { if $0 == .beforeWrite { try? second.install() } }
        #expect(problem { try home.installer.install() } != nil)
        #expect(home.installer.status() == .installed)
        #expect(try home.runStatusLine(json) == "mine\nsecond line\n")
        try home.installer.uninstall()
        #expect(home.settings == before)
    }

    // MARK: Changes by someone else while we write

    /// Claude Code reads our version, changes something else and saves.
    @Test(arguments: [SetupAction.install, .uninstall])
    func changeRightAfterWritingIsKept(action: SetupAction) throws {
        let home = try TemporaryHome()
        if action == .uninstall { try home.installer.install() }
        let file = home.installer.settingsFile
        home.installer.atMoment = { moment in
            guard moment == .afterWrite, let text = try? String(contentsOf: file, encoding: .utf8) else { return }
            try? Data(text.replacingOccurrences(of: "dark", with: "light").utf8).write(to: file, options: .atomic)
        }
        // Our own change is in place too, so this is not a problem.
        #expect(problem { action == .install ? try home.installer.install() : try home.installer.uninstall() } == nil)
        #expect(home.settings?.contains("light") == true)
        #expect(home.installer.status() == (action == .install ? .installed : .notInstalled(.noStatusLine)))
        #expect(home.leftovers.isEmpty)
    }

    /// Claude Code had read the file before our write, so its version is without our change.
    @Test(arguments: ["{\n  \"theme\": \"light\"\n}\n", "{\"half\": ", nil])
    func newerVersionWithoutOurEntryStaysAndIsReported(newer: String?) throws {
        let home = try TemporaryHome()
        let file = home.installer.settingsFile
        home.installer.atMoment = { moment in
            guard moment == .afterWrite else { return }
            if let newer { try? Data(newer.utf8).write(to: file, options: .atomic) } else { unlink(file.path) }
        }
        #expect(problem { try home.installer.install() } == .changedAfterwards)
        #expect(home.settings == newer)
        #expect(home.leftovers.isEmpty)
    }

    /// One change just before our write, another one before or while the first is put back.
    @Test(arguments: [StatusLineInstaller.Moment.otherVersionFound, .beforeSwapBack])
    func newestOfTwoChangesIsInPlaceAndTheOtherIsKept(secondMoment: StatusLineInstaller.Moment) throws {
        let home = try TemporaryHome()
        let first = "{\"theme\": \"first\"}", second = "{\"theme\": \"second\"}"
        let file = home.installer.settingsFile, prepared = home.url.appendingPathComponent("prepared")
        try Data(second.utf8).write(to: prepared)
        home.installer.atMoment = { moment in
            if moment == .beforeWrite { try? Data(first.utf8).write(to: file) }
            if moment == secondMoment { rename(prepared.path, file.path) } // Works only once.
        }
        let found = try #require(problem { try home.installer.install() })
        #expect(home.settings == second)
        #expect(found == .olderVersionKept("settings-kept-1.json"))
        #expect(found.message.contains("settings-kept-1.json"))
        let kept = home.installer.folder.appendingPathComponent("settings-kept-1.json")
        #expect(home.read(kept) == first)
        #expect(home.mode(kept) == 0o600)
        #expect(home.leftovers.isEmpty)
    }

    @Test func newestVersionThatCannotGoBackIsKept() throws {
        let home = try TemporaryHome()
        let file = home.installer.settingsFile, newest = "{\"theme\": \"newest\"}"
        home.installer.atMoment = { moment in
            if moment == .beforeWrite { try? Data(newest.utf8).write(to: file) }
            if moment == .beforeSwapBack { unlink(file.path) }
        }
        let found = try #require(problem { try home.installer.install() })
        #expect(found == .restoreFailed("settings-kept-1.json"))
        #expect(found.message.contains("settings-kept-1.json"))
        #expect(home.read(home.installer.folder.appendingPathComponent("settings-kept-1.json")) == newest)
    }

    /// After a crash the swap file can be the only place that holds someone's version.
    @Test func swapFileFromACrashIsDeletedOnlyWhenItIsInTheBackup() throws {
        let home = try TemporaryHome()
        let swapFile = home.installer.folder.appendingPathComponent(".settings-swap.json")
        try home.installer.install()
        try Data(TemporaryHome.sample.utf8).write(to: swapFile)
        try home.installer.uninstall()
        #expect(!FileManager.default.fileExists(atPath: home.installer.folder.appendingPathComponent("settings-kept-1.json").path))

        for number in 1...2 {
            try Data("{\"number\": \(number)}".utf8).write(to: swapFile)
            try number == 1 ? home.installer.install() : home.installer.uninstall()
        }
        for number in 1...2 {
            #expect(home.read(home.installer.folder.appendingPathComponent("settings-kept-\(number).json")) == "{\"number\": \(number)}")
        }
        #expect(home.leftovers.isEmpty)
    }

    @Test func changeJustBeforeWritingIsKept() throws {
        let home = try TemporaryHome()
        let file = home.installer.settingsFile, newer = "{\n  \"theme\": \"light\"\n}\n"
        home.installer.atMoment = { if $0 == .beforeWrite { try? Data(newer.utf8).write(to: file) } }
        #expect(problem { try home.installer.install() } == .changedMeanwhile)
        #expect(home.settings == newer)
        #expect(home.leftovers.isEmpty)
    }

    @Test func fileThatAppearsJustBeforeWritingIsKept() throws {
        let home = try TemporaryHome(settings: nil)
        let file = home.installer.settingsFile
        home.installer.atMoment = { if $0 == .beforeWrite { try? Data("{\"new\": 1}".utf8).write(to: file) } }
        #expect(problem { try home.installer.install() } == .changedMeanwhile)
        #expect(home.settings == "{\"new\": 1}")
    }

    // MARK: Backup

    @Test func oneEarlierBackupIsKept() throws {
        let home = try homeWithOtherStatusLine()
        let original = try #require(home.settings)
        try home.installer.install()
        let installed = home.settings
        #expect(home.read(home.installer.previousBackup) == nil)

        // The same content again does not push anything out.
        try home.write(original)
        try home.installer.install()
        #expect(home.read(home.installer.backup) == original)
        #expect(home.read(home.installer.previousBackup) == nil)

        try home.installer.uninstall()
        #expect(home.read(home.installer.backup) == installed)
        #expect(home.read(home.installer.previousBackup) == original)
        #expect(home.mode(home.installer.backup) == 0o600)
        #expect(home.mode(home.installer.previousBackup) == 0o600)
    }

    @Test func emptiedSettingsDoNotReplaceTheOnlyGoodBackup() throws {
        let home = try TemporaryHome()
        try home.installer.install()
        try home.write("{}")
        try home.installer.install()
        #expect(home.read(home.installer.backup) == "{}")
        #expect(home.read(home.installer.previousBackup) == TemporaryHome.sample)
    }

    /// As on a full disk: files can be deleted, but no new ones can be written.
    @Test func failedBackupLeavesTheOldOne() throws {
        let home = try TemporaryHome()
        try home.installer.install()
        let installed = home.settings
        let rule = try Process.run(URL(fileURLWithPath: "/bin/chmod"), arguments: ["+a", "everyone deny add_file", home.installer.folder.path])
        rule.waitUntilExit()
        try #require(rule.terminationStatus == 0)
        #expect(problem { try home.installer.uninstall() } == .cannotWriteFolder)
        #expect(home.settings == installed)
        #expect(home.read(home.installer.backup) == TemporaryHome.sample)
    }

    // MARK: Uninstall

    @Test func uninstallGivesTheSameFile() throws {
        let home = try TemporaryHome()
        try home.installer.install()
        try home.installer.uninstall()
        #expect(home.settings == TemporaryHome.sample)
        #expect(home.installer.status() == .notInstalled(.noStatusLine))
        try home.installer.install()
        #expect(home.installer.status() == .installed)
    }

    @Test(arguments: [false, true])
    func uninstallKeepsLaterChanges(hadStatusLine: Bool) throws {
        let home = hadStatusLine ? try homeWithOtherStatusLine() : try TemporaryHome()
        let before = try #require(home.settings)
        try home.installer.install()
        let installed = try #require(home.settings)
        try home.write(installed.replacingOccurrences(of: "\"dark\"", with: "\"light\", \"added\": [1]"))
        try home.installer.uninstall()
        #expect(home.settings == before.replacingOccurrences(of: "\"dark\"", with: "\"light\", \"added\": [1]"))
    }

    /// Versions without the check for doubled keys could save such an entry.
    @Test func uninstallPutsBackAnEarlierEntryWithADoubledKey() throws {
        let home = try homeWithOtherStatusLine()
        let before = try #require(home.settings)
        let doubled = #"{"type": "other", "command": "echo one", "type": "command"}"#
        try home.installer.install()
        try Data(doubled.utf8).write(to: home.installer.savedEntry)
        try home.installer.uninstall()
        #expect(home.settings == before.replacingOccurrences(of: TemporaryHome.otherEntry, with: doubled))
        #expect(home.leftovers.isEmpty)
        #expect(problem { try home.installer.install() } == .doubledKey)
    }

    @Test(arguments: [
        "echo mine",
        #""$HOME/Library/Application Support/JerryUsageBar/bin/jerryusagebar-statusline.sh" | tr a-z A-Z"#,
    ])
    func entryThatIsNoLongerOursIsLeftAlone(command: String) throws {
        let home = try TemporaryHome()
        try home.installer.install()
        let changed = String(decoding: try home.parsed().settingCommand(command), as: UTF8.self)
        try home.write(changed)
        #expect(problem { try home.installer.uninstall() } == .notOurs)
        #expect(problem { try home.installer.update() } == .notOurs)
        #expect(home.settings == changed)
    }

    @Test func damagedSavedEntryChangesNothing() throws {
        let home = try homeWithOtherStatusLine()
        try home.installer.install()
        let installed = home.settings
        try Data("{".utf8).write(to: home.installer.savedEntry)
        #expect(problem { try home.installer.uninstall() } == .savedEntryBroken)
        #expect(home.settings == installed)
    }

    // MARK: The install made by hand, and updates

    @Test func handMadeInstallIsRecognizedAndUpdated() throws {
        let home = try TemporaryHome()
        try home.installByHand()
        #expect(home.installer.status() == .updateAvailable)
        #expect(problem { try home.installer.install() } == .changedMeanwhile)

        try home.installer.update()
        #expect(home.installer.status() == .installed)
        #expect(home.command == StatusLineInstaller.command)
        #expect(try Data(contentsOf: home.installer.script) == TemporaryHome.newScript)
        #expect(try home.runStatusLine(json) == "⛽ Jerry\n")

        try home.installer.uninstall()
        #expect(home.settings == TemporaryHome.sample)
    }

    @Test func halfAnUpdateIsNotCalledUnchanged() throws {
        let home = try TemporaryHome()
        try home.installByHand()
        let installer = StatusLineInstaller(home: home.url, bundledScript: Data("# jerryusagebar-statusline-version: 99\nexit 1\n".utf8))
        let found = try #require(problem { try installer.update() })
        #expect(home.command == StatusLineInstaller.command)
        #expect(found == .onlyEntryUpdated)
        #expect(!found.message.contains("not changed"))
        #expect(installer.status() == .scriptOutdated)
    }

    @Test func handMadeInstallCanBeUninstalledWithoutUpdating() throws {
        let home = try TemporaryHome()
        try home.installByHand()
        try home.installer.uninstall()
        #expect(home.settings == TemporaryHome.sample)
    }

    @Test func handMadeInstallWithTheNewestScriptIsInstalled() throws {
        let home = try TemporaryHome()
        try home.installByHand(script: TemporaryHome.newScript)
        #expect(home.installer.status() == .installed)
    }

    @Test func scriptUpdateDoesNotTouchTheSettings() throws {
        let home = try TemporaryHome()
        try home.installByHand(command: StatusLineInstaller.command)
        let before = try FileManager.default.attributesOfItem(atPath: home.installer.settingsFile.path)
        #expect(home.installer.status() == .scriptOutdated)
        try home.installer.installScript()
        #expect(home.installer.status() == .installed)
        let after = try FileManager.default.attributesOfItem(atPath: home.installer.settingsFile.path)
        #expect(before[.systemFileNumber] as? Int == after[.systemFileNumber] as? Int)
        #expect(before[.modificationDate] as? Date == after[.modificationDate] as? Date)
    }

    @Test func missingScriptIsNoticed() throws {
        let home = try TemporaryHome()
        try home.installer.install()
        try FileManager.default.removeItem(at: home.installer.script)
        #expect(home.installer.status() == .scriptOutdated)
    }

    @Test func newerScriptIsNotReplacedByAnOlderOne() throws {
        let home = try TemporaryHome()
        try home.installByHand(script: Data("# jerryusagebar-statusline-version: 99\n".utf8), command: StatusLineInstaller.command)
        #expect(home.installer.status() == .installed)
    }

    @Test func versionNumbers() {
        #expect(StatusLineInstaller.version(of: TemporaryHome.oldScript) == 1)
        #expect(StatusLineInstaller.version(of: TemporaryHome.newScript) >= 2)
    }

    // MARK: Secrets

    @Test func messagesContainNothingFromTheFile() throws {
        let broken = try TemporaryHome(settings: "{\"API_KEY\": \"\(TemporaryHome.secret)\"")
        let found = try #require(problem { try broken.installer.install() })
        #expect(!found.message.contains(TemporaryHome.secret))
        #expect(!String(describing: found).contains(TemporaryHome.secret))
        #expect(!String(reflecting: broken.installer.status()).contains(TemporaryHome.secret))
    }

    @Test func onlyTheBackupHoldsTheSettings() throws {
        let home = try TemporaryHome()
        try home.installer.install()
        for name in try FileManager.default.subpathsOfDirectory(atPath: home.installer.folder.path) where name != "settings-backup.json" {
            #expect(home.read(home.installer.folder.appendingPathComponent(name))?.contains(TemporaryHome.secret) != true)
        }
    }
}
