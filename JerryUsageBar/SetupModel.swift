import Foundation
import Observation

nonisolated enum SetupAction: Sendable { case install, update, uninstall }

/// Connects the installer to the popover. Nothing in settings.json changes before `confirm()`.
@Observable
final class SetupModel {
    private(set) var status: SetupStatus
    private(set) var isWorking = false
    private(set) var problem: SetupProblem?
    /// What the popover is asking about right now.
    private(set) var question: SetupAction?

    @ObservationIgnored private let installer: StatusLineInstaller

    init(installer: StatusLineInstaller) {
        self.installer = installer
        status = installer.status()
    }

    var needsInstall: Bool { if case .notInstalled = status { true } else { false } }
    var canUninstall: Bool { [.installed, .scriptOutdated, .updateAvailable].contains(status) }
    /// Why JerryUsageBar cannot work with settings.json at all.
    var blocker: SetupProblem? { if case .unavailable(let problem) = status { problem } else { nil } }
    var hasEarlierStatusLine: Bool { installer.hasSavedEntry }

    /// Looks again and replaces an older or missing script. That stays within JerryUsageBar's own folder, so it does not ask.
    func start() async {
        refresh()
        if status == .scriptOutdated, !isWorking { await run { try $0.installScript() } }
    }

    func refresh() {
        if !isWorking { status = installer.status() }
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
