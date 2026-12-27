import Foundation
import Testing

struct SnailRaceTests {
    private nonisolated static let session = 5 * 3600.0, week = 7 * 86_400.0
    private let now = Date(timeIntervalSince1970: 1_900_000_000)
    private let twoDays = 2 * 86_400.0

    /// A limit that started `elapsed` seconds ago.
    private func window(_ percent: Double, elapsed: Double, of length: Double) -> UsageWindow {
        UsageWindow(percent: percent, resetsAt: now - elapsed + length)
    }

    private func race(_ percent: Double, elapsed: Double, of length: Double = session) -> SnailRace? {
        SnailRace(window(percent, elapsed: elapsed, of: length), length: length, now: now)
    }

    // MARK: The snail

    @Test(arguments: [session, week])
    func theSnailGoesFromStartToEnd(length: Double) {
        #expect(race(50, elapsed: 0, of: length)?.position == 0)
        #expect(race(50, elapsed: length / 4, of: length)?.position == 0.25)
        #expect(race(50, elapsed: length / 2, of: length)?.position == 0.5)
        let end = race(50, elapsed: length - 1, of: length)?.position ?? 0
        #expect(end > 0.999 && end < 1)
    }

    @Test(arguments: [0.0, 1, 86_400])
    func noSnailAndNoWarningAfterTheReset(secondsAgo: Double) {
        #expect(race(60, elapsed: Self.session + secondsAgo) == nil)
        #expect(race(60, elapsed: Self.week + secondsAgo, of: Self.week) == nil)
    }

    /// The reset is further away than the limit lasts.
    @Test(arguments: [1, 3600, 86_400 * 365] as [Double])
    func noSnailAndNoWarningWithAWrongClock(secondsTooEarly: Double) {
        #expect(race(60, elapsed: -secondsTooEarly) == nil)
        #expect(race(60, elapsed: -secondsTooEarly, of: Self.week) == nil)
    }

    // MARK: The warning

    @Test func theWarningSaysWhenTheLimitRunsOut() {
        #expect(race(60, elapsed: 3600)?.emptyIn == 2400)
        #expect(race(50, elapsed: twoDays, of: Self.week)?.emptyIn == twoDays)
    }

    @Test func noWarningWhileTheSnailIsAhead() {
        #expect(race(38, elapsed: 205 * 60)?.emptyIn == nil)
        #expect(race(0, elapsed: 3600)?.emptyIn == nil)
        #expect(race(0, elapsed: 0)?.emptyIn == nil)
    }

    @Test(arguments: [session, week])
    func atLeast15PercentOfTheTimeHasPassed(length: Double) {
        #expect(race(50, elapsed: 0.15 * length - 1, of: length)?.emptyIn == nil)
        #expect(race(50, elapsed: 0.15 * length, of: length)?.emptyIn != nil)
    }

    /// After 15% of the time, 10% used is still a slow pace. So the first warning comes at 16%.
    @Test func atLeast10PercentIsUsed() {
        for percent in [9.0, 10, 15] { #expect(race(percent, elapsed: 0.15 * Self.session)?.emptyIn == nil) }
        #expect(race(16, elapsed: 0.15 * Self.session)?.emptyIn != nil)
    }

    @Test func lessThan100PercentIsUsed() {
        #expect(race(99, elapsed: 3600)?.emptyIn != nil)
        #expect(race(100, elapsed: 3600)?.emptyIn == nil)
        #expect(race(99.5, elapsed: 3600)?.emptyIn == nil) // the same rounding as the number on screen
    }

    /// 40% used after 38% of the time: empty after 95% of it.
    @Test(arguments: [session, week])
    func emptyMoreThan5PercentBeforeTheReset(length: Double) {
        #expect(race(40, elapsed: 0.38 * length, of: length)?.emptyIn == nil)
        #expect(race(40, elapsed: 0.38 * length + 1, of: length)?.emptyIn == nil)
        #expect(race(40, elapsed: 0.38 * length - 1, of: length)?.emptyIn != nil)
    }

    // MARK: Both limits

    private func both(session: UsageWindow?, week: UsageWindow?) -> (session: SnailRace?, week: SnailRace?) {
        SnailRace.both(UsageSnapshot(session: session, week: week), now: now)
    }

    @Test func onlyTheLimitThatRunsOutFirstWarns() {
        let fastSession = window(60, elapsed: 3600, of: Self.session) // empty in 40m
        let slowWeek = window(50, elapsed: twoDays, of: Self.week) // empty in 2d
        #expect(both(session: fastSession, week: slowWeek).session?.emptyIn == 2400)
        #expect(both(session: fastSession, week: slowWeek).week?.emptyIn == nil)
        #expect(both(session: fastSession, week: slowWeek).week?.position == 2.0 / 7) // the snail stays

        let fastWeek = window(99, elapsed: 0.2 * Self.week, of: Self.week) // empty in 20m
        #expect(both(session: fastSession, week: fastWeek).session?.emptyIn == nil)
        #expect(both(session: fastSession, week: fastWeek).session?.position == 0.2)
        #expect(both(session: fastSession, week: fastWeek).week?.emptyIn != nil)
    }

    @Test func aLimitWithoutAWarningDoesNotHideTheOtherOne() {
        let calmSession = window(10, elapsed: 3600, of: Self.session)
        let resetSession = window(60, elapsed: Self.session, of: Self.session)
        let week = window(50, elapsed: twoDays, of: Self.week)
        #expect(both(session: calmSession, week: week).week?.emptyIn == twoDays)
        #expect(both(session: resetSession, week: week).week?.emptyIn == twoDays)
        #expect(both(session: resetSession, week: week).session == nil)
    }

    @Test func oneLimitCanBeMissing() {
        let session = window(60, elapsed: 3600, of: Self.session)
        let week = window(50, elapsed: twoDays, of: Self.week)
        #expect(both(session: session, week: nil).session?.emptyIn == 2400)
        #expect(both(session: session, week: nil).week == nil)
        #expect(both(session: nil, week: week).week?.emptyIn == twoDays)
        #expect(both(session: nil, week: week).session == nil)
        #expect(both(session: nil, week: nil) == (nil, nil))
    }
}
