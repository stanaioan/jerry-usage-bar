import Foundation

/// From December 1 to January 1 Jerry wears a Santa hat, and it snows outdoors.
enum Holiday {
    /// The local date decides. The months are always January to December, even if the Mac
    /// shows another calendar.
    static func isOn(at date: Date, in timeZone: TimeZone = .autoupdatingCurrent) -> Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let today = calendar.dateComponents([.month, .day], from: date)
        return today.month == 12 || (today.month == 1 && today.day == 1)
    }
}
