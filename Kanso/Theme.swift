import KansoCore
import SwiftUI

/// The OLED-black palette from the original Kanso design.
enum Theme {
    static let background = Color(hex: 0x0A0B0E)
    static let card = Color(hex: 0x13151C)
    static let border = Color(hex: 0x1E222D)
    static let textMuted = Color.white.opacity(0.55)
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

extension HabitColor {
    var color: Color {
        switch self {
        case .emerald: Color(hex: 0x10B981)
        case .amber: Color(hex: 0xF59E0B)
        case .violet: Color(hex: 0x8B5CF6)
        case .rose: Color(hex: 0xF43F5E)
        case .cyan: Color(hex: 0x06B6D4)
        }
    }

    var displayName: String { rawValue.capitalized }
}

extension LocalDate {
    /// e.g. "Sat, 21 Nov" in the user's locale.
    var shortLabel: String {
        date().formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
    }
}
