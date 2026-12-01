import SwiftUI
import SwiftData
import UIKit

struct LocationsView: View {
    @Environment(AppState.self) private var app
    @Environment(\.modelContext) private var context
    @Query(sort: \SavedLocation.createdAt, order: .reverse) private var saved: [SavedLocation]

    @State private var renameTarget: SavedLocation?
    @State private var renameText = ""
    @State private var showRename = false

    private var favourites: [SavedLocation] { saved.filter(\.isFavourite) }
    private var others: [SavedLocation] { saved.filter { !$0.isFavourite } }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    LocationStatusCard()
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }

                if let notice = app.persistenceNotice {
                    Section {
                        Label(notice, systemImage: "exclamationmark.triangle.fill")
                            .font(Typography.callout)
                            .foregroundStyle(Palette.warning)
                            .listRowBackground(Palette.surface)
                    }
                }

                if saved.isEmpty {
                    Section {
                        VStack(spacing: 14) {
                            PlaceholderMessage(
                                icon: "bookmark",
                                title: "No saved locations",
                                message: "Select a place on the map and tap Save. It will appear here."
                            )
                            Button("Add a sample location", action: addSample)
                                .buttonStyle(LocusButtonStyle(kind: .secondary))
                                .frame(maxWidth: 260)
                        }
                        .listRowBackground(Color.clear)
                    }
                } else {
                    if !favourites.isEmpty {
                        Section("Favourites") {
                            ForEach(favourites) { row($0) }
                        }
                    }
                    Section(favourites.isEmpty ? "Saved" : "All saved") {
                        ForEach(others) { row($0) }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Palette.background)
            .navigationTitle("Locations")
            .navigationBarTitleDisplayMode(.large)
        }
        .alert("Rename location", isPresented: $showRename) {
            TextField("Name", text: $renameText)
            Button("Cancel", role: .cancel) {}
            Button("Rename") { applyRename() }
        }
    }

    private func row(_ item: SavedLocation) -> some View {
        Button {
            open(item)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: item.isFavourite ? "star.fill" : "mappin.circle")
                    .font(.title3)
                    .foregroundStyle(item.isFavourite ? Palette.warning : Palette.accent)
                    .frame(width: 26)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(item.name)
                            .font(Typography.headline)
                            .foregroundStyle(Palette.textPrimary)
                            .lineLimit(1)
                        if item.isSample {
                            Text("Sample data")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(Palette.onAccent)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Palette.warning, in: Capsule())
                        }
                    }
                    if let address = item.address, !address.isEmpty {
                        Text(address)
                            .font(Typography.caption)
                            .foregroundStyle(Palette.textSecondary)
                            .lineLimit(1)
                    }
                    Text(item.coordinate.displayString)
                        .font(Typography.monoSmall)
                        .foregroundStyle(Palette.textSecondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.textSecondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowBackground(Palette.surface)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) { delete(item) } label: {
                Label("Delete", systemImage: "trash")
            }
            Button { beginRename(item) } label: {
                Label("Rename", systemImage: "pencil")
            }
            .tint(Palette.accent)
        }
        .swipeActions(edge: .leading) {
            Button { toggleFavourite(item) } label: {
                Label(item.isFavourite ? "Unfavourite" : "Favourite", systemImage: "star")
            }
            .tint(Palette.warning)
        }
        .contextMenu {
            Button { open(item) } label: { Label("Show on map", systemImage: "map") }
            Button { toggleFavourite(item) } label: {
                Label(item.isFavourite ? "Remove from favourites" : "Add to favourites", systemImage: "star")
            }
            Button { beginRename(item) } label: { Label("Rename", systemImage: "pencil") }
            Button {
                UIPasteboard.general.string = item.coordinate.decimalString
                app.showToast("Coordinates copied", kind: .success)
            } label: { Label("Copy coordinates", systemImage: "doc.on.doc") }
            Button(role: .destructive) { delete(item) } label: { Label("Delete", systemImage: "trash") }
        }
    }

    // MARK: Actions

    private func open(_ item: SavedLocation) {
        withAnimation(.spring(duration: 0.45, bounce: 0.2)) {
            app.select(item.coordinate, title: item.name, address: item.address, focus: true, focusDistance: 2000)
            app.tab = .map
        }
    }

    private func toggleFavourite(_ item: SavedLocation) {
        withAnimation(.smooth(duration: 0.3)) { item.isFavourite.toggle() }
        persist("update")
    }

    private func beginRename(_ item: SavedLocation) {
        renameTarget = item
        renameText = item.name
        showRename = true
    }

    private func applyRename() {
        guard let item = renameTarget else { return }
        let name = renameText.trimmed
        guard !name.isEmpty else {
            app.showToast("A location needs a name.", kind: .error)
            return
        }
        item.name = name
        persist("rename")
        renameTarget = nil
    }

    private func delete(_ item: SavedLocation) {
        withAnimation(.smooth(duration: 0.3)) { context.delete(item) }
        persist("delete")
    }

    private func addSample() {
        let sample = SavedLocation(
            name: "Eiffel Tower",
            coordinate: Coordinate(latitude: 48.858370, longitude: 2.294481),
            address: "Champ de Mars, Paris, France",
            isSample: true
        )
        context.insert(sample)
        persist("add the sample")
    }

    private func persist(_ action: String) {
        do {
            try context.save()
        } catch {
            app.showToast("Couldn't \(action): \(error.localizedDescription)", kind: .error)
        }
    }
}
