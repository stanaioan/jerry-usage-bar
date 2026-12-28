import Foundation

/// Turns numbers and dates into the short texts that JerryUsageBar shows.
enum UsageText {
    static let waitingForNewData = "Reset, waiting for new data"

    /// "49%", or "–" when the percentage is not known.
    static func menuBar(_ usage: UsageSnapshot, setting: MenuBarSetting, now: Date) -> String {
        usage.chosen(by: setting).closestLimit(at: now).map { "\($0.window.percent)%" } ?? "–"
    }

    /// What VoiceOver says: "JerryUsageBar, week 49% used". The setting is nil until the status line is installed.
    static func spokenMenuBar(_ usage: UsageSnapshot, setting: MenuBarSetting?, now: Date) -> String {
        guard let setting else { return "JerryUsageBar, not connected to Claude Code yet" }
        let usage = usage.chosen(by: setting)
        if let limit = usage.closestLimit(at: now) {
            return "JerryUsageBar, \(limit.name) \(limit.window.percent)% used"
        }
        if usage.hasNoData { return "JerryUsageBar, no data yet" }
        let reset = [usage.session.map { _ in "session" }, usage.week.map { _ in "week" }].compactMap { $0 }
        return "JerryUsageBar, \(reset.joined(separator: " and ")) reset, waiting for new data"
    }

    /// "Resets in 2h 15m", or "Resets in 3d 4h" when more than 24 hours are left.
    static func resets(at date: Date, now: Date) -> String {
        let secondsLeft = date.timeIntervalSince(now)
        guard secondsLeft > 0 else { return waitingForNewData }

        // Round up, so a limit never looks closer to its reset than it is.
        let minutes = Int((secondsLeft / 60).rounded(.up))
        if minutes > 24 * 60 {
            let hours = (minutes + 59) / 60
            return "Resets in " + join(hours / 24, "d", hours % 24, "h")
        }
        return "Resets in " + join(minutes / 60, "h", minutes % 60, "m")
    }

    /// "Updated 2 min ago"
    static func updated(at date: Date, now: Date) -> String {
        let minutes = Int(now.timeIntervalSince(date) / 60)
        switch minutes {
        case ..<1: return "Updated just now"
        case ..<60: return "Updated \(minutes) min ago"
        case ..<(24 * 60): return "Updated \(minutes / 60)h ago"
        default: return "Updated \(minutes / (24 * 60))d ago"
        }
    }

    /// "You're outrunning the snail. At this pace, empty in about 40m."
    static func outrunning(emptyIn seconds: TimeInterval) -> String {
        // In steps of 5 minutes, and from one day on in full hours: it is only a guess.
        let minutes = max(5, Int((seconds / 300).rounded()) * 5), hours = Int((seconds / 3600).rounded())
        let time = minutes < 24 * 60 ? join(minutes / 60, "h", minutes % 60, "m") : join(hours / 24, "d", hours % 24, "h")
        return "You're outrunning the snail. At this pace, empty in about \(time)."
    }

    /// Leaves out a part that is zero: "45m", "2h", "2h 15m".
    private static func join(_ big: Int, _ bigUnit: String, _ small: Int, _ smallUnit: String) -> String {
        if big == 0 { return "\(small)\(smallUnit)" }
        if small == 0 { return "\(big)\(bigUnit)" }
        return "\(big)\(bigUnit) \(small)\(smallUnit)"
    }
}
