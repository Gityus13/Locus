import SwiftUI
import UIKit

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(uiColor: UIColor(hex: hex))
    }

    /// A colour that follows the active light/dark appearance.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
        })
    }
}

/// LOCUS design tokens. Dark is the default appearance; light values are tuned for contrast.
enum Palette {
    static let background = Color(light: 0xF3F5F9, dark: 0x090B0F)
    static let surface = Color(light: 0xFFFFFF, dark: 0x11151C)
    static let elevated = Color(light: 0xE8ECF3, dark: 0x191F28)
    static let textPrimary = Color(light: 0x0B0E14, dark: 0xF5F7FA)
    static let textSecondary = Color(light: 0x5A6472, dark: 0x929BA8)
    static let accent = Color(light: 0x4458D6, dark: 0x8B9DFF)
    static let onAccent = Color(light: 0xFFFFFF, dark: 0x090B0F)
    static let success = Color(light: 0x14925F, dark: 0x55D6A0)
    static let warning = Color(light: 0xA85F00, dark: 0xFFB454)
    static let danger = Color(light: 0xC8372D, dark: 0xFF6B60)
    static let hairline = Color(light: 0x0B0E14, dark: 0xFFFFFF).opacity(0.10)
}
