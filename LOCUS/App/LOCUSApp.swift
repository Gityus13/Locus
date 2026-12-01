import SwiftUI
import SwiftData

@main
struct LOCUSApp: App {
    @State private var appState: AppState
    @State private var locationManager = LocationManager()
    @AppStorage("appearance") private var appearanceRaw = AppearanceMode.dark.rawValue
    private let container: ModelContainer

    init() {
        let state = AppState()
        let (container, notice) = Self.makeContainer()
        state.persistenceNotice = notice
        self.container = container
        _appState = State(initialValue: state)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appState)
                .environment(locationManager)
                .preferredColorScheme((AppearanceMode(rawValue: appearanceRaw) ?? .dark).scheme)
                .tint(Palette.accent)
        }
        .modelContainer(container)
    }

    /// Opens the on-disk store. If that fails, falls back to memory and tells the user.
    private static func makeContainer() -> (ModelContainer, String?) {
        do {
            return (try ModelContainer(for: SavedLocation.self), nil)
        } catch {
            let notice = "Saved locations couldn't be opened (\(error.localizedDescription)). LOCUS is using temporary storage, so changes won't be kept."
            do {
                let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
                return (try ModelContainer(for: SavedLocation.self, configurations: configuration), notice)
            } catch {
                fatalError("LOCUS could not create any data store: \(error)")
            }
        }
    }
}
