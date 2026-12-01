import SwiftUI

/// Tappable search field shown on the map. Morphs into `SearchBar` via matched geometry.
struct SearchPill: View {
    let namespace: Namespace.ID
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                Text("Search city, address or place")
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .font(.body)
            .foregroundStyle(Palette.textSecondary)
            .padding(.horizontal, 14)
            .frame(minHeight: 46)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Palette.hairline, lineWidth: 1)
            )
            .matchedGeometryEffect(id: "searchBar", in: namespace)
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel("Search")
        .accessibilityHint("Search for a city, address or place")
    }
}

/// The editable search field used inside the search screen.
struct SearchBar: View {
    @Binding var text: String
    var isLoading: Bool
    let namespace: Namespace.ID
    let onSubmit: () -> Void
    let onCancel: () -> Void

    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(Palette.textSecondary)
                TextField("Search city, address or place", text: $text)
                    .focused($focused)
                    .submitLabel(.search)
                    .onSubmit(onSubmit)
                    .autocorrectionDisabled()
                    .foregroundStyle(Palette.textPrimary)
                    .tint(Palette.accent)
                if isLoading {
                    ProgressView().controlSize(.small)
                } else if !text.isEmpty {
                    Button {
                        text = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Palette.textSecondary)
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel("Clear text")
                }
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 46)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Palette.hairline, lineWidth: 1)
            )
            .matchedGeometryEffect(id: "searchBar", in: namespace)

            Button("Cancel", action: onCancel)
                .foregroundStyle(Palette.accent)
                .buttonStyle(PressableStyle())
        }
        .task {
            try? await Task.sleep(for: .milliseconds(150))
            focused = true
        }
    }
}
