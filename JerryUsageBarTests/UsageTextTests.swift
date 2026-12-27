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
