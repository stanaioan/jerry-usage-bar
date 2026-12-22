#if DEBUG
import SwiftUI

/// Made-up numbers for trying out the design. Not part of Release builds.
enum FakeState: String, CaseIterable, Identifiable {
    case normal = "Normal"
    case high = "High"
    case weekMissing = "Week missing"
    case noData = "No data yet"

    var id: Self { self }

    func makeUsage(now: Date = .now) -> UsageSnapshot {
        let minute: TimeInterval = 60, hour = 60 * minute, day = 24 * hour
        let updated = now - 2 * minute
        let sessionReset = now + 2 * hour + 15 * minute
        let weekReset = now + 3 * day + 4 * hour

        switch self {
        case .normal:
            return UsageSnapshot(
                session: UsageWindow(percent: 49, resetsAt: sessionReset),
                week: UsageWindow(percent: 8, resetsAt: weekReset),
                updatedAt: updated)
        case .high:
            return UsageSnapshot(
                session: UsageWindow(percent: 92, resetsAt: sessionReset),
                week: UsageWindow(percent: 60, resetsAt: weekReset),
                updatedAt: updated)
        case .weekMissing:
            return UsageSnapshot(
                session: UsageWindow(percent: 49, resetsAt: sessionReset),
                updatedAt: updated)
        case .noData:
            return UsageSnapshot()
        }
    }
}

/// The normal popover with a small picker in the footer to switch fake states.
struct DebugPopover: View {
    @Binding var usage: UsageSnapshot
    @State var state: FakeState = .normal

    var body: some View {
        UsagePopover(usage: usage)
            // On top of the footer's empty middle, so the size is the same as in Release.
            .overlay(alignment: .bottomTrailing) {
                Picker("Fake data", selection: $state) {
                    ForEach(FakeState.allCases) { Text($0.rawValue).tag($0) }
                }
                .labelsHidden()
                .controlSize(.small)
                .font(.system(size: 11))
                .foregroundStyle(Theme.secondaryText)
                .fixedSize()
                .background(Theme.background)
                .padding(.bottom, 16)
                .padding(.trailing, 108) // left of Quit and the mascot
                .environment(\.colorScheme, .dark)
            }
            .onChange(of: state) { usage = state.makeUsage() }
    }
}
#endif
