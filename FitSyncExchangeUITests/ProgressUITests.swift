import XCTest
import XCUIAutomation

@MainActor
final class ProgressUITests: XCTestCase {
    func testEmptyRange() {
        let app = XCUIApplication()
        app.launchArguments = ["-progressUITests", "-emptyHistory"]
        app.launch()
        XCTAssertTrue(app.staticTexts["No completed workouts"].waitForExistence(timeout: 10))
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Last 30 days")).firstMatch.tap()
        app.buttons["This month"].tap()
        XCTAssertTrue(app.staticTexts["No completed workouts"].exists)
    }

    func testSummaryPreview() {
        let app = XCUIApplication()
        app.launchArguments = ["-progressUITests"]
        app.launch()
        let report = app.buttons["Report preview"]
        XCTAssertTrue(report.waitForExistence(timeout: 12))
        report.tap()
        XCTAssertTrue(app.buttons["Share summary"].waitForExistence(timeout: 4))
    }

    func testCardioAndStrengthTrends() {
        let app = XCUIApplication()
        app.launchArguments = ["-progressUITests", "-chartFixture"]
        app.launch()
        XCTAssertTrue(app.buttons["Trends"].waitForExistence(timeout: 12))
        app.buttons["Trends"].tap()
        let paired = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Paired totals")).firstMatch
        XCTAssertTrue(paired.waitForExistence(timeout: 5))
        let search = app.textFields.firstMatch
        search.tap()
        search.typeText("Synthetic")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Epley estimate")).firstMatch.waitForExistence(timeout: 5))
    }

    func testMuscleSelection() {
        let app = XCUIApplication()
        app.launchArguments = ["-progressUITests"]
        app.launch()
        let chest = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Chest")).firstMatch
        XCTAssertTrue(app.navigationBars["Progress"].waitForExistence(timeout: 10))
        for _ in 0..<4 where !chest.isHittable { app.swipeUp() }
        chest.tap()
        XCTAssertTrue(chest.isSelected)
    }

    func testCalendarToComparison() {
        let app = XCUIApplication()
        app.launchArguments = ["-progressUITests", "-calendarFixture"]
        app.launch()
        XCTAssertTrue(app.navigationBars["Activity calendar"].waitForExistence(timeout: 12))
        let workout = app.buttons["calendar.workout"]
        XCTAssertTrue(workout.waitForExistence(timeout: 5))
        if !workout.isHittable { app.swipeUp() }
        workout.tap()
        XCTAssertTrue(app.navigationBars["Workout details"].waitForExistence(timeout: 5))
        app.buttons["Compare workouts"].tap()
        XCTAssertTrue(app.navigationBars["Compare workouts"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Recorded exercises differ")).firstMatch.exists)
    }
}

extension ProgressUITests {
    func testAccessibleEmptyLaunch() {
        let app = XCUIApplication()
        app.launchArguments = ["-progressUITests", "-emptyHistory", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        let options = XCTMeasureOptions()
        options.iterationCount = 3
        measure(metrics: [XCTApplicationLaunchMetric()], options: options) {
            app.launch()
            XCTAssertTrue(app.staticTexts["No completed workouts"].waitForExistence(timeout: 10))
            app.terminate()
        }
    }
}
