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

    /// The closest limit decides.
    init(usage: UsageSnapshot, now: Date) {
        let closest = usage.closestLimit(at: now)?.window

        if usage.hasNoData {
            self = .asleep
        } else if let closest, closest.isAlmostOut {
            self = .empty // also when the other limit has just reset
        } else if [usage.session, usage.week].contains(where: { $0?.hasReset(at: now) == true }) {
            self = .refueled
        } else {
            self = (closest?.percent ?? 0) >= 50 ? .busy : .calm
        }
    }
}
