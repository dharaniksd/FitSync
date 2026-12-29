import XCTest
import XCUIAutomation

@MainActor
final class FitSyncExchangeUITests: XCTestCase {
    func testLibraryDisclosureAndFallback() {
        let app = XCUIApplication()
        app.launchArguments = ["-libraryUITests"]
        app.launch()
        for (name, message) in [
            ("High Plank", "AI-generated demonstration"),
            ("Long custom exercise", "General illustration · No demonstration attached")
        ] {
            let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", name)).firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 10))
            row.tap()
            XCTAssertTrue(app.staticTexts[message].waitForExistence(timeout: 5))
            if name != "High Plank" {
                XCTAssertFalse(app.staticTexts["AI-generated demonstration"].exists)
            }
            app.navigationBars.buttons.firstMatch.tap()
        }
    }

    func testLibraryAliasAndDetail() {
        let app = XCUIApplication()
        app.launchArguments = ["-libraryUITests"]
        app.launch()
        let search = app.textFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 12))
        search.tap()
        search.typeText("BB bench")
        let result = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Bench Press")).firstMatch
        XCTAssertTrue(result.waitForExistence(timeout: 5))
        result.tap()
        XCTAssertTrue(app.buttons["Add to favorites"].waitForExistence(timeout: 6))
        app.buttons["Add to favorites"].tap()
        XCTAssertTrue(app.buttons["Remove from favorites"].waitForExistence(timeout: 4))
    }

    func testHistorySwipeAndDiscard() {
        let app = XCUIApplication()
        app.launchArguments = ["-historyDraftUITests"]
        app.launch()
        let edit = app.buttons["Edit"].firstMatch
        XCTAssertTrue(edit.waitForExistence(timeout: 12))
        edit.tap()
        let notes = app.textFields.firstMatch
        XCTAssertTrue(notes.waitForExistence(timeout: 5))
        notes.tap()
        notes.typeText("Unsaved note")
        app.navigationBars["Edit Workout"].swipeDown()
        XCTAssertTrue(app.navigationBars["Edit Workout"].exists)
        app.buttons["Cancel"].tap()
        app.buttons["Discard Changes"].tap()
        XCTAssertTrue(edit.waitForExistence(timeout: 5))
        edit.tap()
        XCTAssertTrue(notes.waitForExistence(timeout: 5))
        XCTAssertNotEqual(notes.value as? String, "Unsaved note")
        notes.tap()
        notes.typeText("Saved note")
        app.buttons["Save"].tap()
        XCTAssertTrue(edit.waitForExistence(timeout: 5))
        edit.tap()
        XCTAssertTrue(notes.waitForExistence(timeout: 5))
        XCTAssertEqual(notes.value as? String, "Saved note")
    }

    func testHistoryLocalDeletionScope() {
        let app = XCUIApplication()
        app.launchArguments = ["-historyDraftUITests"]
        app.launch()
        let remove = app.buttons["Delete Workout from FitSync"]
        XCTAssertTrue(remove.waitForExistence(timeout: 12))
        if !remove.isHittable { app.swipeUp() }
        remove.tap()
        XCTAssertTrue(app.buttons["Delete Local Workout"].waitForExistence(timeout: 5))
        app.buttons["Cancel"].tap()
        XCTAssertTrue(remove.waitForExistence(timeout: 5))
        remove.tap()
        app.buttons["Delete Local Workout"].tap()
        XCTAssertTrue(app.staticTexts["No synthetic workouts"].waitForExistence(timeout: 5))
    }

    func testMobilitySetCard() {
        let app = XCUIApplication()
        app.launchArguments = ["-setCardUITests"]
        app.launchEnvironment["FITSYNC_TEST_MOVEMENT"] = "f43cb4ac-a93f-50b5-80b4-af407ad9686d"
        app.launch()
        let done = app.buttons["Complete Preview set 1"]
        XCTAssertTrue(done.waitForExistence(timeout: 10))
        XCTAssertTrue(app.textFields["Preview, set 1, repetitions"].exists)
        XCTAssertTrue(app.textFields["Preview, set 1, duration in minutes and seconds"].exists)
        XCTAssertFalse(app.textFields["Distance (m)"].exists)
        XCTAssertFalse(app.buttons["Preview, set 1, cardio level"].exists)
        let side = app.descendants(matching: .any)["tracking.side.1"].firstMatch
        XCTAssertTrue(side.waitForExistence(timeout: 3))
        side.tap()
        app.descendants(matching: .any)["Left"].firstMatch.tap()
        done.tap()
        XCTAssertTrue(app.buttons["Edit Preview set 1"].waitForExistence(timeout: 5))
    }

    func testMachineDistanceUnits() {
        let app = XCUIApplication()
        app.launchArguments = ["-setCardUITests"]
        app.launchEnvironment["FITSYNC_TEST_MOVEMENT"] = "948558fc-b5c8-5daa-b14d-390d29bf4c05"
        app.launch()
        let distance = app.textFields["Distance (m)"].firstMatch
        XCTAssertTrue(distance.waitForExistence(timeout: 10))
        XCTAssertFalse(app.textFields["Preview, set 1, repetitions"].exists)
        app.segmentedControls.firstMatch.buttons["km"].tap()
        XCTAssertTrue(app.textFields["Distance (km)"].firstMatch.waitForExistence(timeout: 5))
    }

    func testHoldAtAccessibilitySize() {
        let app = XCUIApplication()
        app.launchArguments = ["-setCardUITests", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launchEnvironment["FITSYNC_TEST_MOVEMENT"] = "21c27caf-e1a6-5488-8398-0a047c14019c"
        app.launch()
        XCTAssertTrue(app.textFields["Preview, set 1, duration in minutes and seconds"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.textFields["Distance (m)"].exists)
        XCTAssertFalse(app.textFields["Preview, set 1, repetitions"].exists)
        XCTAssertFalse(app.descendants(matching: .any)["tracking.side.1"].exists)
    }

    func testWorkoutSetCards() {
        let app = XCUIApplication()
        app.launchArguments = ["-setCardUITests"]
        app.launch()
        let done = app.buttons["Complete Preview set 1"]
        XCTAssertTrue(done.waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts.matching(identifier: "Current set").count, 1)
        done.tap()
        let edit = app.buttons["Edit Preview set 1"]
        XCTAssertTrue(edit.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Complete Preview set 2"].exists)
        edit.tap()
        XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: 5))
        app.buttons["Save"].tap()
        app.buttons["Undo Preview set 1"].tap()
        XCTAssertTrue(done.waitForExistence(timeout: 5))
    }

    private func goBack(in app: XCUIApplication) {
        // The system back item can be exposed as Other on newer simulator runtimes.
        let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0.002, dy: 0.5))
        edge.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)))
    }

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
            goBack(in: app)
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
        goBack(in: app)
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
