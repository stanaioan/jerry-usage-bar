import Observation
import ServiceManagement

/// The part of SMAppService that "Open at login" needs. The real one is only in JerryUsageBarApp.swift,
/// so the tests cannot register a login item.
protocol LoginItemService {
    var status: SMAppService.Status { get }
    func register() throws
    func unregister() throws
}

/// "Open at login". Only macOS knows whether it is on, so nothing is saved here.
@Observable
final class LoginItem {
    private(set) var status: SMAppService.Status
    private(set) var problem: String?

    @ObservationIgnored private let service: LoginItemService

    init(service: LoginItemService) {
        self.service = service
        status = service.status
    }

    var isOn: Bool { status == .enabled }
    /// macOS has the app in its list, but does not open it until the user allows that in System Settings.
    var needsApproval: Bool { status == .requiresApproval }

    func refresh() {
        status = service.status
        problem = nil
    }

    /// What counts is what macOS says afterwards. An error alone can also mean that nothing had to change.
    func turn(on: Bool) {
        var failure: Error?
        do {
            if on { try service.register() } else { try service.unregister() }
        } catch { failure = error }
        refresh()

        let hasFailed = on ? !isOn && !needsApproval : isOn || (needsApproval && failure != nil)
        guard hasFailed else { return }
        let code = failure.map { " (error \(($0 as NSError).code))" } ?? ""
        problem = "macOS could not turn this \(on ? "on" : "off")\(code)."
    }
}
