import XCTest
import XCUIAutomation

@MainActor
final class TrophyUITests: XCTestCase {
    func testCompiledBadgeCatalogue() {
        let app = XCUIApplication()
        app.launchArguments = ["-trophyUITests", "-verifyAwardAssets"]
        app.launch()
        let count = app.staticTexts["award.assetCount"]
        XCTAssertTrue(count.waitForExistence(timeout: 20))
        XCTAssertEqual(count.label, "130 compiled badges")
    }

    func testProfileOpensCollection() {
        let app = XCUIApplication()
        app.launchArguments = ["-trophyUITests", "-awardProfile"]
        app.launch()
        let showcase = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Trophy Room")).firstMatch
        XCTAssertTrue(showcase.waitForExistence(timeout: 12))
        showcase.tap()
        XCTAssertTrue(app.navigationBars["Trophy Room"].waitForExistence(timeout: 8))
    }

    func testFeaturedToggleAndSeries() {
        let app = XCUIApplication()
        app.launchArguments = ["-trophyUITests", "-trophyDetail"]
        app.launch()
        XCTAssertTrue(app.navigationBars["Trophy details"].waitForExistence(timeout: 10))
        let feature = app.buttons["Feature trophy"]
        if !feature.isHittable { app.swipeUp() }
        XCTAssertTrue(feature.waitForExistence(timeout: 5))
        feature.tap()
        let remove = app.buttons["Remove from showcase"]
        XCTAssertTrue(remove.waitForExistence(timeout: 5))
        remove.tap()
        XCTAssertTrue(feature.waitForExistence(timeout: 5))
        let series = app.buttons["Milestones in this series"]
        XCTAssertTrue(series.waitForExistence(timeout: 5))
        series.tap()
        XCTAssertTrue(app.staticTexts["First Step"].firstMatch.waitForExistence(timeout: 4))
    }

    func testEarnedShareDefaults() {
        let app = XCUIApplication()
        app.launchArguments = ["-trophyUITests", "-trophyDetail"]
        app.launch()
        XCTAssertTrue(app.navigationBars["Trophy details"].waitForExistence(timeout: 10))
        let share = app.buttons["award.share"]
        if !share.isHittable { app.swipeUp() }
        XCTAssertTrue(share.waitForExistence(timeout: 5))
        share.tap()
        XCTAssertTrue(app.navigationBars["Share achievement"].waitForExistence(timeout: 5))
        XCTAssertGreaterThanOrEqual(app.switches.count, 3)
        for option in app.switches.allElementsBoundByIndex {
            XCTAssertEqual(option.value as? String, "0")
        }
    }

    func testLockedDetailIsPrivate() {
        let app = XCUIApplication()
        app.launchArguments = ["-trophyUITests", "-trophyDetail", "-trophyLocked"]
        app.launch()
        XCTAssertTrue(app.navigationBars["Trophy details"].waitForExistence(timeout: 10))
        app.swipeUp()
        XCTAssertFalse(app.buttons["award.share"].exists)
        XCTAssertFalse(app.buttons["Feature trophy"].exists)
    }
}
