import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(AppState.self) private var app
    @Environment(LocationManager.self) private var locationManager
    @Environment(\.modelContext) private var context
    @Query private var saved: [SavedLocation]
    @AppStorage("appearance") private var appearanceRaw = AppearanceMode.dark.rawValue
    @State private var confirmDelete = false

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Appearance") {
                    Picker("Theme", selection: $appearanceRaw) {
                        ForEach(AppearanceMode.allCases) { mode in
                            Text(mode.title).tag(mode.rawValue)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Palette.surface)
                }

                Section("Location access") {
                    LabeledContent("Status", value: locationManager.status.headline)
                        .listRowBackground(Palette.surface)
                    if locationManager.status == .notDetermined {
                        Button("Allow location access") { locationManager.requestAuthorization() }
                            .listRowBackground(Palette.surface)
                    } else if locationManager.status.needsSettings || locationManager.isReducedAccuracy {
                        Button("Open iOS Settings") { SystemSettings.open() }
                            .listRowBackground(Palette.surface)
                    }
                }

                Section("Saved data") {
                    LabeledContent("Saved locations", value: "\(saved.count)")
                        .listRowBackground(Palette.surface)
                    Button("Delete all saved locations", role: .destructive) { confirmDelete = true }
                        .disabled(saved.isEmpty)
                        .listRowBackground(Palette.surface)
                    if let notice = app.persistenceNotice {
                        Text(notice)
                            .font(Typography.callout)
                            .foregroundStyle(Palette.warning)
                            .listRowBackground(Palette.surface)
                    }
                }

                Section {
                    LabeledContent("Version", value: version)
                        .listRowBackground(Palette.surface)
                    Text("LOCUS works only inside its own interface. Apple doesn't allow an app on the phone to change the location other apps receive. To do that, LOCUS gives you a command for a Mac connected over USB (Apple's developer location service) and GPX files for Xcode. It doesn't use private APIs or background location.")
                        .font(Typography.callout)
                        .foregroundStyle(Palette.textSecondary)
                        .listRowBackground(Palette.surface)
                } header: {
                    Text("About")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.background)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .confirmationDialog(
                "Delete all saved locations?",
                isPresented: $confirmDelete,
                titleVisibility: .visible
            ) {
                Button("Delete all", role: .destructive, action: deleteAll)
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This can't be undone.")
            }
        }
    }

    private func deleteAll() {
        do {
            try context.delete(model: SavedLocation.self)
            try context.save()
            app.showToast("Deleted all saved locations", kind: .success)
        } catch {
            app.showToast("Couldn't delete: \(error.localizedDescription)", kind: .error)
        }
    }
}
