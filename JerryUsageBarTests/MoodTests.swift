import Foundation
import Testing

struct MoodTests {
    private let now = Date(timeIntervalSince1970: 1_900_000_000)

    /// Percentages; nil is a missing limit. A limit resets in an hour, or did so an hour ago.
    private func mood(session: Double?, week: Double?, sessionReset: Bool = false, weekReset: Bool = false) -> Mood {
        func window(_ percent: Double?, _ hasReset: Bool) -> UsageWindow? {
            percent.map { UsageWindow(percent: $0, resetsAt: now + (hasReset ? -3600 : 3600)) }
        }
        return Mood(usage: UsageSnapshot(session: window(session, sessionReset), week: window(week, weekReset)), now: now)
    }

    @Test(arguments: [
        (0, .calm), (49, .calm), (50, .busy), (89, .busy), (90, .empty), (100, .empty),
        (49.4, .calm), (49.5, .busy), (89.4, .busy), (89.5, .empty), // the same rounding as the number on screen
    ] as [(Double, Mood)])
    func limits(percent: Double, expected: Mood) {
        #expect(mood(session: percent, week: 0) == expected)
        #expect(mood(session: 0, week: percent) == expected)
        #expect(mood(session: percent, week: nil) == expected)
        #expect(mood(session: nil, week: percent) == expected)
    }

    @Test func theHigherLimitDecides() {
        #expect(mood(session: 10, week: 60) == .busy)
        #expect(mood(session: 95, week: 60) == .empty)
    }

    @Test func noDataMeansAsleep() {
        #expect(mood(session: nil, week: nil) == .asleep)
    }

    @Test func aPassedResetMeansRefueled() {
        #expect(mood(session: 100, week: 8, sessionReset: true) == .refueled)
        #expect(mood(session: 20, week: 95, weekReset: true) == .refueled)
        #expect(mood(session: 100, week: 100, sessionReset: true, weekReset: true) == .refueled)
        #expect(mood(session: 100, week: nil, sessionReset: true) == .refueled)
    }

    @Test func noPartyWhileTheOtherLimitIsAlmostUsedUp() {
        #expect(mood(session: 100, week: 95, sessionReset: true) == .empty)
        #expect(mood(session: 100, week: 89, sessionReset: true) == .refueled)
    }

    @Test func theResetCountsFromItsExactSecond() {
        let usage = UsageSnapshot(session: UsageWindow(percent: 70, resetsAt: now))
        #expect(Mood(usage: usage, now: now - 1) == .busy)
        #expect(Mood(usage: usage, now: now) == .refueled)
    }
}
