import Foundation

public struct Bulletin: Decodable, Equatable, Sendable {
    public let schemaVersion: Int
    public let issuedAt: Date
    public let stations: [Station]

    public struct Station: Decodable, Equatable, Identifiable, Sendable {
        public let id: String
        public let name: String
        public let days: [Day]
    }

    public struct Day: Decodable, Equatable, Identifiable, Sendable {
        public var id: String { date }
        public let date: String
        public let condition: Condition
        public let highC: Int
        public let lowC: Int
    }

    public enum Condition: String, Decodable, Sendable {
        case clear, clouds, rain, fog
    }

    static func decode(_ data: Data) throws -> Self {
        guard data.count <= BulletinArchive.byteLimit else { throw BulletinError.tooLarge }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let bulletin: Self
        do {
            bulletin = try decoder.decode(Self.self, from: data)
        } catch {
            throw BulletinError.invalid("Check the JSON fields, units and issue timestamp.")
        }

        guard bulletin.schemaVersion == 1 else { throw BulletinError.unsupportedVersion }
        let stations = bulletin.stations
        guard (1...64).contains(stations.count), Set(stations.map(\.id)).count == stations.count else {
            throw BulletinError.invalid("Include 1 to 64 stations with distinct IDs.")
        }

        let dayFormat = DateFormatter()
        dayFormat.locale = Locale(identifier: "en_US_POSIX")
        dayFormat.calendar = Calendar(identifier: .gregorian)
        dayFormat.timeZone = TimeZone(secondsFromGMT: 0)
        dayFormat.dateFormat = "yyyy-MM-dd"
        dayFormat.isLenient = false
        let issueDay = dayFormat.string(from: bulletin.issuedAt)

        for station in stations {
            guard (1...12).contains(station.id.utf8.count),
                  station.id.utf8.allSatisfy({ (65...90).contains($0) || (48...57).contains($0) }),
                  station.name == station.name.trimmingCharacters(in: .whitespacesAndNewlines),
                  station.name.unicodeScalars.allSatisfy({ $0.properties.generalCategory != .control }),
                  (1...60).contains(station.name.count), (1...7).contains(station.days.count) else {
                throw BulletinError.invalid("Check the station ID, display name and number of days.")
            }
            var previous: String?
            for day in station.days {
                guard let date = dayFormat.date(from: day.date), dayFormat.string(from: date) == day.date,
                      day.date >= issueDay, previous.map({ $0 < day.date }) ?? true,
                      (-90...60).contains(day.lowC), day.highC >= day.lowC,
                      day.highC <= 60 else {
                    throw BulletinError.invalid("Check forecast dates and Celsius ranges for \(station.id).")
                }
                previous = day.date
            }
        }
        return bulletin
    }
}

public enum BulletinError: LocalizedError, Equatable {
    case tooLarge
    case unsupportedVersion
    case invalid(String)
    case olderIssue
    case conflictingIssue
    case missingSample

    public var errorDescription: String? {
        switch self {
        case .tooLarge: "The bulletin exceeds 64 KiB."
        case .unsupportedVersion: "This app reads version 1 bulletins."
        case .invalid(let reason): reason
        case .olderIssue: "A newer bulletin is already saved."
        case .conflictingIssue: "A different bulletin already uses that issue time."
        case .missingSample: "The sample bulletin is missing."
        }
    }
}
