import SwiftUI

private struct PinTail: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// The selected-location pin. Drops in with a spring and emits a slow pulse from its tip.
/// Attach `.id(selection.id)` so a new selection replays the drop.
struct LocationMarker: View {
    @State private var landed = false
    @State private var pulsing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: -1) {
            ZStack {
                Circle().fill(Palette.accent)
                Circle().fill(Palette.onAccent).frame(width: 9, height: 9)
            }
            .frame(width: 28, height: 28)
            PinTail()
                .fill(Palette.accent)
                .frame(width: 10, height: 8)
        }
        .shadow(color: .black.opacity(0.35), radius: 4, y: 2)
        .overlay(alignment: .bottom) {
            Circle()
                .strokeBorder(Palette.accent.opacity(0.7), lineWidth: 2)
                .frame(width: 14, height: 14)
                .scaleEffect(pulsing ? 3.4 : 0.6)
                .opacity(pulsing ? 0 : 0.9)
                .offset(y: 7)
        }
        .scaleEffect(landed ? 1 : 0.3, anchor: .bottom)
        .offset(y: landed ? 0 : -26)
        .opacity(landed ? 1 : 0)
        .onAppear {
            withAnimation(.spring(duration: 0.55, bounce: 0.45)) { landed = true }
            guard !reduceMotion else { return }
            withAnimation(.easeOut(duration: 1.8).repeatForever(autoreverses: false).delay(0.4)) {
                pulsing = true
            }
        }
        .accessibilityLabel("Selected location")
    }
}

/// Small marker for places the user has saved.
struct SavedDot: View {
    var body: some View {
        Circle()
            .fill(Palette.success)
            .frame(width: 12, height: 12)
            .overlay(Circle().strokeBorder(.white.opacity(0.85), lineWidth: 2))
            .shadow(color: .black.opacity(0.3), radius: 2, y: 1)
            .frame(width: 32, height: 32)
            .contentShape(Circle())
    }
}

struct PulsingDot: View {
    var color: Color = Palette.success
    @State private var on = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: 8, height: 8)
            .overlay(
                Circle()
                    .stroke(color.opacity(0.6), lineWidth: 2)
                    .scaleEffect(on ? 2.6 : 1)
                    .opacity(on ? 0 : 1)
            )
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeOut(duration: 1.4).repeatForever(autoreverses: false)) { on = true }
            }
            .accessibilityHidden(true)
    }
}
