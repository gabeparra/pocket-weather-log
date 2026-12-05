# Pocket Weather Log

A SwiftUI iOS app for reading a small weather bulletin offline. Load the bundled sample or import a JSON bulletin from Files, choose a station and read its daily highs, lows and conditions. The sample contains three invented stations and three days of synthetic weather. The app saves one bulletin in Application Support and restores it on launch.

The station list uses the dark panels and blue accents from [my portfolio](https://gabrielparra.dev). On a station’s detail screen, the three temperature ranges share one scale so you can compare days at a glance.

## Run on iOS

Open `PocketWeather.xcodeproj` in Xcode, choose the shared **PocketWeather** scheme and select an iPhone simulator with iOS 17 or later. Run the app and tap **Load sample**. Open **Moth Quarry** to see its three-day outlook. Terminate the app and launch it again to read the saved bulletin.

To try an import, copy [the sample JSON](WeatherCore/Sources/WeatherCore/Resources/SampleBulletin.json), change `issuedAt` to a later hour on the same day, edit a temperature and save it in Files on the simulator. Tap **Import bulletin** and select the file.

## What the package does

`WeatherCore` bounds each import at 64 KiB and validates the complete bulletin before an atomic file replacement. Version 1 uses UTC issue dates, distinct station IDs, one to seven ordered daily forecasts per station and integer Celsius temperatures. An older bulletin or a conflicting revision with the same timestamp leaves the previous cache intact. Importing identical content again reuses the saved issue. A valid explicit import can repair damaged cache contents.

## Verification

```sh
make test        # installed Swift 6 toolchain
make test-linux  # pinned Swift 6.2.4 Linux image with Podman
make test-ios    # Xcode with an iPhone 17 simulator
```

On Linux, ten package XCTest cases exercise file import, source deletion, offline restore through a new archive instance, corrupt-cache recovery, replay, date and temperature checks, and size limits.

The Xcode scheme includes three app XCTest cases for the observable model and two XCUITests for station navigation and restoration after termination. GitHub Actions has separate Linux and macOS jobs. The macOS job builds the app, runs both test bundles on an iPhone simulator and exports screenshots from the station list and daily forecast tests. Fedora runs the package suite. See [the workflow runs](https://github.com/gabeparra/pocket-weather-log/actions/workflows/ci.yml) for simulator results.

## Limits

Personal lab with file-based synthetic forecasts. No location permission, weather-provider account or network connection is needed. The cache supports one app writer and holds one issue. Live forecasting, multi-device sync, physical-device testing, App Store distribution and production use are outside the tested scope.

MIT licensed. See [LICENSE](LICENSE).
