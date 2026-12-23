import Foundation
import Testing

struct HolidayTests {
    private let bucharest = TimeZone(identifier: "Europe/Bucharest")!

    private func date(_ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0, _ second: Int = 0, in zone: TimeZone) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        // December belongs to the winter of 2026, everything else to the year after.
        let year = month >= 11 ? 2026 : 2027
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second))!
    }

    /// From the first to the last second of each day.
    @Test(arguments: [
        (11, 30, false), (12, 1, true), (12, 31, true), (1, 1, true), (1, 2, false),
    ])
    func days(month: Int, day: Int, expected: Bool) {
        #expect(Holiday.isOn(at: date(month, day, 0, in: bucharest), in: bucharest) == expected)
        #expect(Holiday.isOn(at: date(month, day, 12, in: bucharest), in: bucharest) == expected)
        #expect(Holiday.isOn(at: date(month, day, 23, 59, 59, in: bucharest), in: bucharest) == expected)
    }

    @Test func notInTheRestOfTheYear() {
        for month in 2...11 {
            #expect(!Holiday.isOn(at: date(month, 1, 12, in: bucharest), in: bucharest))
        }
    }

    /// At the same moment it can already be December in one place and still November in another.
    @Test func theLocalDateDecides() {
        let honolulu = TimeZone(identifier: "Pacific/Honolulu")!, auckland = TimeZone(identifier: "Pacific/Auckland")!
        let noon = date(11, 30, 12, in: TimeZone(identifier: "UTC")!)
        #expect(Holiday.isOn(at: noon, in: auckland))
        #expect(!Holiday.isOn(at: noon, in: honolulu))
    }
}
