import SwiftUI
import MapKit
import Observation

enum AppTab: String, CaseIterable, Identifiable {
    case map, locations, develop, settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .map: "Map"
        case .locations: "Locations"
        case .develop: "Develop"
        case .settings: "Settings"
        }
    }

    var icon: String {
        switch self {
        case .map: "map"
        case .locations: "bookmark"
        case .develop: "hammer"
        case .settings: "gearshape"
        }
    }
}

/// Which location Development Mode works with.
enum LocationSource: String, CaseIterable, Identifiable {
    case actual, selected

    var id: String { rawValue }
    var title: String { self == .actual ? "Actual" : "Selected" }

    var explanation: String {
        switch self {
        case .actual: "The coordinates this device's GPS reports."
        case .selected: "The coordinate you picked inside LOCUS."
        }
    }
}

enum AppearanceMode: String, CaseIterable, Identifiable {
    case dark, light, system

    var id: String { rawValue }
    var title: String { rawValue.capitalized }

    var scheme: ColorScheme? {
        switch self {
        case .dark: .dark
        case .light: .light
        case .system: nil
        }
    }
}

struct Toast: Identifiable, Equatable {
    enum Kind { case info, success, error }
    let id = UUID()
    var message: String
    var kind: Kind
}

struct FocusRequest: Equatable {
    let id = UUID()
    var coordinate: Coordinate
    /// Camera distance in metres.
    var distance: Double
}

struct WorkingLocation: Equatable {
    var coordinate: Coordinate
    var name: String
    var source: LocationSource
}

@MainActor
@Observable
final class AppState {
    var tab: AppTab = .map
    var selection: SelectedPlace?
    var focusRequest: FocusRequest?
    var isSearching = false
    var activeSource: LocationSource = .selected
    var simulationStartedAt: Date?
    var toast: Toast?
    var persistenceNotice: String?
    var visibleRegion: MKCoordinateRegion?

    @ObservationIgnored private var geocodeTask: Task<Void, Never>?

    var isSimulating: Bool { simulationStartedAt != nil }

    // MARK: Selection

    /// Selects a coordinate. Call inside `withAnimation` for animated marker/panel changes.
    func select(
        _ coordinate: Coordinate,
        title: String? = nil,
        address: String? = nil,
        focus: Bool = false,
        focusDistance: Double = 2500
    ) {
        guard coordinate.isValid else {
            showToast("That coordinate isn't valid.", kind: .error)
            return
        }
        geocodeTask?.cancel()
        let place = SelectedPlace(
            id: UUID(),
            coordinate: coordinate,
            title: title,
            address: address,
            geocode: address == nil ? .loading : .resolved
        )
        selection = place
        activeSource = .selected
        if focus {
            focusRequest = FocusRequest(coordinate: coordinate, distance: focusDistance)
        }
        if address == nil {
            reverseGeocode(placeID: place.id, coordinate: coordinate)
        }
    }

    func clearSelection() {
        geocodeTask?.cancel()
        selection = nil
    }

    func retryGeocode() {
        guard let place = selection else { return }
        selection?.geocode = .loading
        reverseGeocode(placeID: place.id, coordinate: place.coordinate)
    }

    private func reverseGeocode(placeID: UUID, coordinate: Coordinate) {
        geocodeTask?.cancel()
        geocodeTask = Task { [weak self] in
            // Short debounce so rapid taps don't hit the geocoder's rate limit.
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled else { return }
            do {
                let result = try await GeocodingService.reverse(coordinate)
                guard !Task.isCancelled, let self, self.selection?.id == placeID else { return }
                if self.selection?.title == nil { self.selection?.title = result.name }
                self.selection?.address = result.address.isEmpty ? nil : result.address
                self.selection?.geocode = .resolved
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled, let self, self.selection?.id == placeID else { return }
                self.selection?.geocode = .failed(error.localizedDescription)
            }
        }
    }

    // MARK: Development session (in-app only)

    func workingLocation(actual fix: ActualFix?) -> WorkingLocation? {
        switch activeSource {
        case .selected:
            guard let selection else { return nil }
            return WorkingLocation(
                coordinate: selection.coordinate,
                name: selection.title ?? "LOCUS Location",
                source: .selected
            )
        case .actual:
            guard let fix else { return nil }
            return WorkingLocation(coordinate: fix.coordinate, name: "LOCUS Actual Location", source: .actual)
        }
    }

    func startSimulation() { simulationStartedAt = .now }
    func stopSimulation() { simulationStartedAt = nil }

    // MARK: Toasts

    func showToast(_ message: String, kind: Toast.Kind = .info) {
        let toast = Toast(message: message, kind: kind)
        withAnimation(.spring(duration: 0.35, bounce: 0.25)) { self.toast = toast }
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.8))
            guard let self, self.toast?.id == toast.id else { return }
            withAnimation(.smooth(duration: 0.3)) { self.toast = nil }
        }
    }
}

enum SystemSettings {
    @MainActor
    static func open() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
