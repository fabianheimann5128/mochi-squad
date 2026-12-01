import XCTest

/// Findings of the Astra audit, played through the interface with the debug fixture and the welcome screen. Nothing
/// leaves the simulator; the keychain refusal is simulated (`-MochiKeychainFails`, debug builds only).
final class AstraPhoneUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    /// B15: a file waiting in the composer for one Mac is gone once the phone is paired with another.
    func testADraftFileDoesNotSurviveTheSwitchToAnotherMac() {
        app.launchArguments = ["-MochiFixture", "-MochiDraftPhoto", "-MochiFixtureSteps", "newmac",
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        let draft = app.buttons["Heizung.jpg entfernen"]
        XCTAssertTrue(draft.waitForExistence(timeout: 30))
        app.buttons["fixture-next"].tap()
        XCTAssertTrue(app.staticTexts["awaiting-squad"].waitForExistence(timeout: 10))
        XCTAssertFalse(draft.exists)
    }

    /// B62: a good code the keychain does not take is not called "no Mochi Squad code"; the same code can be tried again.
    func testAGoodCodeTheKeychainRefusesIsNotCalledInvalid() {
        app.launchArguments = ["-MochiKeychainFails", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        let paste = app.buttons["Stattdessen Code einfügen"]
        for _ in 0..<6 where !(paste.exists && paste.isHittable) { app.swipeUp() }
        XCTAssertTrue(paste.waitForExistence(timeout: 30))
        paste.tap()
        let alert = app.alerts["Code einfügen"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        let key = String(repeating: "B", count: 43)
        alert.textFields.firstMatch.typeText("mochisquad://pair?v=1&mac=\(UUID().uuidString)&k=\(key)&n=Test-Mac")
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
        paste.tap()
        let alert = app.alerts["Code einfügen"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.textFields.firstMatch.typeText("https://example.com")
        alert.buttons["Verbinden"].tap()
        XCTAssertTrue(app.alerts["Das ist kein Mochi-Squad-Code"].waitForExistence(timeout: 5))
    }
}
