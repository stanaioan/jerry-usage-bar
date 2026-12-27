import Foundation
import Testing

struct UsageTextTests {
    private let now = Date(timeIntervalSince1970: 1_900_000_000)

    @Test(arguments: [
        (1.0, "1m"), (45 * 60, "45m"), (3600, "1h"), (2 * 3600 + 15 * 60, "2h 15m"),
        (24 * 3600, "24h"), (24 * 3600 + 60, "1d 1h"), (76 * 3600, "3d 4h"), (76 * 3600 + 60, "3d 5h"), (95 * 3600 + 60, "4d"),
    ] as [(Double, String)])
    func countdown(seconds: Double, text: String) {
        #expect(UsageText.resets(at: now + seconds, now: now) == "Resets in " + text)
    }

    @Test(arguments: [
        (-5.0, "just now"), (59, "just now"), (120, "2 min ago"), (3 * 3600, "3h ago"), (48 * 3600, "2d ago"),
    ] as [(Double, String)])
    func updated(seconds: Double, text: String) {
        #expect(UsageText.updated(at: now - seconds, now: now) == "Updated " + text)
    }

    /// Steps of 5 minutes, never below 5, and full hours from one day on.
    @Test(arguments: [
        (0.0, "5m"), (449, "5m"), (450, "10m"), (2400, "40m"), (3449, "55m"), (3450, "1h"), (2 * 3600 + 14 * 60, "2h 15m"),
        (24 * 3600 - 151, "23h 55m"), (24 * 3600 - 150, "1d"), (24 * 3600, "1d"),
        (30 * 3600 - 1801, "1d 5h"), (30 * 3600 - 1800, "1d 6h"), (30 * 3600 + 1799, "1d 6h"), (48 * 3600, "2d"),
    ] as [(Double, String)])
    func outrunning(seconds: Double, text: String) {
        #expect(UsageText.outrunning(emptyIn: seconds) == "You're outrunning the snail. At this pace, empty in about \(text).")
    }

    @Test func almostOutStartsAt90() {
        #expect(!UsageWindow(percent: 89.4, resetsAt: now).isAlmostOut)
        #expect(UsageWindow(percent: 90, resetsAt: now).isAlmostOut)
    }

    @Test func menuBarShowsPercentageUntilTheReset() {
        let usage = UsageSnapshot(session: UsageWindow(percent: 42, resetsAt: now + 1))
        #expect(UsageText.menuBar(usage, setting: .session, now: now) == "42%")
        #expect(UsageText.menuBar(UsageSnapshot(), setting: .session, now: now) == "–")
    }

    @Test(arguments: [0.0, 1, 86_400])
    func passedResetTimeNeverShowsANumber(secondsAgo: Double) {
        let session = UsageWindow(percent: 42, resetsAt: now - secondsAgo)
        #expect(session.hasReset(at: now))
        #expect(UsageText.menuBar(UsageSnapshot(session: session), setting: .session, now: now) == "–")
        #expect(UsageText.resets(at: session.resetsAt, now: now) == "Reset, waiting for new data")
    }
}
