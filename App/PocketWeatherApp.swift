import SwiftUI

@main
@MainActor
struct PocketWeatherApp: App {
    @StateObject private var model: WeatherModel

    init() {
        var directory = URL.applicationSupportDirectory.appending(path: "PocketWeather")
        #if DEBUG
        if let value = ProcessInfo.processInfo.environment["WEATHER_TEST_STORE"],
           let id = UUID(uuidString: value) {
            directory.append(path: id.uuidString)
        }
        #endif
        _model = StateObject(wrappedValue: WeatherModel(file: directory.appending(path: "bulletin.json")))
    }

    var body: some Scene {
        WindowGroup {
            WeatherLog(model: model)
        }
    }
}
