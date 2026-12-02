import XCTest

/// The squad leads into the chat: a waiting agent to its question, anyone else to the input field with the name.
/// An answer shrinks the card to a one-line confirmation.
final class SquadNavUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = false
        app.launchArguments = ["-MochiDemo", "-MochiTab", "1", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        // The first launch of a test class now and then comes up without its arguments (see StoreFix033UITests).
        if !app.descendants(matching: .any)["launch-state"].waitForExistence(timeout: 20) { app.terminate(); app.launch() }
    }

    func testAWaitingAgentLeadsToItsQuestion() {
        let otto = app.buttons["member-Otto"]
        XCTAssertTrue(otto.waitForExistence(timeout: 10))
        otto.tap()
        XCTAssertTrue(app.buttons["approval-allow"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["approval-allow"].isHittable)
    }

    func testAnotherAgentFillsTheInputField() {
        let mira = app.buttons["member-Mira"]
        XCTAssertTrue(mira.waitForExistence(timeout: 10))
        // Mira works: her latest step shows instead of her job.
        XCTAssertTrue(app.staticTexts["compares 3 competitors"].exists)
        mira.tap()
        let field = app.textViews.firstMatch.exists ? app.textViews.firstMatch : app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        XCTAssertEqual(field.value as? String, "Mira: ")
    }

    func testAnAnswerShrinksTheCardToOneLine() {
        app.backToChat()
        let allow = app.buttons["approval-allow"]
        XCTAssertTrue(allow.waitForExistence(timeout: 10))
        allow.tap()
        let answered = app.descendants(matching: .any)["approval-answered"]
        XCTAssertTrue(answered.waitForExistence(timeout: 3))
        XCTAssertTrue(answered.label.contains("Allowed"))
        XCTAssertFalse(allow.exists)
    }
}

/// A message that waits while the Mac gives no sign of life: the chat says so in a line, with what happens next.
final class MacSilentUITests: XCTestCase {
    func testAWaitingMessageExplainsTheSilentMac() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-MochiFixture", "-MochiFixtureSteps", "nocloud", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        let next = app.buttons["fixture-next"]
        // The first launch of a test class now and then comes up without its arguments (see StoreFix033UITests).
        if !next.waitForExistence(timeout: 20) { app.terminate(); app.launch() }
        XCTAssertTrue(next.waitForExistence(timeout: 30))
        next.tap()
        let field = app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch
        field.tap()
        field.typeText("Hallo")
        app.buttons["Senden"].tap()
        let line = app.descendants(matching: .any)["mac-silent"]
        XCTAssertTrue(line.waitForExistence(timeout: 15))
        XCTAssertTrue(line.label.contains("nur im selben WLAN"), line.label)
    }
}
