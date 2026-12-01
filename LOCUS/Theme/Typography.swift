import SwiftUI

/// Type scale built on Dynamic Type text styles. Coordinates use a monospaced face so digits line up.
enum Typography {
    static let largeTitle = Font.system(.largeTitle, weight: .semibold)
    static let title = Font.system(.title3, weight: .semibold)
    static let headline = Font.system(.headline, weight: .semibold)
    static let body = Font.system(.body)
    static let callout = Font.system(.callout)
    static let caption = Font.system(.caption, weight: .medium)
    static let label = Font.system(.footnote, weight: .semibold)
    static let mono = Font.system(.callout, design: .monospaced, weight: .medium)
    static let monoSmall = Font.system(.footnote, design: .monospaced)
}

extension View {
    /// Small secondary heading used above a block of content.
    func sectionLabel() -> some View {
        self.font(Typography.label).foregroundStyle(Palette.textSecondary)
    }

    /// Flat surface used for grouped content.
    func cardStyle(padding: CGFloat = 16, radius: CGFloat = 14) -> some View {
        self
            .padding(padding)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(Palette.hairline, lineWidth: 1)
            )
    }

    /// Translucent surface used for controls floating over the map.
    func floatingStyle(padding: CGFloat = 16, radius: CGFloat = 16) -> some View {
        self
            .padding(padding)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(Palette.hairline, lineWidth: 1)
            )
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
