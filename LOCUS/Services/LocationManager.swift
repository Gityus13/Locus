import CoreLocation
import Observation

/// Wraps CLLocationManager. This is the ONLY source of the "actual" location in LOCUS.
@MainActor
@Observable
final class LocationManager: NSObject {
    private(set) var authorization: CLAuthorizationStatus = .notDetermined
    private(set) var accuracyAuthorization: CLAccuracyAuthorization = .fullAccuracy
    private(set) var servicesEnabled = true
    private(set) var fix: ActualFix?
    private(set) var lastError: String?

    @ObservationIgnored private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 5
        refresh()
    }

    var isAuthorized: Bool {
        authorization == .authorizedWhenInUse || authorization == .authorizedAlways
    }

    var isReducedAccuracy: Bool {
        isAuthorized && accuracyAuthorization == .reducedAccuracy
    }

    var status: ActualLocationStatus {
        if !servicesEnabled { return .servicesDisabled }
        switch authorization {
        case .notDetermined: return .notDetermined
        case .restricted: return .restricted
        case .denied: return .denied
        case .authorizedAlways, .authorizedWhenInUse:
            if let fix { return .available(fix) }
            if let lastError { return .failed(lastError) }
            return .searching
        @unknown default:
            return .failed("LOCUS received an unknown location authorization state.")
        }
    }

    func requestAuthorization() {
        manager.requestWhenInUseAuthorization()
    }

    func start() {
        guard isAuthorized else { return }
        manager.startUpdatingLocation()
    }

    func stop() {
        manager.stopUpdatingLocation()
    }

    /// Re-reads authorization and the system-wide Location Services switch.
    func refresh() {
        authorization = manager.authorizationStatus
        accuracyAuthorization = manager.accuracyAuthorization
        Task {
            // locationServicesEnabled() can block, so keep it off the main thread.
            let enabled = await Task.detached { CLLocationManager.locationServicesEnabled() }.value
            self.servicesEnabled = enabled
        }
    }
}

extension LocationManager: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        MainActor.assumeIsolated {
            self.refresh()
            if self.isAuthorized {
                self.start()
            } else {
                self.stop()
                self.fix = nil
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let latest = locations.last, latest.horizontalAccuracy >= 0 else { return }
        let reading = ActualFix(
            coordinate: Coordinate(latest.coordinate),
            horizontalAccuracy: latest.horizontalAccuracy,
            timestamp: latest.timestamp
        )
        MainActor.assumeIsolated {
            self.fix = reading
            self.lastError = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        let code = (error as? CLError)?.code
        // locationUnknown is transient: Core Location keeps trying on its own.
        if code == .locationUnknown { return }
        let message = code == .denied
            ? "Location access was denied."
            : "Location update failed: \(error.localizedDescription)"
        MainActor.assumeIsolated {
            self.lastError = message
            self.refresh()
        }
    }
}
