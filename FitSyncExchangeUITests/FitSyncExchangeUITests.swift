import XCTest
import XCUIAutomation

@MainActor
final class FitSyncExchangeUITests: XCTestCase {
    func testRepeatedHealthReviewNavigation() {
        let app = XCUIApplication()
        app.launchArguments = ["-exchangeUITests", "-healthReviewUITest", "-healthImport", "YES"]
        app.launch()
        let review = app.buttons["Import or Link Workouts"]
        for _ in 0..<3 {
            XCTAssertTrue(review.waitForExistence(timeout: 6))
            if !review.isHittable { app.swipeUp() }
            review.tap()
            let page = app.navigationBars["Review Workouts"]
            XCTAssertTrue(page.waitForExistence(timeout: 5))
            page.buttons.element(boundBy: 0).tap()
        }
        XCTAssertTrue(app.buttons["Review Health permissions"].waitForExistence(timeout: 5))
    }

    func testReviewSaveAndExport() {
        let app = XCUIApplication()
        app.launchArguments = ["-exchangeUITests"]
        app.launchEnvironment["EXCHANGE_FIXTURE"] = #"{"format":"FitSync","version":1,"type":"exercises","units":"kg","payload":{"exercises":[{"name":"Café Press","type":"strength"}]}}"#
        app.launch()
        app.buttons["Import from Files or Paste"].tap()
        app.buttons["Review Import"].tap()
        let unresolved = app.buttons["exchange.match.Café Press"]
        XCTAssertTrue(unresolved.waitForExistence(timeout: 6))
        XCTAssertFalse(app.buttons["Save as New"].isEnabled)
        unresolved.tap()
        app.buttons["Create Custom (strength)"].tap()
        app.buttons["Save as New"].tap()
        app.buttons["Save Import"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Saved '")).firstMatch.waitForExistence(timeout: 6))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.buttons["Export Plans, Exercises or Templates"].tap()
        app.buttons.containing(NSPredicate(format: "label CONTAINS 'Export'")).firstMatch.tap()
        app.buttons["Exercises"].tap()
        app.buttons["Café Press"].tap()
        app.buttons["exchange.preview"].tap()
        XCTAssertTrue(app.buttons["Copy JSON"].waitForExistence(timeout: 6))
        XCTAssertTrue(app.buttons["Save to Files"].exists)
    }

    func testInvalidResponse() {
        let app = XCUIApplication()
        app.launchArguments = ["-exchangeUITests"]
        app.launchEnvironment["EXCHANGE_FIXTURE"] = "{"
        app.launch()
        app.buttons["Import from Files or Paste"].tap()
        app.buttons["Review Import"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Expected a FitSync'")).firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Save as New"].exists)
    }
}
