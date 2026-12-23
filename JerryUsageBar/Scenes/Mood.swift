import Foundation

/// How Jerry feels, chosen from the usage limits.
enum Mood: String, CaseIterable, Identifiable {
    /// Under 50% used.
    case calm = "Calm"
    /// 50-89% used.
    case busy = "Busy"
    /// 90% used or more.
    case empty = "Empty"
    /// A limit has reset, and there are no new numbers yet.
    case refueled = "Refueled"
    /// No data at all.
    case asleep = "Asleep"

    var id: Self { self }

    /// The higher of session and week decides.
    init(usage: UsageSnapshot, now: Date) {
        let windows = [usage.session, usage.week].compactMap { $0 }
        // After its reset the old percentage of a limit is no longer true.
        let highest = windows.filter { !$0.hasReset(at: now) }.map(\.percent).max()

        if windows.isEmpty {
            self = .asleep
        } else if windows.contains(where: { !$0.hasReset(at: now) && $0.isAlmostOut }) {
            self = .empty // also when the other limit has just reset
        } else if windows.contains(where: { $0.hasReset(at: now) }) {
            self = .refueled
        } else {
            self = (highest ?? 0) >= 50 ? .busy : .calm
        }
    }
}
