import XCTest

/// The review of 30 November (iPhone 0.3.3 build 5), played through the interface: a code of another Mac needs a yes,
/// nothing goes into iCloud for a Mac without it, the user agrees before the first real message, the privacy policy
/// is reachable before pairing, the weekdays read at large text, and a demo routine finishes. Debug fixture and demo
/// only (`-MochiFixture`, `-MochiDemo`); nothing leaves the simulator.
final class StoreFix033UITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(_ arguments: [String], steps: [String] = []) {
        app.launchArguments = arguments + ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
            + (steps.isEmpty ? [] : ["-MochiFixtureSteps", steps.joined(separator: ",")])
        app.launch()
        // The first launch of a test class now and then comes up without its arguments (the welcome screen instead
        // of the demo or fixture; the test runner, not the app, see AstraPhoneUITests): repeated once, with a
        // screenshot kept for the record.
        let marker = arguments.contains("-MochiDemo") ? "launch-state" : arguments.contains("-MochiFixture") ? "fixture-state" : nil
        guard let marker, !app.descendants(matching: .any)[marker].waitForExistence(timeout: 20) else { return }
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "launch without its arguments"; shot.lifetime = .keepAlways
        add(shot)
        app.terminate()
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)[marker].waitForExistence(timeout: 30))
    }

    private var state: String { app.descendants(matching: .any)["fixture-state"].label }

    private func type(_ text: String) {
        let field = app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch
        field.tap()
        field.typeText(text)
    }

    /// A pairing link of another Mac, opened while this iPhone is paired, changes nothing until the user says yes.
    func testAnotherMacsCodeOnlyProposesTheSwitch() {
        launch(["-MochiFixture"])
        XCTAssertTrue(app.buttons["approval-allow"].waitForExistence(timeout: 30))
        let before = state
        let key = String(repeating: "A", count: 43)
        app.open(URL(string: "mochisquad://pair?v=1&mac=\(UUID().uuidString)&k=\(key)&n=Arbeits-Mac")!)
        let alert = app.alerts["Zu „Arbeits-Mac“ wechseln?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 10))
        XCTAssertTrue(alert.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Fixture Mac")).firstMatch.exists)
        alert.buttons["„Fixture Mac“ behalten"].tap()
        // Same Mac, same chat, same question as before.
        XCTAssertEqual(state, before)
    }

    /// A Mac that does not read iCloud and is not reached directly: the message is not written anywhere.
    func testNothingGoesOutForAMacWithoutICloudAwayFromHome() {
        launch(["-MochiFixture"], steps: ["nocloud"])
        XCTAssertTrue(app.buttons["fixture-next"].waitForExistence(timeout: 30))
        app.buttons["fixture-next"].tap()
        XCTAssertTrue(app.staticTexts["Fixture Mac · nur im selben WLAN"].waitForExistence(timeout: 10))
        type("Unterwegs")
        app.buttons["Senden"].tap()
        XCTAssertTrue(app.buttons["receipt-retry"].waitForExistence(timeout: 10))
        XCTAssertFalse(state.contains("chat|Unterwegs"), state)
    }

    /// Before the first real message the app says where it goes on the Mac and asks; only then does it go out.
    func testTheUserAgreesBeforeTheFirstMessage() {
        launch(["-MochiFixture", "-MochiAskConsent", "-providerConsent.v1", "NO"])
        XCTAssertTrue(app.buttons["approval-allow"].waitForExistence(timeout: 30))
        type("Wie weit ist der Shop?")
        app.buttons["Senden"].tap()
        let agree = app.buttons["consent-agree"]
        XCTAssertTrue(agree.waitForExistence(timeout: 10))
        XCTAssertFalse(state.contains("chat|Wie weit ist der Shop?"))
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Claude Code")).firstMatch.exists)
        agree.tap()
        // The draft stayed; sent now.
        XCTAssertTrue(app.buttons["Senden"].waitForExistence(timeout: 5))
        app.buttons["Senden"].tap()
        let sent = NSPredicate(format: "label CONTAINS %@", "chat|Wie weit ist der Shop?")
        expectation(for: sent, evaluatedWith: app.descendants(matching: .any)["fixture-state"])
        waitForExpectations(timeout: 10)
    }

    /// The privacy policy is in the app, before any pairing.
    func testThePrivacyPolicyIsReachableBeforePairing() {
        launch([])
        let link = app.buttons["privacy-link"]
        for _ in 0..<6 where !(link.exists && link.isHittable) { app.swipeUp() }
        XCTAssertTrue(link.waitForExistence(timeout: 10))
        link.tap()
        XCTAssertTrue(app.staticTexts["Deine Nachrichten und der KI-Anbieter"].waitForExistence(timeout: 5))
    }

    /// At the largest text sizes the weekdays show whole names in two columns, and each says whether it is chosen.
    func testTheWeekdaysReadAtTheLargestTextSize() {
        launch(["-MochiDemo", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        // At this size the chat opens at its end (the waiting question): scroll up to the user's message first.
        XCTAssertTrue(app.buttons["approval-allow"].waitForExistence(timeout: 30))
        let question = app.staticTexts.matching(identifier: "user-message")
            .matching(NSPredicate(format: "label == %@", "Wie weit ist die neue Produktseite?")).firstMatch
        // Slow swipes, one at a time, and only while the message is not in view: a fast swipe that reaches the top
        // pulls the chat down to refresh, and the chat springs back a moment later.
        for _ in 0..<10 {
            if question.exists && question.isHittable { break }
            app.swipeDown(velocity: .slow)
        }
        XCTAssertTrue(question.exists && question.isHittable)
        // The menu opens once the line holds still, tried again if it does not come (finding C08, MenuPress.swift).
        let save = menuItem("menu-save-routine", "Als Routine speichern", in: app)
        XCTAssertTrue(openMenu(on: question, until: save, in: app), "no menu after three long presses")
        save.tap()
        let monday = app.buttons["Mo"]
        for _ in 0..<8 where !(monday.exists && monday.isHittable) { app.swipeUp() }
        XCTAssertTrue(monday.waitForExistence(timeout: 5))
        XCTAssertEqual(monday.label, "Montag")
        XCTAssertTrue(monday.isSelected)
        XCTAssertTrue(app.staticTexts["Montag"].exists)
        monday.tap()
        XCTAssertFalse(monday.isSelected)
        // The tap target is at least 44 pt high.
        XCTAssertGreaterThanOrEqual(monday.frame.height, 44)
    }

    /// A demo routine that was started finishes after a moment with a result marked as made up.
    func testADemoRoutineFinishes() {
        launch(["-MochiDemo"])
        XCTAssertTrue(app.tabBars.buttons["Routinen"].waitForExistence(timeout: 30))
        app.tabBars.buttons["Routinen"].tap()
        let run = app.buttons["run-demo1"]
        XCTAssertTrue(run.waitForExistence(timeout: 5))
        run.tap()
        let again = NSPredicate(format: "label CONTAINS %@ AND isEnabled == true", "Jetzt ausführen")
        expectation(for: again, evaluatedWith: run)
        waitForExpectations(timeout: 10)
        app.tabBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", "Demo-Ergebnis")).firstMatch.waitForExistence(timeout: 5))
    }
}
