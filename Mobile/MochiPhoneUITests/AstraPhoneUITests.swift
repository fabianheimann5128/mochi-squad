import XCTest

/// Findings of the Astra audit, played through the interface with the debug fixture and the welcome screen. Nothing
/// leaves the simulator; the keychain refusal is simulated (`-MochiKeychainFails`, debug builds only).
final class AstraPhoneUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    /// The first launch of a test class now and then comes up without its launch arguments (the welcome screen, no
    /// fixture): seen twice in 7 full runs, only on a first launch. That is the test runner, not the app (the
    /// fixture is debug-only), so such a launch is repeated once, with a screenshot kept for the record.
    private func launch(expecting marker: XCUIElement) {
        app.launch()
        guard !marker.waitForExistence(timeout: 20) else { return }
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "launch without its arguments"; shot.lifetime = .keepAlways
        add(shot)
        app.terminate()
        app.launch()
        XCTAssertTrue(marker.waitForExistence(timeout: 30))
    }

    /// B15: a file waiting in the composer for one Mac is gone once the phone is paired with another.
    func testADraftFileDoesNotSurviveTheSwitchToAnotherMac() {
        app.launchArguments = ["-MochiFixture", "-MochiDraftPhoto", "-MochiFixtureSteps", "newmac",
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        let draft = app.buttons["Heizung.jpg entfernen"]
        launch(expecting: draft)
        app.buttons["fixture-next"].tap()
        XCTAssertTrue(app.staticTexts["awaiting-squad"].waitForExistence(timeout: 10))
        XCTAssertFalse(draft.exists)
    }

    /// B23: the Mac's answer to the phone's half of a new secret replaces the code's secret; the pairing and its
    /// conversation stay. A late answer for another key changes nothing, and the code pasted again does not undo it.
    func testTheCodesSecretIsReplacedAndTheConversationStays() {
        app.launchArguments = ["-MochiFixture", "-MochiFixtureSteps", "rekey,scan-code-again",
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        let state = app.descendants(matching: .any)["fixture-state"]
        launch(expecting: state)
        XCTAssertTrue(state.label.contains("key:code"), state.label)
        let message = app.staticTexts["Preise im Shop prüfen"]
        XCTAssertTrue(message.waitForExistence(timeout: 10))
        app.buttons["fixture-next"].tap()
        let agreed = NSPredicate(format: "label CONTAINS 'key:agreed' AND label CONTAINS 'late-ignored'")
        wait(for: [expectation(for: agreed, evaluatedWith: state)], timeout: 10)
        XCTAssertTrue(message.exists, "the conversation stays with the new secret")
        app.buttons["fixture-next"].tap()
        sleep(1)
        XCTAssertTrue(state.label.contains("key:agreed"), state.label)
        XCTAssertTrue(message.exists)
    }

    /// B62: a good code the keychain does not take is not called "no Mochi Squad code"; the same code can be tried again.
    func testAGoodCodeTheKeychainRefusesIsNotCalledInvalid() {
        app.launchArguments = ["-MochiKeychainFails", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        let paste = app.buttons["Stattdessen Code einfügen"]
        for _ in 0..<6 where !(paste.exists && paste.isHittable) { app.swipeUp() }
        XCTAssertTrue(paste.waitForExistence(timeout: 30))
        let key = String(repeating: "B", count: 43)
        let code = "mochisquad://pair?v=1&mac=\(UUID().uuidString)&k=\(key)&n=Test-Mac"
        let alert = app.alerts["Code einfügen"]
        // Typing a long text into a system alert sometimes ends with the alert gone (once in 7 full runs, before the
        // app saw any text: nothing was paired). Then the paste is done once more; the check below is unchanged.
        for attempt in 0..<2 {
            paste.tap()
            XCTAssertTrue(alert.waitForExistence(timeout: 5))
            alert.textFields.firstMatch.typeText(code)
            if alert.buttons["Verbinden"].waitForExistence(timeout: 2) { break }
            XCTAssertEqual(attempt, 0, "the paste alert closed by itself twice")
            XCTAssertFalse(app.alerts["Die Verbindung ließ sich nicht speichern"].exists)
        }
        alert.buttons["Verbinden"].tap()
        let failed = app.alerts["Die Verbindung ließ sich nicht speichern"]
        XCTAssertTrue(failed.waitForExistence(timeout: 5))
        XCTAssertFalse(app.alerts["Das ist kein Mochi-Squad-Code"].exists)
        // Trying again with the same code fails the same way (the keychain still refuses), and says so again.
        failed.buttons["Nochmal versuchen"].tap()
        XCTAssertTrue(app.alerts["Die Verbindung ließ sich nicht speichern"].waitForExistence(timeout: 5))
        app.alerts["Die Verbindung ließ sich nicht speichern"].buttons["Abbrechen"].tap()
        // Still on the welcome screen: nothing was paired.
        XCTAssertTrue(paste.waitForExistence(timeout: 5))
    }

    /// B62: a code that is no Mochi Squad code is still called that.
    func testAWrongCodeIsCalledWrong() {
        app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        let paste = app.buttons["Stattdessen Code einfügen"]
        for _ in 0..<6 where !(paste.exists && paste.isHittable) { app.swipeUp() }
        XCTAssertTrue(paste.waitForExistence(timeout: 30))
        let alert = app.alerts["Code einfügen"]
        // The same system-alert hiccup as above (seen once more here: the alert went while typing): pasted once more.
        for attempt in 0..<2 {
            paste.tap()
            XCTAssertTrue(alert.waitForExistence(timeout: 5))
            // Under load the field gets its focus a moment late: a tap first, so typing never misses it.
            let input = alert.textFields.firstMatch
            if input.waitForExistence(timeout: 5) { input.tap() }
            input.typeText("https://example.com")
            let connect = alert.buttons["Verbinden"]
            if connect.waitForExistence(timeout: 2), connect.isHittable { break }
            XCTAssertEqual(attempt, 0, "the paste alert closed by itself twice")
            XCTAssertFalse(app.alerts["Das ist kein Mochi-Squad-Code"].exists)
        }
        alert.buttons["Verbinden"].tap()
        XCTAssertTrue(app.alerts["Das ist kein Mochi-Squad-Code"].waitForExistence(timeout: 5))
    }
}
