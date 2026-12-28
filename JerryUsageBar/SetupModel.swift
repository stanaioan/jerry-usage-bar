import Foundation
import Observation

nonisolated enum SetupAction: Sendable { case install, update, uninstall }

/// Connects the installer to the popover. Nothing in settings.json changes before `confirm()`.
@Observable
final class SetupModel {
    private(set) var status: SetupStatus
    /// JerryUsageBar is installed, but a setting keeps Claude Code from running it.
    private(set) var hooksAreOff = false
    private(set) var isWorking = false
    private(set) var problem: SetupProblem?
    /// What the popover is asking about right now.
    private(set) var question: SetupAction?

    /// Nil only in tests that do not need it.
    let loginItem: LoginItem?
    @ObservationIgnored private let installer: StatusLineInstaller

    init(installer: StatusLineInstaller, loginItem: LoginItem? = nil) {
        self.installer = installer
        self.loginItem = loginItem
        status = installer.status()
    }

    var needsInstall: Bool { if case .notInstalled = status { true } else { false } }
    var canUninstall: Bool { [.installed, .scriptOutdated, .updateAvailable].contains(status) }
    /// Why JerryUsageBar cannot work with settings.json at all.
    var blocker: SetupProblem? { if case .unavailable(let problem) = status { problem } else { nil } }
    var hasEarlierStatusLine: Bool { installer.hasSavedEntry }

    /// The menu bar setting that counts now. Nil until the status line is installed: then Jerry shows that the app is open.
    /// When settings.json cannot be used, only numbers tell that it was installed.
    func menuBar(_ chosen: MenuBarSetting, usage: UsageSnapshot) -> MenuBarSetting? {
        needsInstall || (blocker != nil && usage.hasNoData) ? nil : chosen
    }

    /// Looks again and replaces an older or missing script. That stays within JerryUsageBar's own folder, so it does not ask.
    func start() async {
        refresh()
        if status == .scriptOutdated, !isWorking { await run { try $0.installScript() } }
    }

    func refresh() {
        guard !isWorking else { return }
        status = installer.status()
        hooksAreOff = !needsInstall && installer.hooksAreOff
    }

    func ask(_ action: SetupAction) {
        problem = nil
        question = action
    }

    func cancel() {
        question = nil
        problem = nil
    }

    func confirm() async {
        guard let action = question, !isWorking else { return }
        await run {
            switch action {
            case .install: try $0.install()
            case .update: try $0.update()
            case .uninstall: try $0.uninstall()
            }
        }
        // Also when the status line could not be removed, so that nothing is left behind.
        if action == .uninstall, let loginItem {
            loginItem.turn(on: false)
            if loginItem.problem != nil, problem == nil { problem = .loginItemStays }
        }
        question = nil
    }

    private func run(_ work: @escaping @Sendable (StatusLineInstaller) throws -> Void) async {
        isWorking = true
        problem = await Task.detached { [installer] () -> SetupProblem? in
            do {
                try work(installer)
                return nil
            } catch {
                return error as? SetupProblem ?? .cannotWrite
            }
        }.value
        isWorking = false
        refresh()
    }
}
