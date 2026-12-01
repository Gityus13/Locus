import MapKit
import Observation

enum SearchErrorMessage {
    static func make(_ error: Error) -> String {
        if let url = error as? URLError {
            switch url.code {
            case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed:
                return "You're offline. Connect to the internet to search."
            default:
                break
            }
        }
        let ns = error as NSError
        if ns.domain == MKError.errorDomain,
           ns.code == MKError.Code.serverFailure.rawValue || ns.code == MKError.Code.loadingThrottled.rawValue {
            return "Apple Maps search is unavailable right now. Try again in a moment."
        }
        return "Search failed: \(error.localizedDescription)"
    }
}

/// Runs a real MKLocalSearch and converts the result into plain values.
@MainActor
enum SearchEngine {
    static func perform(query: String, region: MKCoordinateRegion?) async throws -> [PlaceResult] {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        if let region { request.region = region }
        let response = try await MKLocalSearch(request: request).start()
        return response.mapItems.compactMap { item in
            let coordinate = Coordinate(item.placemark.coordinate)
            guard coordinate.isValid else { return nil }
            let name = item.name ?? item.placemark.name ?? "Unnamed place"
            let address = GeocodingService.formatAddress(item.placemark, excluding: name)
            return PlaceResult(name: name, address: address, coordinate: coordinate)
        }
    }
}

/// Live suggestions (MKLocalSearchCompleter) and full searches (MKLocalSearch).
@MainActor
@Observable
final class SearchService: NSObject {
    private(set) var suggestions: [Suggestion] = []
    private(set) var results: [PlaceResult] = []
    private(set) var isSearching = false
    private(set) var hasSearched = false
    private(set) var errorMessage: String?

    @ObservationIgnored private let completer = MKLocalSearchCompleter()
    @ObservationIgnored private var generation = 0

    override init() {
        super.init()
        completer.delegate = self
        completer.resultTypes = [.address, .pointOfInterest, .query]
    }

    func updateQuery(_ text: String, region: MKCoordinateRegion?) {
        generation += 1
        results = []
        hasSearched = false
        isSearching = false
        errorMessage = nil
        let query = text.trimmed
        if query.isEmpty {
            suggestions = []
            completer.queryFragment = ""
            return
        }
        if let region { completer.region = region }
        completer.queryFragment = query
    }

    /// Searches and publishes the results. Returns them so callers can act on the top hit.
    @discardableResult
    func search(_ text: String, region: MKCoordinateRegion?) async -> [PlaceResult] {
        let query = text.trimmed
        guard !query.isEmpty else { return [] }
        generation += 1
        let mine = generation
        isSearching = true
        errorMessage = nil
        results = []
        do {
            let found = try await SearchEngine.perform(query: query, region: region)
            guard mine == generation else { return [] }
            results = found
            hasSearched = true
            isSearching = false
            return found
        } catch {
            guard mine == generation else { return [] }
            isSearching = false
            if let mkError = error as? MKError, mkError.code == .placemarkNotFound {
                results = []
                hasSearched = true
                return []
            }
            errorMessage = SearchErrorMessage.make(error)
            return []
        }
    }

    func reset() {
        generation += 1
        suggestions = []
        results = []
        isSearching = false
        hasSearched = false
        errorMessage = nil
        completer.queryFragment = ""
    }
}

extension SearchService: MKLocalSearchCompleterDelegate {
    nonisolated func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        let items = completer.results.prefix(8).map {
            Suggestion(title: $0.title, subtitle: $0.subtitle)
        }
        MainActor.assumeIsolated {
            self.suggestions = items
        }
    }

    nonisolated func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        let message = SearchErrorMessage.make(error)
        MainActor.assumeIsolated {
            self.errorMessage = message
        }
    }
}
