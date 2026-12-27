import Foundation
import Testing

struct SetupModelTests {
    @Test func nothingChangesBeforeTheConfirmation() async throws {
        let home = try TemporaryHome()
        let setup = SetupModel(installer: home.installer)
        await setup.start()
        #expect(setup.needsInstall)
        setup.ask(.install)
        #expect(home.settings == TemporaryHome.sample)
        setup.cancel()
        await setup.confirm()
        #expect(home.settings == TemporaryHome.sample)
        #expect(!FileManager.default.fileExists(atPath: home.installer.folder.path))
    }

    @Test func installThenUninstall() async throws {
        let home = try TemporaryHome()
        let setup = SetupModel(installer: home.installer)
        setup.ask(.install)
        await setup.confirm()
        #expect(setup.status == .installed && setup.canUninstall && setup.question == nil && setup.problem == nil)
        setup.ask(.uninstall)
        #expect(setup.status == .installed)
        await setup.confirm()
        #expect(setup.needsInstall && !setup.canUninstall)
        #expect(home.settings == TemporaryHome.sample)
    }

    @Test func handMadeInstallIsNotChangedWithoutAsking() async throws {
        let home = try TemporaryHome()
        try home.installByHand()
        let before = home.settings
        let setup = SetupModel(installer: home.installer)
        await setup.start()
        #expect(setup.status == .updateAvailable && setup.canUninstall && !setup.needsInstall)
        #expect(home.settings == before)
        #expect(try Data(contentsOf: home.installer.script) == TemporaryHome.oldScript)
    }

    @Test func olderScriptIsReplacedAtStart() async throws {
        let home = try TemporaryHome()
        try home.installByHand(command: StatusLineInstaller.command)
        let setup = SetupModel(installer: home.installer)
        await setup.start()
        #expect(setup.status == .installed)
        #expect(try Data(contentsOf: home.installer.script) == TemporaryHome.newScript)
    }

    /// The app calls start() again whenever the popover opens.
    @Test func scriptDeletedWhileRunningIsPutBack() async throws {
        let home = try TemporaryHome()
        try home.installer.install()
        let setup = SetupModel(installer: home.installer)
        await setup.start()
        try FileManager.default.removeItem(at: home.installer.folder)
        await setup.start()
        #expect(setup.status == .installed && setup.problem == nil)
        #expect(try Data(contentsOf: home.installer.script) == TemporaryHome.newScript)
    }

    /// The app calls start() again whenever the popover opens.
    @Test func disabledHooksAreNoticedAndLeftAlone() async throws {
        let home = try TemporaryHome(settings: #"{"disableAllHooks": true}"#)
        let setup = SetupModel(installer: home.installer)
        await setup.start()
        #expect(setup.needsInstall && !setup.hooksAreOff) // nothing of ours to run yet
        setup.ask(.install)
        await setup.confirm()
        #expect(setup.status == .installed && setup.hooksAreOff)

        let on = try #require(home.settings)
        #expect(on.contains(#""disableAllHooks": true"#))
        try home.write(on.replacingOccurrences(of: "true", with: "false"))
        await setup.start()
        #expect(!setup.hooksAreOff)
        try home.write(on)
        await setup.start()
        #expect(setup.hooksAreOff && home.settings == on)
    }

    @Test func problemsAreShown() async throws {
        let home = try TemporaryHome()
        let setup = SetupModel(installer: home.installer)
        setup.ask(.install)
        try home.write("{")
        await setup.confirm()
        #expect(setup.problem == .notJSON)
        #expect(setup.status == .unavailable(.notJSON))
        #expect(home.settings == "{")
    }
}
