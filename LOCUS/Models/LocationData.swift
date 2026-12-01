import CoreLocation
import Foundation

/// A plain, Sendable latitude/longitude pair. Used everywhere instead of CLLocationCoordinate2D
/// so values can be compared, hashed and passed between concurrency domains.
struct Coordinate: Hashable, Sendable {
    var latitude: Double
    var longitude: Double

    init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }

    init(_ coordinate: CLLocationCoordinate2D) {
        self.init(latitude: coordinate.latitude, longitude: coordinate.longitude)
    }

    var isValid: Bool {
        latitude.isFinite && longitude.isFinite && abs(latitude) <= 90 && abs(longitude) <= 180
    }

    var cl: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    /// "40.409264, 49.867092" — safe to paste into other tools.
    var decimalString: String {
        String(format: "%.6f, %.6f", latitude, longitude)
    }

    /// "40.40926° N, 49.86709° E"
    var displayString: String {
        let ns = latitude >= 0 ? "N" : "S"
        let ew = longitude >= 0 ? "E" : "W"
        let lat = String(format: "%.5f", abs(latitude))
        let lon = String(format: "%.5f", abs(longitude))
        return "\(lat)° \(ns), \(lon)° \(ew)"
    }

    var simctlCommand: String {
        "xcrun simctl location booted set " + String(format: "%.6f,%.6f", latitude, longitude)
    }

    /// Run on a Mac with the iPhone connected over USB. Uses Apple's developer location service.
    var deviceLocationCommand: String {
        "pymobiledevice3 developer dvt simulate-location set -- " + String(format: "%.6f %.6f", latitude, longitude)
    }

    func isNear(_ other: Coordinate) -> Bool {
        abs(latitude - other.latitude) < 0.000001 && abs(longitude - other.longitude) < 0.000001
    }
}

/// A GPS reading from CLLocationManager, reduced to Sendable values.
struct ActualFix: Equatable, Sendable {
    var coordinate: Coordinate
    var horizontalAccuracy: Double
    var timestamp: Date

    var accuracyDescription: String {
        horizontalAccuracy < 0 ? "unknown" : "±\(Int(horizontalAccuracy.rounded())) m"
    }

    var quality: String {
        if horizontalAccuracy < 0 { "Unknown" }
        else if horizontalAccuracy <= 20 { "High" }
        else if horizontalAccuracy <= 100 { "Medium" }
        else { "Low" }
    }
}

/// Everything LOCUS can say about the device's actual location.
enum ActualLocationStatus: Equatable {
    case servicesDisabled
    case notDetermined
    case restricted
    case denied
    case searching
    case available(ActualFix)
    case failed(String)

    var isAvailable: Bool {
        if case .available = self { true } else { false }
    }

    /// States where the user needs to do something outside LOCUS (or can't).
    var isProblem: Bool {
        switch self {
        case .servicesDisabled, .restricted, .denied, .failed: true
        case .notDetermined, .searching, .available: false
        }
    }

    var needsSettings: Bool {
        switch self {
        case .servicesDisabled, .denied: true
        default: false
        }
    }

    var headline: String {
        switch self {
        case .servicesDisabled: "Location Services are off"
        case .notDetermined: "Permission needed"
        case .restricted: "Location access is restricted"
        case .denied: "Location access is denied"
        case .searching: "Finding your location"
        case .available: "Location available"
        case .failed: "Location unavailable"
        }
    }

    var detail: String {
        switch self {
        case .servicesDisabled:
            "Turn on Location Services in Settings > Privacy & Security > Location Services to see your actual location."
        case .notDetermined:
            "LOCUS hasn't asked for location access yet. Allow it to show your actual position on the map."
        case .restricted:
            "This device restricts location access, for example through Screen Time or device management. LOCUS can't change that."
        case .denied:
            "LOCUS can't read your location. Choose While Using the App for LOCUS in Settings. You can still search and select places."
        case .searching:
            "Waiting for a GPS fix. This can take a few seconds, longer indoors."
        case .available:
            "Reported by this device's GPS."
        case .failed(let message):
            message
        }
    }
}

enum GeocodeState: Equatable {
    case idle
    case loading
    case resolved
    case failed(String)
}

/// The point the user picked inside LOCUS.
struct SelectedPlace: Identifiable, Equatable {
    let id: UUID
    var coordinate: Coordinate
    var title: String?
    var address: String?
    var geocode: GeocodeState
}

struct GeocodeResult: Sendable {
    var name: String?
    var address: String
}

struct PlaceResult: Identifiable, Hashable, Sendable {
    let id = UUID()
    var name: String
    var address: String
    var coordinate: Coordinate
}

struct Suggestion: Identifiable, Hashable, Sendable {
    let id = UUID()
    var title: String
    var subtitle: String
}
