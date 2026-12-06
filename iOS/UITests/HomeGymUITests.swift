import XCTest

final class HomeGymUITests: XCTestCase {
    func testLandscapeSessionAndHistory() {
        let app = XCUIApplication()
        app.launch()
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(app.buttons["Start session"].waitForExistence(timeout: 10))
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
        app.buttons["Start session"].tap()
        XCTAssertTrue(app.buttons["Pause"].exists)
        app.buttons["Strength"].tap()
        app.buttons["Run"].tap()
        XCTAssertTrue(app.buttons["Pause"].exists, "Changing activity must leave the session running")
        app.buttons["Next block"].tap()
        XCTAssertTrue(app.staticTexts["Push + pull"].exists)
        app.buttons["Next block"].tap()
        XCTAssertTrue(app.staticTexts["Arms + core"].exists)
        app.buttons["Pause"].tap()
        XCTAssertTrue(app.buttons["Resume"].exists)
        capture("Paused second block")
        app.buttons["Finish"].tap()
        app.buttons["Finish & save"].tap()
        app.buttons["History"].tap()
        XCTAssertTrue(app.buttons["Prepare history CSV"].waitForExistence(timeout: 5))
        app.buttons["Prepare history CSV"].tap()
        XCTAssertTrue(app.buttons["Share CSV"].waitForExistence(timeout: 5))
        capture("Saved session and CSV")
    }
    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name; attachment.lifetime = .keepAlways; add(attachment)
    }
}
