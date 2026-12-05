# Pocket Weather Log

A SwiftUI iOS app for reading a small weather bulletin offline. Load the bundled sample or import a JSON bulletin from Files, choose a station and read its daily highs, lows and conditions. The sample contains three invented stations and three days of synthetic weather. The app saves one bulletin in Application Support and restores it on launch.

<p>
  <img src="docs/stations.png" alt="Restored station list with the bulletin date and each station's high and low" width="255">
  <img src="docs/forecast.png" alt="Moth Quarry's three-day forecast with daily lows and highs on the same Celsius scale" width="255">
</p>

The station list uses the dark panels and blue accents from [my portfolio](https://gabrielparra.dev). On a station’s detail screen, the three temperature ranges share one scale so you can compare days at a glance.

## Run on iOS

Open `PocketWeather.xcodeproj` in Xcode, choose the shared **PocketWeather** scheme and select an iPhone simulator with iOS 17 or later. Run the app and tap **Load sample**. Open **Moth Quarry** to see its three-day outlook. Terminate the app and launch it again to read the saved bulletin.

To try an import, copy [the sample JSON](WeatherCore/Sources/WeatherCore/Resources/SampleBulletin.json), change `issuedAt` to a later hour on the same day, edit a temperature and save it in Files on the simulator. Tap **Import bulletin** and select the file.

## What the package does

`WeatherCore` bounds each import at 64 KiB and validates the complete bulletin before an atomic file replacement. Version 1 uses UTC issue dates, distinct station IDs, station names without control characters, one to seven ordered daily forecasts per station and integer Celsius temperatures. An older bulletin or a conflicting revision with the same timestamp leaves the previous cache intact. Importing identical content again reuses the saved issue. A valid explicit import can repair damaged cache contents.

## Verification

```sh
make test        # installed Swift 6 toolchain
make test-linux  # pinned Swift 6.2.4 Linux image with Podman
make test-ios    # Xcode with an iPhone 17 simulator
```

I ran eleven package XCTest cases from a fresh clone on Fedora. They exercise file import, source deletion, offline restore through a new archive instance, corrupt-cache recovery, replay, date, temperature and station name checks, and size limits. GitHub Actions also runs these tests on Linux.

I verified the iOS build after publication on GitHub's macOS runner. The three app XCTest cases cover loading the sample, importing a newer file and preserving the cache after an invalid import. The two XCUITests open Moth Quarry's forecast and verify that the station list survives termination and relaunch. The screenshots above came from the passing iPhone 17 simulator run on iOS 26.5. [Simulator results](https://github.com/gabeparra/pocket-weather-log/actions/runs/47464307074)

## Limits

Personal lab with file-based synthetic forecasts. No location permission, weather-provider account or network connection is needed. The cache supports one app writer and holds one issue. Live forecasting, multi-device sync, physical-device testing, App Store distribution and production use are outside the tested scope.

MIT licensed. See [LICENSE](LICENSE).
