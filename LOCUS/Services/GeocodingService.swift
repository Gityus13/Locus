import CoreLocation

enum GeocodingError: LocalizedError {
    case invalidCoordinate
    case noResult
    case network
    case failed(String)

    var errorDescription: String? {
        switch self {
        case .invalidCoordinate: "That coordinate isn't valid."
        case .noResult: "No address found for this point."
        case .network: "Couldn't look up the address. Check your connection."
        case .failed(let reason): "Address lookup failed: \(reason)"
        }
    }
}

/// Reverse geocoding plus shared address formatting.
@MainActor
enum GeocodingService {
    static func reverse(_ coordinate: Coordinate) async throws -> GeocodeResult {
        guard coordinate.isValid else { throw GeocodingError.invalidCoordinate }
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        do {
            let placemarks = try await CLGeocoder().reverseGeocodeLocation(location)
            guard let placemark = placemarks.first else { throw GeocodingError.noResult }
            let name = placemark.name ?? placemark.locality
            let address = formatAddress(placemark, excluding: name)
            if name == nil && address.isEmpty { throw GeocodingError.noResult }
            return GeocodeResult(name: name, address: address)
        } catch let error as GeocodingError {
            throw error
        } catch let error as CLError {
            switch error.code {
            case .geocodeFoundNoResult: throw GeocodingError.noResult
            case .network: throw GeocodingError.network
            case .geocodeCanceled: throw CancellationError()
            default: throw GeocodingError.failed(error.localizedDescription)
            }
        } catch {
            throw GeocodingError.failed(error.localizedDescription)
        }
    }

    /// Joins the useful parts of a placemark, skipping anything already contained in `excluding`.
    static func formatAddress(_ placemark: CLPlacemark, excluding primary: String?) -> String {
        let street = [placemark.subThoroughfare, placemark.thoroughfare]
            .compactMap { $0 }
            .joined(separator: " ")
        let candidates: [String?] = [
            street,
            placemark.subLocality,
            placemark.locality,
            placemark.administrativeArea,
            placemark.country,
        ]
        var parts: [String] = []
        for candidate in candidates {
            guard let value = candidate?.trimmed, !value.isEmpty else { continue }
            if let primary, primary.localizedCaseInsensitiveContains(value) { continue }
            if parts.contains(where: { $0.localizedCaseInsensitiveCompare(value) == .orderedSame }) { continue }
            parts.append(value)
        }
        return parts.joined(separator: ", ")
    }
}
