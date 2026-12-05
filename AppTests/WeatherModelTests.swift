import XCTest
@testable import PocketWeather

@MainActor
final class WeatherModelTests: XCTestCase {
    private func cacheFile() throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        addTeardownBlock { try FileManager.default.removeItem(at: directory) }
        return directory.appending(path: "saved.json")
    }

    func testRelaunchRestoresTheBundledSampleFromDisk() throws {
        let file = try cacheFile()
        let first = WeatherModel(file: file)
        XCTAssertNil(first.bulletin)
        XCTAssertNil(first.errorMessage)
        first.loadSample()
        XCTAssertNil(first.errorMessage)
        XCTAssertEqual(first.bulletin?.stations.map(\.name), ["Kite Basin", "Moth Quarry", "Copper Step"])
        let reopened = WeatherModel(file: file)
        XCTAssertEqual(reopened.bulletin, first.bulletin)
        XCTAssertNil(reopened.errorMessage)
    }

    func testBadImportLeavesDisplayedAndArchivedStationsIntact() throws {
        let file = try cacheFile()
        let model = WeatherModel(file: file)
        model.loadSample()
        let original = try XCTUnwrap(model.bulletin)
        let invalid = file.deletingLastPathComponent().appending(path: "invalid.json")
        try Data("{}".utf8).write(to: invalid)
        model.importFile(invalid)
        XCTAssertNotNil(model.errorMessage)
        XCTAssertEqual(model.bulletin, original)
        XCTAssertEqual(WeatherModel(file: file).bulletin, original)
    }

    func testImportFromFilesReplacesTheIssue() throws {
        let file = try cacheFile()
        let model = WeatherModel(file: file)
        model.loadSample()
        let updated = try String(contentsOf: file, encoding: .utf8)
            .replacingOccurrences(of: "06:00:00Z", with: "07:00:00Z")
        let source = file.deletingLastPathComponent().appending(path: "next.json")
        try Data(updated.utf8).write(to: source)
        let original = try XCTUnwrap(model.bulletin)
        model.importFile(source)
        XCTAssertNil(model.errorMessage)
        XCTAssertEqual(model.bulletin?.issuedAt.timeIntervalSince(original.issuedAt), 3600)
    }
}
