import XCTest

/// Walks through the app's new parts in the demo, the way a person would, and keeps a screenshot of each step
/// (in the folder named by SHOTS, when the test run sets it).
final class MochiPhoneUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-MochiDemo", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        // The demo asks for no permission (notifications are requested only when pairing), so the tests never have to
        // touch a system dialog.
        app.launch()
        Self.waitForDemo(app)
    }

    /// Waits until the app shows the demo it was started with. If it does not (finding B08), the failure says what it
    /// shows instead (its own state, the arguments, the screen) before any test step looks for a demo element.
    static func waitForDemo(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let state = app.descendants(matching: .any)["launch-state"]
        let started = NSPredicate(format: "label BEGINSWITH 'demo=true'")
        let result = XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: started, object: state)], timeout: 60)
        guard result != .completed else { return }
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "not-in-demo"
        screenshot.lifetime = .keepAlways
        let tree = XCTAttachment(string: app.debugDescription)
        tree.name = "hierarchy"
        tree.lifetime = .keepAlways
        XCTContext.runActivity(named: "The demo did not start") { activity in
            activity.add(screenshot)
            activity.add(tree)
        }
        XCTFail("The demo did not start: state \(state.exists ? state.label : "missing"), state \(app.state.rawValue), arguments \(app.launchArguments)",
                file: file, line: line)
    }

    private func shot(_ name: String) {
        guard let folder = ProcessInfo.processInfo.environment["SHOTS"] else { return }
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: folder).appendingPathComponent(name + ".png"))
    }

    func testApprovalIsAnsweredFromTheChat() {
        let allow = app.buttons["approval-allow"]
        XCTAssertTrue(allow.waitForExistence(timeout: 60))  // the simulator's first cold start can take long
        XCTAssertTrue(app.staticTexts["Otto braucht deine Erlaubnis"].waitForExistence(timeout: 3))
        shot("ui-01-approval")
        allow.tap()
        // A cold simulator can take a while to draw the notice after the first tap.
        XCTAssertTrue(app.staticTexts["📱 Otto: „Erlauben“ vom iPhone"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons["approval-allow"].exists)
        shot("ui-02-approved")
    }

    func testTaskBecomesARoutine() {
        let task = app.staticTexts["Wie weit ist die neue Produktseite?"]
        XCTAssertTrue(task.waitForExistence(timeout: 10))
        let save = menuItem("menu-save-routine", "Als Routine speichern", in: app)
        XCTAssertTrue(openMenu(on: task, until: save, in: app))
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
        app.openPage("open-squad")
        XCTAssertTrue(app.staticTexts["wartet auf dich"].waitForExistence(timeout: 5))
        shot("ui-07-team")
        app.backToChat()
        app.openPage("open-settings")
        XCTAssertTrue(app.switches["Live-Aktivität, solange dein Mochi arbeitet"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.switches["Antworten vorlesen"].exists)
        shot("ui-08-settings")
    }
}
