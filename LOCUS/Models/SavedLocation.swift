import Foundation
import SwiftData

@Model
final class SavedLocation {
    var id: UUID
    var name: String
    var latitude: Double
    var longitude: Double
    var address: String?
    var createdAt: Date
    var isFavourite: Bool
    /// True only for the optional example the user can add from an empty list.
    var isSample: Bool

    init(
        name: String,
        coordinate: Coordinate,
        address: String? = nil,
        isFavourite: Bool = false,
        isSample: Bool = false
    ) {
        self.id = UUID()
        self.name = name
        self.latitude = coordinate.latitude
        self.longitude = coordinate.longitude
        self.address = address
        self.createdAt = .now
        self.isFavourite = isFavourite
        self.isSample = isSample
    }

    var coordinate: Coordinate {
        Coordinate(latitude: latitude, longitude: longitude)
    }
}
