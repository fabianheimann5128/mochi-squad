import XCTest

/// The iPhone when something stands in the way: the local network refused, the widget right after pairing and in
/// the demo, and where notifications away from home come from. Debug fixture and demo only (`-MochiFixture`,
/// `-MochiDemo`); nothing leaves the simulator.
final class PhoneRobustnessUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(_ arguments: [String], steps: [String] = []) {
        app.launchArguments = arguments + ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
            + (steps.isEmpty ? [] : ["-MochiFixtureSteps", steps.joined(separator: ",")])
        app.launch()
        // A first launch now and then comes up without its arguments (the test runner, see AstraPhoneUITests).
        let marker = arguments.contains("-MochiDemo") ? "launch-state" : "fixture-state"
        guard !app.descendants(matching: .any)[marker].waitForExistence(timeout: 20) else { return }
        app.terminate()
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)[marker].waitForExistence(timeout: 30))
    }

    private var state: String { app.descendants(matching: .any)["fixture-state"].label }

    private func waitForState(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        let deadline = Date().addingTimeInterval(10)
        while Date() < deadline, !state.contains(text) { RunLoop.current.run(until: Date().addingTimeInterval(0.2)) }
        XCTAssertTrue(state.contains(text), "fixture state is “\(state)”, expected “\(text)”", file: file, line: line)
    }

    /// Right after pairing the widget waits for the Mac; with the local network refused the chat says at once how to
    /// allow it (with the way to the settings) instead of suggesting a new code, and the hint goes once it is allowed.
    func testARefusedLocalNetworkPointsToTheSettings() {
        launch(["-MochiFixture"], steps: ["newmac", "lan-denied", "lan-allowed"])
        let next = app.buttons["fixture-next"]
        XCTAssertTrue(next.waitForExistence(timeout: 30))
        next.tap()
        XCTAssertTrue(app.staticTexts["awaiting-squad"].waitForExistence(timeout: 10))
        waitForState("widget:waiting")
        next.tap()
        let hint = app.descendants(matching: .any)["local-network-denied"]
        XCTAssertTrue(hint.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["open-local-network-settings"].exists)
        XCTAssertFalse(app.buttons["rescan"].exists, "a new code does not help here")
        next.tap()
        let gone = NSPredicate(format: "exists == false")
        wait(for: [expectation(for: gone, evaluatedWith: hint)], timeout: 10)
    }

    /// A Mac reached only in the same Wi-Fi and the Wi-Fi refused: the hint shows also after the Mac's first word,
    /// and the line under the title names the cause.
    func testARefusedLocalNetworkIsNamedForAMacWithoutICloud() {
        launch(["-MochiFixture"], steps: ["nocloud", "lan-denied"])
        let next = app.buttons["fixture-next"]
        XCTAssertTrue(next.waitForExistence(timeout: 30))
        next.tap()
        XCTAssertTrue(app.staticTexts["Fixture Mac · nur im selben WLAN"].waitForExistence(timeout: 10))
        next.tap()
        XCTAssertTrue(app.descendants(matching: .any)["local-network-denied"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Fixture Mac · Lokales Netzwerk ist aus"].waitForExistence(timeout: 10))
    }

    /// The demo's widget shows the made-up squad as it is, never "no contact" with a Mac that does not exist; the
    /// settings say in one line what notifications away from home need.
    func testTheDemoWidgetIsFreshAndSettingsExplainNotifications() {
        launch(["-MochiDemo"])
        let launchState = app.descendants(matching: .any)["launch-state"]
        XCTAssertTrue(launchState.label.contains("widget=fresh"), launchState.label)
        app.buttons["open-settings"].tap()
        let footer = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "iCloud auf diesem iPhone und auf deinem Mac")).firstMatch
        XCTAssertTrue(footer.waitForExistence(timeout: 10))
    }
}
