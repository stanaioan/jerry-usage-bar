import SwiftUI

/// The popover's fixed night colors. Contrast is measured against `background`.
enum Theme {
    static let background = Color(hex: 0x000000)
    static let text = Color(hex: 0xF5F5F2)
    static let secondaryText = Color(hex: 0xA9A9AE) // 9.0:1
    static let bar = Color(hex: 0xD97757) // bars only
    static let track = Color(hex: 0x303036)
    static let card = Color(hex: 0x1E1E23)
    static let almostOut = Color(hex: 0xF2483D) // 5.8:1, bar and "Almost out"
}

private extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double(hex >> 16 & 0xFF) / 255,
            green: Double(hex >> 8 & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
