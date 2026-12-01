import SwiftUI

struct SearchView: View {
    let namespace: Namespace.ID

    @Environment(AppState.self) private var app
    @State private var search = SearchService()
    @State private var text = ""

    private var query: String { text.trimmed }

    var body: some View {
        VStack(spacing: 0) {
            SearchBar(
                text: $text,
                isLoading: search.isSearching,
                namespace: namespace,
                onSubmit: submit,
                onCancel: close
            )
            .padding(.horizontal, 16)
            .padding(.vertical, 8)

            Divider().overlay(Palette.hairline)

            ScrollView {
                content.padding(.horizontal, 16)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Palette.background.ignoresSafeArea())
        .onChange(of: text) { _, newValue in
            search.updateQuery(newValue, region: app.visibleRegion)
        }
    }

    @ViewBuilder
    private var content: some View {
        if query.isEmpty {
            PlaceholderMessage(
                icon: "magnifyingglass",
                title: "Search anywhere",
                message: "Find a city, an address or a landmark. Results come from Apple Maps."
            )
        } else if let message = search.errorMessage {
            VStack(spacing: 14) {
                PlaceholderMessage(icon: "wifi.exclamationmark", title: "Search unavailable", message: message)
                Button("Try again", action: submit)
                    .buttonStyle(LocusButtonStyle(kind: .secondary))
                    .frame(maxWidth: 220)
            }
        } else if search.isSearching {
            ProgressView("Searching…")
                .frame(maxWidth: .infinity)
                .padding(.vertical, 48)
        } else if search.hasSearched {
            if search.results.isEmpty {
                PlaceholderMessage(
                    icon: "mappin.slash",
                    title: "No results",
                    message: "Nothing matched “\(query)”. Check the spelling or add a city."
                )
            } else {
                LazyVStack(spacing: 0) {
                    ForEach(search.results) { result in
                        Button { choose(result) } label: { ResultRow(result: result) }
                            .buttonStyle(.plain)
                        Divider().overlay(Palette.hairline)
                    }
                }
            }
        } else if search.suggestions.isEmpty {
            VStack(spacing: 14) {
                PlaceholderMessage(
                    icon: "text.magnifyingglass",
                    title: "Press Search to look up “\(query)”",
                    message: "Suggestions appear here as you type."
                )
                Button("Search", action: submit)
                    .buttonStyle(LocusButtonStyle(kind: .primary))
                    .frame(maxWidth: 220)
            }
        } else {
            LazyVStack(spacing: 0) {
                ForEach(search.suggestions) { suggestion in
                    Button { choose(suggestion) } label: { SuggestionRow(suggestion: suggestion) }
                        .buttonStyle(.plain)
                    Divider().overlay(Palette.hairline)
                }
            }
        }
    }

    // MARK: Actions

    private func submit() {
        guard !query.isEmpty else { return }
        Task { await search.search(query, region: app.visibleRegion) }
    }

    private func choose(_ suggestion: Suggestion) {
        let phrase = [suggestion.title, suggestion.subtitle]
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        Task {
            let found = await search.search(phrase, region: app.visibleRegion)
            if let first = found.first { choose(first) }
        }
    }

    private func choose(_ result: PlaceResult) {
        withAnimation(.spring(duration: 0.5, bounce: 0.25)) {
            app.isSearching = false
            app.select(result.coordinate, title: result.name, address: result.address, focus: true)
        }
    }

    private func close() {
        withAnimation(.spring(duration: 0.45, bounce: 0.15)) { app.isSearching = false }
    }
}

private struct SuggestionRow: View {
    let suggestion: Suggestion

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Palette.textSecondary)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(suggestion.title)
                    .font(Typography.body)
                    .foregroundStyle(Palette.textPrimary)
                if !suggestion.subtitle.isEmpty {
                    Text(suggestion.subtitle)
                        .font(Typography.caption)
                        .foregroundStyle(Palette.textSecondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 12)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

private struct ResultRow: View {
    let result: PlaceResult

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "mappin.circle.fill")
                .font(.title2)
                .foregroundStyle(Palette.accent)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 3) {
                Text(result.name)
                    .font(Typography.headline)
                    .foregroundStyle(Palette.textPrimary)
                if !result.address.isEmpty {
                    Text(result.address)
                        .font(Typography.callout)
                        .foregroundStyle(Palette.textSecondary)
                        .lineLimit(2)
                }
                Text(result.coordinate.displayString)
                    .font(Typography.monoSmall)
                    .foregroundStyle(Palette.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 12)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
