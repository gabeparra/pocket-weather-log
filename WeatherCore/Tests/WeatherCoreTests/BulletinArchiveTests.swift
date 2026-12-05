import Foundation
import XCTest
@testable import WeatherCore

final class BulletinArchiveTests: XCTestCase {
    private func archive() throws -> BulletinArchive {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        addTeardownBlock { try FileManager.default.removeItem(at: dir) }
        return BulletinArchive(file: dir.appendingPathComponent("cache/bulletin.json"))
    }

    private let issue = """
    {"schemaVersion":1,"issuedAt":"2026-01-17T06:00:00Z","stations":[
      {"id":"KITE","name":"Kite Basin","days":[
        {"date":"2026-01-17","condition":"rain","highC":11,"lowC":6},
        {"date":"2026-01-18","condition":"clear","highC":15,"lowC":4}]}]}
    """

    func testFirstLaunchIsEmpty() throws {
        let store = try archive()
        XCTAssertNil(try store.restore())
        XCTAssertFalse(FileManager.default.fileExists(atPath: store.file.path))
    }

    func testSampleCanBeReadByANewArchiveWithoutItsSource() throws {
        let store = try archive()
        let sample = try store.importSample()
        XCTAssertEqual(sample.stations.map(\.id), ["KITE", "MOTH", "COPPER"])
        XCTAssertTrue(sample.stations.allSatisfy { $0.days.count == 3 })
        XCTAssertEqual(try BulletinArchive(file: store.file).restore(), sample)
    }

    func testFileImportIsIndependentOfTheSourceFileAfterward() throws {
        let store = try archive()
        let source = store.file.deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("feed.json")
        try Data(issue.utf8).write(to: source)
        let saved = try store.importFile(source)
        try FileManager.default.removeItem(at: source)
        XCTAssertThrowsError(try store.importFile(source))
        let restored = try XCTUnwrap(BulletinArchive(file: store.file).restore())
        XCTAssertEqual(saved, restored)
        XCTAssertEqual(restored.stations[0].days.map(\.condition), [.rain, .clear])
    }

    func testReimportWithDifferentWhitespaceIsIdempotent() throws {
        let store = try archive()
        let first = Data(issue.utf8)
        let old = try store.save(first)
        XCTAssertEqual(try store.save(Data((issue + "\n").utf8)), old)
        XCTAssertEqual(try Data(contentsOf: store.file), first)
    }

    func testNewerIssueReplacesOlderAndLateReplayCannotRollItBack() throws {
        let store = try archive()
        let old = Data(issue.utf8)
        try store.save(old)
        let next = issue.replacingOccurrences(of: "06:00:00", with: "08:00:00")
            .replacingOccurrences(of: "rain", with: "fog")
        let newer = try store.save(Data(next.utf8))
        XCTAssertEqual(newer.stations[0].days[0].condition, .fog)
        XCTAssertThrowsError(try store.save(old)) { XCTAssertEqual($0 as? BulletinError, .olderIssue) }
        XCTAssertEqual(try store.restore(), newer)
    }

    func testConflictingIssuePreservesOriginalBytes() throws {
        let store = try archive()
        try store.save(Data(issue.utf8))
        let changed = issue.replacingOccurrences(of: "rain", with: "fog")
        XCTAssertThrowsError(try store.save(Data(changed.utf8))) {
            XCTAssertEqual($0 as? BulletinError, .conflictingIssue)
        }
        XCTAssertEqual(try Data(contentsOf: store.file), Data(issue.utf8))
    }

    func testInvalidDatesForecastOrderAndTemperaturesPreserveCache() throws {
        let store = try archive()
        let previous = try store.importSample()
        for (from, to) in [
            ("2026-01-18", "2026-02-30"), ("2026-01-18", "2026-1-18"),
            ("2026-01-18", "2026-01-17"), ("2026-01-18", "2026-01-16"),
            ("11,", "5,"), ("15,", "61,"), ("rain", "unknown"), ("06:00:00Z", "bad")
        ] {
            let changed = issue.replacingOccurrences(of: from, with: to)
            XCTAssertThrowsError(try store.save(Data(changed.utf8))) {
                guard case .invalid = $0 as? BulletinError else { return XCTFail("Unexpected error \($0)") }
            }
        }
        XCTAssertEqual(try store.restore(), previous)
    }

    private func bulletin(issuedAt: String, forecastDay: String) -> Data {
        Data("""
        {"schemaVersion":1,"issuedAt":"\(issuedAt)","stations":[{"id":"KITE","name":"Kite Basin",
        "days":[{"date":"\(forecastDay)","condition":"clear","lowC":7,"highC":17}]}]}
        """.utf8)
    }

