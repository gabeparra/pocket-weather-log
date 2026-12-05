import XCTest

@MainActor
final class WeatherLogUITests: XCTestCase {
    private func isolatedApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["WEATHER_TEST_STORE"] = UUID().uuidString
        app.launch()
        return app
    }

    func testSampleStationsSurviveAppTermination() {
        let app = isolatedApp()
        XCTAssertTrue(app.buttons["Load sample"].waitForExistence(timeout: 5))
        app.buttons["Load sample"].tap()
        XCTAssertTrue(app.buttons["station-KITE"].waitForExistence(timeout: 5))
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["station-KITE"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["station-COPPER"].exists)
        XCTAssertFalse(app.buttons["Load sample"].exists)
        saveScreen("station-list")
    }

    func testNavigateFromStationToItsThreeDayOutlook() {
        let app = isolatedApp()
        app.buttons["Load sample"].tap()
        let station = app.buttons["station-MOTH"]
        XCTAssertTrue(station.waitForExistence(timeout: 5))
        station.tap()
        XCTAssertTrue(app.navigationBars["Moth Quarry"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["forecast-2026-01-17"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["forecast-2026-01-19"].exists)
        saveScreen("station-detail")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons["station-KITE"].waitForExistence(timeout: 5))
    }

    private func saveScreen(_ name: String) {
        let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
    }
}
