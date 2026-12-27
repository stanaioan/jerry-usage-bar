import Foundation

/// What the menu bar shows. The names are saved, so they must stay the same.
enum MenuBarSetting: String, CaseIterable {
    case closest, session, week, jerryOnly

    static let key = "menuBar"

    /// What counts until something is chosen. Up to version 0.2.1 there was only a switch for the percentage.
    static func initial(in defaults: UserDefaults = .standard) -> MenuBarSetting {
        defaults.object(forKey: "showsPercentageInMenuBar") as? Bool == false ? .jerryOnly : .closest
    }
}
