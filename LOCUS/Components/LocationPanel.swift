import SwiftUI
import SwiftData
import UIKit

/// Information panel for the selected location: address, coordinates, save and develop actions.
struct LocationPanel: View {
    let place: SelectedPlace
    let existing: SavedLocation?

    @Environment(AppState.self) private var app
    @Environment(\.modelContext) private var modelContext
    @State private var showSaveAlert = false
    @State private var saveName = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            coordinateRow
            actions
        }
        .floatingStyle()
        .animation(.smooth(duration: 0.3), value: place.geocode)
        .animation(.smooth(duration: 0.3), value: place.address)
        .alert("Save location", isPresented: $showSaveAlert) {
            TextField("Name", text: $saveName)
            Button("Cancel", role: .cancel) {}
            Button("Save") { save() }
        } message: {
            Text("Give this place a name you'll recognise.")
        }
        .sensoryFeedback(.success, trigger: existing != nil)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Selected location").sectionLabel()
                Text(place.title ?? (place.geocode == .loading ? "Locating…" : "Dropped pin"))
                    .font(Typography.title)
                    .foregroundStyle(Palette.textPrimary)
                    .lineLimit(2)
                addressLine
            }
            Spacer(minLength: 8)
            Button {
                withAnimation(.spring(duration: 0.4, bounce: 0.15)) { app.clearSelection() }
            } label: {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(Palette.textSecondary)
                    .frame(width: 30, height: 30)
                    .background(Palette.elevated, in: Circle())
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel("Clear selection")
        }
    }

    @ViewBuilder
    private var addressLine: some View {
        switch place.geocode {
        case .idle, .loading:
            HStack(spacing: 6) {
                ProgressView().controlSize(.mini)
                Text("Finding address…")
            }
            .font(Typography.callout)
            .foregroundStyle(Palette.textSecondary)
        case .resolved:
            Text(place.address ?? "No street address for this point")
                .font(Typography.callout)
                .foregroundStyle(Palette.textSecondary)
                .lineLimit(2)
        case .failed(let message):
            HStack(spacing: 8) {
                Text(message)
                    .font(Typography.callout)
                    .foregroundStyle(Palette.warning)
                    .lineLimit(2)
                Button("Retry") { app.retryGeocode() }
                    .font(Typography.callout.weight(.semibold))
                    .foregroundStyle(Palette.accent)
            }
        }
    }

    private var coordinateRow: some View {
        Button {
            UIPasteboard.general.string = place.coordinate.decimalString
            app.showToast("Coordinates copied", kind: .success)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "mappin")
                    .foregroundStyle(Palette.accent)
                Text(place.coordinate.displayString)
                    .font(Typography.mono)
                    .foregroundStyle(Palette.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                Image(systemName: "doc.on.doc")
                    .font(.footnote)
                    .foregroundStyle(Palette.textSecondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Palette.elevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel("Coordinates \(place.coordinate.decimalString)")
        .accessibilityHint("Copies the coordinates")
    }

    private var actions: some View {
        HStack(spacing: 10) {
            Button(action: toggleSave) {
                Label(existing == nil ? "Save" : "Saved", systemImage: existing == nil ? "bookmark" : "bookmark.fill")
            }
            .buttonStyle(LocusButtonStyle(kind: existing == nil ? .primary : .secondary))

            Button {
                withAnimation(.spring(duration: 0.4, bounce: 0.2)) {
                    app.activeSource = .selected
                    app.tab = .develop
                }
            } label: {
                Label("Develop", systemImage: "hammer")
            }
            .buttonStyle(LocusButtonStyle(kind: .secondary))
        }
    }

    private func toggleSave() {
        if let existing {
            let name = existing.name
            modelContext.delete(existing)
            persist(success: "Removed “\(name)”")
        } else {
            saveName = place.title ?? "Dropped pin"
            showSaveAlert = true
        }
    }

    private func save() {
        let typed = saveName.trimmed
        let name = typed.isEmpty ? (place.title ?? "Dropped pin") : typed
        let item = SavedLocation(name: name, coordinate: place.coordinate, address: place.address)
        modelContext.insert(item)
        persist(success: "Saved “\(name)”") {
            modelContext.delete(item)
        }
    }

    private func persist(success message: String, rollback: (() -> Void)? = nil) {
        do {
            try modelContext.save()
            app.showToast(message, kind: .success)
        } catch {
            rollback?()
            app.showToast("Couldn't update saved locations: \(error.localizedDescription)", kind: .error)
        }
    }
}
