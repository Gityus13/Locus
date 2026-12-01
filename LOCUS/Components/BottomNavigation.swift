import SwiftUI

struct BottomNavigation: View {
    @Environment(AppState.self) private var app
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Namespace private var indicator

    private var isCompact: Bool { verticalSizeClass == .compact }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                item(for: tab)
            }
        }
        .background(.regularMaterial, ignoresSafeAreaEdges: .bottom)
        .overlay(alignment: .top) {
            Rectangle().fill(Palette.hairline).frame(height: 1)
        }
    }

    private func item(for tab: AppTab) -> some View {
        let selected = app.tab == tab
        return Button {
            withAnimation(.spring(duration: 0.4, bounce: 0.2)) { app.tab = tab }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: tab.icon)
                    .font(.title3.weight(.medium))
                    .symbolVariant(selected ? .fill : .none)
                if !isCompact {
                    Text(tab.title).font(.caption2.weight(.medium))
                }
            }
            .foregroundStyle(selected ? Palette.accent : Palette.textSecondary)
            .frame(maxWidth: .infinity)
            .padding(.top, isCompact ? 8 : 10)
            .padding(.bottom, isCompact ? 4 : 6)
            .overlay(alignment: .top) {
                if selected {
                    Capsule()
                        .fill(Palette.accent)
                        .frame(width: 28, height: 3)
                        .matchedGeometryEffect(id: "indicator", in: indicator)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
