import XCTest

final class HomeGymUITests: XCTestCase {
    func testLandscapeSessionAndHistory() {
        let app = XCUIApplication()
        app.launch()
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(app.buttons["Start session"].waitForExistence(timeout: 10))
        assertWholeBlockVisible(app)
        capture("Landscape whiteboard")
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Easy march")).firstMatch.tap()
        XCTAssertTrue(app.staticTexts["A gentle standing warm-up."].waitForExistence(timeout: 5))
        XCTAssertTrue(app.images["exercise-position-picture"].waitForExistence(timeout: 5))
        let enlarge = app.descendants(matching: .any)["enlarge-exercise-picture"].firstMatch
        for _ in 0..<6 {
            if enlarge.isHittable { break }
            let list = app.collectionViews.firstMatch
            list.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75)).press(forDuration: 0.05, thenDragTo: list.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)))
        }
        XCTAssertTrue(enlarge.isHittable, app.debugDescription)
        enlarge.tap()
        let largePicture = app.images["enlarged-exercise-position-picture"]
        XCTAssertTrue(largePicture.waitForExistence(timeout: 5))
        largePicture.pinch(withScale: 1.5, velocity: 1)
        capture("Enlarged exercise position picture")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        let technique = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Stand tall near a stable support.")).firstMatch
        for _ in 0..<5 {
            if technique.exists { break }
            app.swipeUp()
        }
        XCTAssertTrue(technique.waitForExistence(timeout: 5))
        capture("Exercise instructions")
        app.buttons["Done"].tap()
        app.buttons["Strength"].tap()
        app.buttons["Bike"].tap()
        app.buttons["Start session"].tap()
        XCTAssertTrue(app.buttons["Pause session"].exists)
        XCTAssertTrue(app.staticTexts["Strength not started"].exists)
        XCTAssertEqual(app.staticTexts["strength-countdown"].label, "04:00")
        XCTAssertFalse(app.buttons["Next block"].isEnabled)
        // Verify several real timer ticks on Bike leave the board waiting.
        RunLoop.current.run(until: Date().addingTimeInterval(3))
        XCTAssertEqual(app.staticTexts["strength-countdown"].label, "04:00")
        capture("Bike session with strength waiting")
        let beforeBackground = seconds(app.staticTexts["session-elapsed"].label)
        XCUIDevice.shared.press(.home)
        RunLoop.current.run(until: Date().addingTimeInterval(6))
        app.activate()
        XCTAssertTrue(app.buttons["Pause session"].waitForExistence(timeout: 10), "Backgrounding must not pause the session")
        XCTAssertGreaterThanOrEqual(seconds(app.staticTexts["session-elapsed"].label), beforeBackground + 5)
        XCTAssertEqual(app.staticTexts["strength-countdown"].label, "04:00")
        capture("Session continues after Home screen")
        app.buttons["Start strength"].tap()
        XCTAssertTrue(app.buttons["Pause strength"].exists)
        app.buttons["Next block"].tap()
        XCTAssertTrue(app.staticTexts["Push + pull"].exists)
        assertWholeBlockVisible(app)
        capture("Entire first strength block in landscape")
        app.buttons["Pause strength"].tap()
        XCTAssertTrue(app.buttons["Pause session"].exists)
        XCTAssertTrue(app.staticTexts["Strength paused"].exists)
        XCTAssertFalse(app.buttons["Next block"].isEnabled)
        app.buttons["Resume strength"].tap()
        app.buttons["Strength"].tap()
        app.buttons["Run"].tap()
        XCTAssertTrue(app.buttons["Pause session"].exists, "Changing activity must leave the session running")
        XCTAssertTrue(app.buttons["Resume strength"].exists)
        XCTAssertFalse(app.buttons["Next block"].isEnabled)
        app.buttons["Resume strength"].tap()
        app.buttons["Next block"].tap()
        XCTAssertTrue(app.staticTexts["Arms + core"].exists)
        assertWholeBlockVisible(app)
        app.buttons["Pause session"].tap()
        XCTAssertTrue(app.buttons["Resume session"].exists)
        capture("Paused second block")
        app.buttons["Finish"].tap()
        app.buttons["Finish & save"].tap()
        app.buttons["History"].tap()
        XCTAssertTrue(app.buttons["Prepare history CSV"].waitForExistence(timeout: 5))
        app.buttons["Prepare history CSV"].tap()
        XCTAssertTrue(app.buttons["Share CSV"].waitForExistence(timeout: 5))
        capture("Saved session and CSV")
    }
    private func seconds(_ label: String) -> Int {
        label.split(separator: ":").reduce(0) { $0 * 60 + (Int($1) ?? 0) }
    }
    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name; attachment.lifetime = .keepAlways; add(attachment)
    }
    private func assertWholeBlockVisible(_ app: XCUIApplication) {
        let screen = app.windows.firstMatch.frame
        let controlsTop = app.buttons["Finish"].frame.minY
        for index in 0..<4 {
            let row = app.buttons["board-exercise-\(index)"]
            XCTAssertTrue(row.exists && row.isHittable, "Exercise \(index + 1) must be visible without scrolling")
            XCTAssertGreaterThan(row.frame.height, 25)
            XCTAssertGreaterThanOrEqual(row.frame.minX, screen.minX)
            XCTAssertLessThanOrEqual(row.frame.maxX, screen.maxX)
            XCTAssertGreaterThanOrEqual(row.frame.minY, screen.minY)
            XCTAssertLessThanOrEqual(row.frame.maxY, controlsTop, "All four rows must fit above the controls")
        }
    }
}
