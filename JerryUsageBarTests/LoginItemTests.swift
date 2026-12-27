import Foundation
import ServiceManagement
import Testing

/// Plays macOS. No real login item is ever read, registered or removed.
final class FakeLoginItemService: LoginItemService {
    var status: SMAppService.Status
    /// What a call throws, and the status it leaves behind. Nil leaves the status as it was.
    var error: Int?
    var next: SMAppService.Status?
    private(set) var calls: [String] = []

    init(_ status: SMAppService.Status, error: Int? = nil, next: SMAppService.Status? = nil) {
        (self.status, self.error, self.next) = (status, error, next)
    }

    func register() throws { try answer("register") }
    func unregister() throws { try answer("unregister") }

    private func answer(_ call: String) throws {
        calls.append(call)
        if let next { status = next }
        if let error { throw NSError(domain: "made up", code: error) }
    }
}

struct LoginItemTests {
    @Test(arguments: [.notFound, .notRegistered, .requiresApproval, .enabled] as [SMAppService.Status])
    func lookingNeverChangesAnything(status: SMAppService.Status) async throws {
        let service = FakeLoginItemService(status)
        let login = LoginItem(service: service)
        login.refresh()
        let setup = SetupModel(installer: try TemporaryHome().installer, loginItem: login)
        await setup.start()
        #expect(service.calls.isEmpty)
        #expect(login.isOn == (status == .enabled) && login.needsApproval == (status == .requiresApproval) && login.problem == nil)
    }

    @Test func onAndOff() {
        let service = FakeLoginItemService(.notFound, next: .enabled)
        let login = LoginItem(service: service)
        login.turn(on: true)
        #expect(login.isOn && login.problem == nil)
        service.next = .notRegistered
        login.turn(on: false)
        #expect(!login.isOn && login.problem == nil)
        #expect(service.calls == ["register", "unregister"])
    }

    @Test func changesInSystemSettingsAreSeen() {
        let service = FakeLoginItemService(.enabled)
        let login = LoginItem(service: service)
        service.status = .requiresApproval
        login.refresh()
        #expect(!login.isOn && login.needsApproval)
        service.status = .enabled
        login.refresh()
        #expect(login.isOn && !login.needsApproval)
    }

    @Test(arguments: [nil, kSMErrorLaunchDeniedByUser])
    func approvalIsNotAnError(error: Int?) {
        let login = LoginItem(service: FakeLoginItemService(.notRegistered, error: error, next: .requiresApproval))
        login.turn(on: true)
        #expect(!login.isOn && login.needsApproval && login.problem == nil)
    }

    @Test func failuresPutTheSwitchBack() {
        let service = FakeLoginItemService(.notFound, error: kSMErrorInvalidSignature)
        let login = LoginItem(service: service)
        login.turn(on: true)
        #expect(!login.isOn && login.problem == "macOS could not turn this on (error 3).")

        service.status = .enabled
        login.turn(on: false)
        #expect(login.isOn && login.problem == "macOS could not turn this off (error 3).")
        login.refresh()
        #expect(login.problem == nil)
    }

    /// macOS says yes, but the status says no.
    @Test func successWithoutEffectIsAFailure() {
        let login = LoginItem(service: FakeLoginItemService(.notFound))
        login.turn(on: true)
        #expect(!login.isOn && login.problem == "macOS could not turn this on.")
    }

    @Test func alreadyDoneIsNotAFailure() {
        let on = LoginItem(service: FakeLoginItemService(.notRegistered, error: kSMErrorAlreadyRegistered, next: .enabled))
        on.turn(on: true)
        #expect(on.isOn && on.problem == nil)
        let off = LoginItem(service: FakeLoginItemService(.enabled, error: kSMErrorJobNotFound, next: .notRegistered))
        off.turn(on: false)
        #expect(!off.isOn && off.problem == nil)
    }

    // MARK: - Uninstall

    private func uninstall(_ service: FakeLoginItemService, from home: TemporaryHome) async -> SetupModel {
        let setup = SetupModel(installer: home.installer, loginItem: LoginItem(service: service))
        setup.ask(.uninstall)
        #expect(service.calls.isEmpty) // not before the confirmation
        await setup.confirm()
        return setup
    }

    @Test(arguments: [.enabled, .requiresApproval] as [SMAppService.Status])
    func uninstallTurnsItOff(status: SMAppService.Status) async throws {
        let home = try TemporaryHome()
        try home.installer.install()
        let service = FakeLoginItemService(status, next: .notRegistered)
        let setup = await uninstall(service, from: home)
        #expect(setup.needsInstall && setup.problem == nil)
        #expect(service.calls == ["unregister"] && service.status == .notRegistered)
    }

    @Test func uninstallWhenItWasNeverOn() async throws {
        let home = try TemporaryHome()
        try home.installer.install()
        let setup = await uninstall(FakeLoginItemService(.notFound, error: kSMErrorJobNotFound), from: home)
        #expect(setup.needsInstall && setup.problem == nil)
    }

    @Test(arguments: [.enabled, .requiresApproval] as [SMAppService.Status])
    func uninstallSaysWhenItStays(status: SMAppService.Status) async throws {
        let home = try TemporaryHome()
        try home.installer.install()
        let setup = await uninstall(FakeLoginItemService(status, error: kSMErrorInternalFailure), from: home)
        #expect(setup.needsInstall && setup.problem == .loginItemStays)
    }

    /// "The status line is removed" would not be true here. The switch still shows that it is on.
    @Test func whenBothFailTheStatusLineComesFirst() async throws {
        let home = try TemporaryHome(settings: "{")
        let setup = await uninstall(FakeLoginItemService(.enabled, error: kSMErrorInternalFailure), from: home)
        #expect(setup.problem == .notJSON && setup.loginItem?.isOn == true)
    }

    @Test func uninstallTurnsItOffEvenWhenTheStatusLineStays() async throws {
        let home = try TemporaryHome(settings: "{")
        let service = FakeLoginItemService(.enabled, next: .notRegistered)
        let setup = await uninstall(service, from: home)
        #expect(setup.problem == .notJSON && service.status == .notRegistered)
        #expect(home.settings == "{")
    }

    @Test func installAndUpdateLeaveItAlone() async throws {
        let home = try TemporaryHome()
        let service = FakeLoginItemService(.notFound)
        let setup = SetupModel(installer: home.installer, loginItem: LoginItem(service: service))
        setup.ask(.install)
        await setup.confirm()
        setup.ask(.update)
        await setup.confirm()
        #expect(setup.status == .installed && service.calls.isEmpty)
    }
}
