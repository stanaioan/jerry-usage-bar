import Foundation

/// The race between a limit and the clock. The snail is the clock, the bar is the usage.
/// While the snail is ahead, all is well.
struct SnailRace: Equatable {
    static let sessionLength: TimeInterval = 5 * 3600
    static let weekLength: TimeInterval = 7 * 24 * 3600

    /// Where the snail is: the part of the time that has passed, 0...1.
    let position: Double
    /// Seconds until the limit is used up at the current pace. Nil when there is nothing to warn about.
    private(set) var emptyIn: TimeInterval?

    /// Nil after the reset, and when the reset is so far away that a clock must be wrong.
    init?(_ window: UsageWindow, length: TimeInterval, now: Date) {
        let left = window.resetsAt.timeIntervalSince(now)
        guard !window.hasReset(at: now), left <= length else { return nil }
        let elapsed = length - left
        position = elapsed / length

        // Too early to say anything about the pace, or already empty.
        guard elapsed >= 0.15 * length, (10..<100).contains(window.percent) else { return }
        // What is left, divided by the pace: percent used / elapsed time.
        let secondsToEmpty = Double(100 - window.percent) * elapsed / Double(window.percent)
        if left - secondsToEmpty > 0.05 * length { emptyIn = secondsToEmpty }
    }

    /// Both races. Only the limit that runs out first keeps its warning.
    static func both(_ usage: UsageSnapshot, now: Date) -> (session: SnailRace?, week: SnailRace?) {
        var session = usage.session.flatMap { SnailRace($0, length: sessionLength, now: now) }
        var week = usage.week.flatMap { SnailRace($0, length: weekLength, now: now) }
        if let sessionEmpty = session?.emptyIn, let weekEmpty = week?.emptyIn {
            if sessionEmpty <= weekEmpty { week?.emptyIn = nil } else { session?.emptyIn = nil }
        }
        return (session, week)
    }
}
