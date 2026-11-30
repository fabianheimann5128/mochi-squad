import XCTest

/// The fixes for the App Store release (30 November), played through the interface with the debug fixture
/// (`-MochiFixture`, a made-up Mac in memory; nothing leaves the simulator).
final class StoreFixUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(_ steps: [String]) {
        app.launchArguments = ["-MochiFixture", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-MochiFixtureSteps", steps.joined(separator: ",")]
        app.launch()
    }

    private func step() { app.buttons["fixture-next"].tap() }

    /// A Mac app without iCloud (built from source, or up to 0.3.2): away from home the phone says at once that the
    /// Mac is reachable only in the same Wi-Fi, a message shows "not sent" instead of "sending" for half an hour, an
    /// answer to a question says it did not arrive, and the settings say what to do.
    func testAMacWithoutICloudIsReachableOnlyInTheSameWiFi() {
        launch(["nocloud"])
        XCTAssertTrue(app.buttons["approval-allow"].waitForExistence(timeout: 30))
        step()
        XCTAssertTrue(app.staticTexts["Fixture Mac · nur im selben WLAN"].waitForExistence(timeout: 10))
        let field = app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch
        field.tap()
        field.typeText("Unterwegs")
        app.buttons["Senden"].tap()
        XCTAssertTrue(app.buttons["receipt-retry"].waitForExistence(timeout: 10))
        app.buttons["approval-allow"].tap()
        XCTAssertTrue(app.alerts["Mac nicht erreicht"].waitForExistence(timeout: 10))
        app.alerts.buttons["Später"].tap()
        app.tabBars.buttons["Mac"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["connection-advice"].waitForExistence(timeout: 5))
    }

    /// A pairing the Mac never answers (it is off, or shows a newer code than the one scanned): after a while the chat
    /// says so and offers to scan a new code, instead of waiting for ever.
    func testAMacThatNeverAnswersOffersANewCode() {
        launch(["newmac"])
        XCTAssertTrue(app.buttons["fixture-next"].waitForExistence(timeout: 30))
        step()
        XCTAssertTrue(app.staticTexts["awaiting-squad"].waitForExistence(timeout: 10))
        let rescan = app.buttons["rescan"]
        XCTAssertTrue(rescan.waitForExistence(timeout: 30))
        rescan.tap()
        // Back at the start, ready for a new code.
        XCTAssertTrue(app.buttons["Mit Mac verbinden"].waitForExistence(timeout: 10))
    }
}
