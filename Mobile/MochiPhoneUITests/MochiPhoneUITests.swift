import XCTest

/// Walks through the app's new parts in the demo, the way a person would, and keeps a screenshot of each step
/// (in the folder named by SHOTS, when the test run sets it).
final class MochiPhoneUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-MochiDemo", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        // After a fresh install iOS asks once about notifications; the system dialog covers the app.
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for title in ["Erlauben", "Allow"] where springboard.buttons[title].waitForExistence(timeout: 2) {
            springboard.buttons[title].tap()
            break
        }
    }

    private func shot(_ name: String) {
        guard let folder = ProcessInfo.processInfo.environment["SHOTS"] else { return }
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: folder).appendingPathComponent(name + ".png"))
    }

    func testApprovalIsAnsweredFromTheChat() {
        let allow = app.buttons["approval-allow"]
        XCTAssertTrue(allow.waitForExistence(timeout: 30))  // the simulator's first cold start can take long
        XCTAssertTrue(app.staticTexts["Otto braucht deine Erlaubnis"].waitForExistence(timeout: 3))
        shot("ui-01-approval")
        allow.tap()
        XCTAssertTrue(app.staticTexts["📱 Otto: „Erlauben“ vom iPhone"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["approval-allow"].exists)
        shot("ui-02-approved")
    }

    func testTaskBecomesARoutine() {
        let task = app.staticTexts["Wie weit ist die neue Produktseite?"]
        XCTAssertTrue(task.waitForExistence(timeout: 10))
        task.press(forDuration: 1.2)
        let save = app.buttons["Als Routine speichern"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        shot("ui-03-menu")
        save.tap()
        XCTAssertTrue(app.navigationBars["Neue Routine"].waitForExistence(timeout: 5))
        shot("ui-04-routine-sheet")
        app.navigationBars.buttons["Speichern"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", "🗓 Neue Routine")).firstMatch.waitForExistence(timeout: 5))
        shot("ui-05-routine-saved")
    }

    func testMicrophoneTeamAndSettings() {
        XCTAssertTrue(app.buttons["Sprechen"].waitForExistence(timeout: 10))
        // Typing turns the microphone into the send button.
        let field = app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch
        field.tap()
        field.typeText("Hallo")
        XCTAssertTrue(app.buttons["Senden"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["Sprechen"].exists)
        app.buttons["Senden"].tap()
        XCTAssertTrue(app.buttons["Sprechen"].waitForExistence(timeout: 3))
        // Mochi answers in writing only: there is no speaker switch.
        XCTAssertFalse(app.buttons["Antworten vorlesen"].exists)
        shot("ui-06-chat")
        app.tabBars.buttons["Squad"].tap()
        XCTAssertTrue(app.staticTexts["wartet auf dich"].waitForExistence(timeout: 5))
        shot("ui-07-team")
        app.tabBars.buttons["Mac"].tap()
        XCTAssertTrue(app.switches["Live-Aktivität, solange Agenten arbeiten"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.switches["Antworten vorlesen"].exists)
        shot("ui-08-settings")
    }
}
