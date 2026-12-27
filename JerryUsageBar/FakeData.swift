#if DEBUG
import SwiftUI

/// Made-up numbers for trying out the design. Not part of Release builds.
enum FakeState: String, CaseIterable, Identifiable {
    case normal = "Normal"
    case high = "High"
    case outrunning = "Outrunning"
    case weekMissing = "Week missing"
    case sessionMissing = "Session missing"
    case noData = "No data yet"
    case hooksOff = "Hooks off"

    var id: Self { self }

    func makeUsage(now: Date) -> UsageSnapshot {
        let minute: TimeInterval = 60, hour = 60 * minute, day = 24 * hour
        let updated = now - 2 * minute
        let sessionReset = now + 2 * hour + 15 * minute
        let weekReset = now + 3 * day + 4 * hour

        switch self {
        case .normal, .hooksOff:
            return UsageSnapshot(
                session: UsageWindow(percent: 49, resetsAt: sessionReset),
                week: UsageWindow(percent: 8, resetsAt: weekReset),
                updatedAt: updated)
        case .high:
            return UsageSnapshot(
                session: UsageWindow(percent: 92, resetsAt: sessionReset),
                week: UsageWindow(percent: 60, resetsAt: weekReset),
                updatedAt: updated)
        case .outrunning:
            return UsageSnapshot(
                session: UsageWindow(percent: 60, resetsAt: now + 4 * hour),
                week: UsageWindow(percent: 31, resetsAt: now + 5 * day + 2 * hour),
                updatedAt: updated)
        case .weekMissing:
            return UsageSnapshot(
                session: UsageWindow(percent: 49, resetsAt: sessionReset),
                updatedAt: updated)
        case .sessionMissing:
            return UsageSnapshot(
                week: UsageWindow(percent: 8, resetsAt: weekReset),
                updatedAt: updated)
        case .noData:
            return UsageSnapshot()
        }
    }
}

/// The normal popover with a small menu in the footer: live data or a fake state, any mood,
/// and the holiday look.
struct DebugPopover: View {
    let usage: UsageSnapshot
    let now: Date
    let setup: SetupModel
    /// Nil means live data.
    @Binding var fake: FakeState?
    /// Nil lets the usage decide.
    @State private var mood: Mood?
    /// Nil lets the date decide.
    @State private var isHoliday: Bool?

    var body: some View {
        UsagePopover(usage: usage, now: now, setup: fake == nil ? setup : nil, mood: mood, isHoliday: isHoliday,
                     fakeHooksAreOff: fake.map { $0 == .hooksOff })
            // On top of the footer's empty middle, so the size is the same as in Release.
            .overlay(alignment: .bottomTrailing) {
                Menu {
                    Picker("Data", selection: $fake) {
                        Text("Live").tag(FakeState?.none)
                        ForEach(FakeState.allCases) { Text($0.rawValue).tag(Optional($0)) }
                    }
                    Picker("Mood", selection: $mood) {
                        Text("Automatic").tag(Mood?.none)
                        ForEach(Mood.allCases) { Text($0.rawValue).tag(Optional($0)) }
                    }
                    Picker("Holiday", selection: $isHoliday) {
                        Text("Automatic").tag(Bool?.none)
                        Text("On").tag(Optional(true))
                        Text("Off").tag(Optional(false))
                    }
                } label: {
                    Text((fake?.rawValue ?? "Live") + (mood.map { " · \($0.rawValue)" } ?? ""))
                }
                .pickerStyle(.inline)
                .controlSize(.small)
                .font(.system(size: 11))
                .foregroundStyle(Theme.secondaryText)
                .fixedSize()
                .background(Theme.background)
                .padding(.bottom, 16)
                .padding(.trailing, 108) // left of Quit and the mascot
                .environment(\.colorScheme, .dark)
            }
    }
}
#endif
