XCODEBUILD := xcodebuild -project Runs.xcodeproj -scheme Runs -destination 'platform=macOS'

.PHONY: build test lint

build:
	$(XCODEBUILD) build

test:
	$(XCODEBUILD) -parallel-testing-enabled NO test

lint:
	swiftlint lint --strict
