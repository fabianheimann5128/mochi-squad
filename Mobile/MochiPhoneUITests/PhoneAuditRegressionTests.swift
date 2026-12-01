import XCTest

final class PhoneAuditRegressionTests: XCTestCase {
    private let app = XCUIApplication()

    private func visible(_ target: XCUIElement, in scroll: XCUIElement, direction: Bool) -> Bool {
        for _ in 0..<8 {
            if target.exists && target.isHittable { return true }
            if direction { scroll.swipeUp() } else { scroll.swipeDown() }
        }
        return target.exists && target.isHittable
    }

    private func openRoutineForm() -> Bool {
        let question = app.staticTexts["How far is the new product page?"]
        let action = menuItem("menu-save-routine", "Save as routine", in: app)
        for _ in 0..<3 {
            app.swipeDown()
            guard visible(question, in: app, direction: false) else { break }
            // The press starts once the chat holds still (finding C08, MenuPress.swift).
            waitUntilStill(question)
            question.press(forDuration: 1.3)
            if action.waitForExistence(timeout: 5) {
                action.tap()
                return true
            }
        }
        return false
    }

    func testDemoStartsFromTheWelcomeScreenWithoutPairing() {
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        let demo = app.buttons["Look around first"]
        XCTAssertTrue(visible(demo, in: app, direction: true))
        demo.tap()
        XCTAssertTrue(app.buttons["approval-allow"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.tabBars.buttons["Squad"].exists)
    }

    func testWeekdaySelectionIsExposedToVoiceOver() {
        app.launchArguments = ["-MochiDemo", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        guard openRoutineForm() else { return XCTFail("The routine form did not open") }
        let weekday = app.buttons["Mo"]
        XCTAssertTrue(visible(weekday, in: app, direction: true))
        let valueBefore = weekday.isSelected
        weekday.tap()
        XCTAssertNotEqual(weekday.isSelected, valueBefore, "VoiceOver needs the updated selected state of the weekday")
    }
    func testDemoListsNewlySavedRoutineWithTheChosenWeekdays() {
        app.launchArguments = ["-MochiDemo", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        guard openRoutineForm() else { return XCTFail("The routine form did not open") }
        let monday = app.buttons["Mo"]
        XCTAssertTrue(visible(monday, in: app, direction: true))
        monday.tap()
        app.navigationBars.buttons["Save"].tap()
        let confirmed = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "New routine")).firstMatch
        XCTAssertTrue(confirmed.waitForExistence(timeout: 10))
        XCTAssertFalse(confirmed.label.contains("daily"), "Monday was deselected")
        app.tabBars.buttons["Routines"].tap()
        XCTAssertTrue(app.staticTexts["How far is the new product page?"].waitForExistence(timeout: 5), "A saved demo routine should appear in the demo list")
    }

}
