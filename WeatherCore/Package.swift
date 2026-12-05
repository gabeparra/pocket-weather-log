// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "WeatherCore",
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [.library(name: "WeatherCore", targets: ["WeatherCore"])],
    targets: [
        .target(name: "WeatherCore", resources: [.copy("Resources/SampleBulletin.json")]),
        .testTarget(name: "WeatherCoreTests", dependencies: ["WeatherCore"])
    ]
)