    func testImpossibleIssueTimeCannotReplaceTheSavedBulletin() throws {
        let store = try archive()
        let previous = try store.importSample()
        let bytes = try Data(contentsOf: store.file)
        for stamp in [
            "2026-02-29T06:00:00Z", "2026-02-30T06:00:00Z", "2026-02-28T25:10:00Z",
            "2026-02-28T23:60:00Z", "2026-02-28T24:01:00Z", "2026-02-28T24:00:00.1Z",
            "2026-02-28T06:00:00+12:75",
            "2026-02-28T06:00:00Z (draft)"
        ] {
            XCTAssertThrowsError(try store.save(bulletin(issuedAt: stamp, forecastDay: "2026-03-03")), stamp)
            XCTAssertEqual(try Data(contentsOf: store.file), bytes, stamp)
        }
        XCTAssertEqual(try store.restore(), previous)
    }

    func testLeapDayOffsetsAndSubsecondRevisionsKeepTheirInstants() throws {
        let store = try archive()
        let day = "2028-03-01"
        let first = try store.save(bulletin(issuedAt: "2028-02-29T23:30:00.123100-03:00", forecastDay: day))
        let replay = try store.save(bulletin(issuedAt: "2028-03-01T02:30:00.123100Z", forecastDay: day))
        XCTAssertEqual(replay, first)
        let next = try store.save(bulletin(issuedAt: "2028-03-01T02:30:00.123900Z", forecastDay: day))
        XCTAssertGreaterThan(next.issuedAt, first.issuedAt)
        XCTAssertEqual(try store.restore(), next)

        let endOfDay = try archive()
        let midnight = try endOfDay.save(bulletin(issuedAt: "2028-02-29T24:00:00Z", forecastDay: day))
        XCTAssertEqual(try endOfDay.save(bulletin(issuedAt: "2028-03-01T00:00:00Z", forecastDay: day)), midnight)
    }

    func testStationNamesRejectControlCharactersButKeepJoinedEmoji() throws {
        let store = try archive()
        let previous = try store.importSample()
        for name in [#"Kite\u0000Basin"#, #"Kite\u0007Basin"#, #"Kite\tBasin"#, #"Kite\u007FBasin"#] {
            let changed = issue.replacingOccurrences(of: "Kite Basin", with: name)
            XCTAssertThrowsError(try store.save(Data(changed.utf8))) {
                guard case .invalid = $0 as? BulletinError else { return XCTFail("Unexpected error \($0)") }
            }
        }
        XCTAssertEqual(try store.restore(), previous)
        let family = issue.replacingOccurrences(of: "Kite Basin", with: "Kite Basin \u{1F468}\u{200D}\u{1F469}")
        XCTAssertEqual(try archive().save(Data(family.utf8)).stations[0].name, "Kite Basin \u{1F468}\u{200D}\u{1F469}")
    }

    func testDuplicateStationAndUnsupportedSchemaAreRejected() throws {
        let store = try archive()
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(issue.utf8)) as? [String: Any])
        let stations = try XCTUnwrap(json["stations"] as? [[String: Any]])
        json["stations"] = stations + stations
        XCTAssertThrowsError(try store.save(JSONSerialization.data(withJSONObject: json)))
        json["stations"] = stations
        json["schemaVersion"] = 2
        XCTAssertThrowsError(try store.save(JSONSerialization.data(withJSONObject: json))) {
            XCTAssertEqual($0 as? BulletinError, .unsupportedVersion)
        }
        XCTAssertNil(try store.restore())
    }

    func testSizeLimitAppliesToFileAndMemoryImports() throws {
        let store = try archive()
        let sample = try store.importSample()
        let excess = Data(repeating: 32, count: BulletinArchive.byteLimit + 1)
        let source = store.file.deletingLastPathComponent().appendingPathComponent("oversized.json")
        try excess.write(to: source)
        XCTAssertThrowsError(try store.importFile(source)) { XCTAssertEqual($0 as? BulletinError, .tooLarge) }
        XCTAssertThrowsError(try store.save(excess)) { XCTAssertEqual($0 as? BulletinError, .tooLarge) }
        XCTAssertEqual(try store.restore(), sample)
    }

    func testCorruptCacheIsReportedAndAValidExplicitImportRepairsIt() throws {
        let store = try archive()
        _ = try store.importSample()
        try Data("broken".utf8).write(to: store.file)
        XCTAssertThrowsError(try store.restore())
        XCTAssertEqual(try Data(contentsOf: store.file), Data("broken".utf8))
        let repaired = try store.save(Data(issue.utf8))
        XCTAssertEqual(try store.restore(), repaired)
    }
}
