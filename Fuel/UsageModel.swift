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
}
