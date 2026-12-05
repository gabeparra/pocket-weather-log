.PHONY: test test-linux test-ios
ENGINE ?= podman
SWIFT_IMAGE = docker.io/library/swift:6.2.4-noble@sha256:0d7fe11f21b21b0c5ee4100dea8b1c002ee80ef9768c8800a27ecb0fea6f7a95

test:
	swift test --package-path WeatherCore

test-linux:
	$(ENGINE) run --rm -v "$(CURDIR):/src:ro,Z" -w /src $(SWIFT_IMAGE) swift test --package-path WeatherCore --scratch-path /tmp/weather-build

test-ios:
	xcodebuild test -project PocketWeather.xcodeproj -scheme PocketWeather \
	  -destination 'platform=iOS Simulator,name=iPhone 17,OS=latest' \
	  -parallel-testing-enabled NO $(XCODE_TEST_FLAGS)
