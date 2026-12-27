import Foundation

/// One usage limit: how much is used and when it starts again from zero.
struct UsageWindow: Equatable {
    /// Whole percent, always 0...100.
    let percent: Int
    let resetsAt: Date

    init(percent: Double, resetsAt: Date) {
        self.percent = Int(min(max(percent, 0), 100).rounded())
        self.resetsAt = resetsAt
    }

    var isAlmostOut: Bool { percent >= 90 }

    /// After the reset time the old percentage is no longer true, and the new one is unknown.
    func hasReset(at now: Date) -> Bool { resetsAt <= now }
}

/// Everything the views know. Any part can be missing.
struct UsageSnapshot: Equatable {
    var session: UsageWindow?
    var week: UsageWindow?
    var updatedAt: Date?

    var hasNoData: Bool { session == nil && week == nil }

    /// A limit that has not reset, so its percentage is true right now.
    typealias KnownLimit = (name: String, window: UsageWindow)

    /// The limit with the highest percentage, nil when no percentage is known.
    /// Both "Closest limit" in the menu bar and Jerry's mood come from here, so they always agree.
    func closestLimit(at now: Date) -> KnownLimit? {
        [known(session, "session", at: now), known(week, "week", at: now)]
            .compactMap { $0 }
            .max { $0.window.percent < $1.window.percent }
    }

    /// What the menu bar looks at: only the chosen limit, even after its reset. Both when there is no such limit.
    func chosen(by setting: MenuBarSetting) -> UsageSnapshot {
        switch setting {
        case .session where session != nil: UsageSnapshot(session: session)
        case .week where week != nil: UsageSnapshot(week: week)
        default: self
        }
    }

    private func known(_ window: UsageWindow?, _ name: String, at now: Date) -> KnownLimit? {
        guard let window, !window.hasReset(at: now) else { return nil }
        return (name, window)
    }
}
