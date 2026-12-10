//
//  RunsUITests.swift
//  Tests
//
//  Created by Pavlo Mytrovtsiy on 30/11/2026.
//  Using Swift 5 language mode.
//  Running on macOS 14.0 or later.
//
//  Copyright © 2026 Pavlo Mytrovtsiy. All rights reserved.
//

import XCTest

final class RunsUITests: XCTestCase {
    @MainActor
    func testFirstLaunchOffersLoginItemChoice() {
        let app = XCUIApplication()
        app.launchArguments += ["-hasCompletedWelcome", "NO"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Welcome to Runs"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["Open at Login"].exists)
        XCTAssertTrue(app.buttons["Not Now"].exists)
    }

    @MainActor
    func testMenuBarOpensServers() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-hasCompletedWelcome", "YES"]
        app.launch()

        let item = app.statusItems.firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 8))
        item.click()

        XCTAssertTrue(app.staticTexts["Servers"].waitForExistence(timeout: 5))
        let refresh = app.buttons["Refresh servers"]
        XCTAssertTrue(refresh.exists)
        XCTAssertTrue(app.buttons["Quit Runs"].exists)
        XCTAssertFalse(app.buttons["Overview"].exists)
        XCTAssertFalse(app.buttons["Docker"].exists)
        XCTAssertFalse(app.buttons["Git"].exists)
        let search = app.textFields["server-search"]
        XCTAssertTrue(search.exists)
        XCTAssertGreaterThan(refresh.frame.minY, search.frame.maxY)
        XCTAssertLessThan(refresh.frame.maxX, search.frame.midX)

        let settings = app.buttons["Server settings"]
        XCTAssertTrue(settings.exists)
        settings.click()
        XCTAssertTrue(app.staticTexts["Settings"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.checkBoxes["Show process IDs"].exists)
        XCTAssertTrue(app.checkBoxes["Show system servers"].exists)
        XCTAssertTrue(app.checkBoxes["Open at login"].exists)
        app.buttons["Back to Servers"].click()
        XCTAssertTrue(app.staticTexts["Servers"].waitForExistence(timeout: 5))

        let window = app.windows.firstMatch
        if window.exists {
            let screenshot = XCTAttachment(screenshot: window.screenshot())
            screenshot.name = "Servers"
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
    }
}
