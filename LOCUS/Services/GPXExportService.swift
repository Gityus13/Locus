import Foundation

enum GPXError: LocalizedError {
    case invalidCoordinate
    case writeFailed(String)

    var errorDescription: String? {
        switch self {
        case .invalidCoordinate:
            "The coordinate is outside the valid range, so a GPX file can't be created."
        case .writeFailed(let reason):
            "The GPX file couldn't be written: \(reason)"
        }
    }
}

/// Builds GPX 1.1 files that Xcode accepts as location simulation resources.
enum GPXExportService {
    static func makeGPX(name: String, coordinate: Coordinate, date: Date = .now) throws -> String {
        guard coordinate.isValid else { throw GPXError.invalidCoordinate }
        let lat = String(format: "%.6f", coordinate.latitude)
        let lon = String(format: "%.6f", coordinate.longitude)
        let label = escape(name.trimmed.isEmpty ? "LOCUS Location" : name.trimmed)
        let time = date.formatted(.iso8601)
        return """
        <?xml version="1.0" encoding="UTF-8"?>
        <gpx version="1.1" creator="LOCUS" xmlns="http://www.topografix.com/GPX/1/1" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:schemaLocation="http://www.topografix.com/GPX/1/1 http://www.topografix.com/GPX/1/1/gpx.xsd">
          <metadata>
            <name>\(label)</name>
            <time>\(time)</time>
          </metadata>
          <wpt lat="\(lat)" lon="\(lon)">
            <name>\(label)</name>
          </wpt>
        </gpx>

        """
    }

    /// Writes the GPX file to the temporary directory and returns its URL.
    static func writeFile(name: String, coordinate: Coordinate) throws -> URL {
        let gpx = try makeGPX(name: name, coordinate: coordinate)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName(for: name))
        do {
            try gpx.write(to: url, atomically: true, encoding: .utf8)
        } catch {
            throw GPXError.writeFailed(error.localizedDescription)
        }
        return url
    }

    static func fileName(for name: String) -> String {
        let slug = name.lowercased()
            .map { $0.isLetter || $0.isNumber ? String($0) : "-" }
            .joined()
            .split(separator: "-", omittingEmptySubsequences: true)
            .joined(separator: "-")
        let trimmed = String(slug.prefix(40))
        return "LOCUS-\(trimmed.isEmpty ? "location" : trimmed).gpx"
    }

    private static func escape(_ text: String) -> String {
        text
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&apos;")
    }
}
