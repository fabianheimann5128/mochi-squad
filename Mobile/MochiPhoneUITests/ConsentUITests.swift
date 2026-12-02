import XCTest

/// Build 7 (2 December): the consent names attachments and the real way to withdraw it, and withdrawing in the
/// settings stops new messages. Debug fixture only (`-MochiFixture`); nothing leaves the simulator.
final class ConsentUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(consented: Bool) {
        app.launchArguments = ["-MochiFixture", "-MochiAskConsent", "-providerConsent.v1", consented ? "YES" : "NO",
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        // The first launch of a test class now and then comes up without its arguments (see StoreFix033UITests).
        if !app.descendants(matching: .any)["fixture-state"].waitForExistence(timeout: 20) { app.terminate(); app.launch() }
        XCTAssertTrue(app.buttons["approval-allow"].waitForExistence(timeout: 30))
    }

    private var state: String { app.descendants(matching: .any)["fixture-state"].label }

    private func write(_ text: String) {
        let field = app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch
        field.tap()
        field.typeText(text)
        app.buttons["Senden"].tap()
    }

    private func shows(_ part: String) -> Bool {
        app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", part)).firstMatch.waitForExistence(timeout: 5)
    }

    /// The question before the first message says that attachments go too, and where to withdraw it.
    func testTheConsentNamesAttachmentsAndTheWayToWithdraw() {
        launch(consented: false)
        write("Hallo Mochi")
        XCTAssertTrue(app.buttons["consent-agree"].waitForExistence(timeout: 10))
        XCTAssertTrue(shows("Fotos, Scans und Dateien, die du anhängst"))
        XCTAssertTrue(shows("Einstellungen (Zahnrad oben rechts) › Datenschutz"))
        XCTAssertFalse(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Mac › Datenschutz")).firstMatch.exists)
        XCTAssertFalse(state.contains("chat|Hallo Mochi"), state)
    }

    /// The switch in Settings › Privacy withdraws the consent: the next message asks again and does not go out.
    func testWithdrawingInTheSettingsStopsNewMessages() {
        launch(consented: true)
        app.openPage("open-settings")
        let toggle = app.switches["consent-toggle"]
        for _ in 0..<4 where !(toggle.exists && toggle.isHittable) { app.swipeUp() }
        XCTAssertTrue(toggle.waitForExistence(timeout: 10))
        XCTAssertEqual(toggle.value as? String, "1")
        // The switch itself at the row's end, not its label.
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        expectation(for: NSPredicate(format: "value == '0'"), evaluatedWith: toggle)
        waitForExpectations(timeout: 5)
        // The privacy policy describes the same switch and the attachments.
        app.buttons["settings-privacy"].tap()
        XCTAssertTrue(shows("Fotos, Scans und Dateien, die du anhängst"))
        XCTAssertTrue(shows("„An das KI-Programm meines Macs senden“"))
        app.backToChat()   // to the settings
        app.backToChat()   // to the chat
        write("Nach dem Widerruf")
        XCTAssertTrue(app.buttons["consent-agree"].waitForExistence(timeout: 10))
        XCTAssertFalse(state.contains("chat|Nach dem Widerruf"), state)
    }
}
