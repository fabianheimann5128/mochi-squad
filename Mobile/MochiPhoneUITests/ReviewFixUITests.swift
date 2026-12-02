import XCTest

/// The iPhone fixes after the review of 29 November, played through the real interface with the debug fixture
/// (`-MochiFixture`): a made-up Mac in memory. Its steps come from the launch arguments, one per tap on an invisible
/// button, or a moment after the routine form opened (opening a URL would bring the app to the front anew and close
/// the form). Nothing leaves the simulator, nothing is stored in the keychain, no permission is asked for.
final class ReviewFixUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(_ extra: [String]) {
        app.launchArguments = ["-MochiFixture", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"] + extra
        app.launch()
    }

    private func step() {
        app.buttons["fixture-next"].tap()
    }

    private var state: String { app.descendants(matching: .any)["fixture-state"].label }

    private func waitFor(_ text: String, timeout: TimeInterval = 10, file: StaticString = #filePath, line: UInt = #line) {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline, !state.contains(text) { RunLoop.current.run(until: Date().addingTimeInterval(0.2)) }
        XCTAssertTrue(state.contains(text), "fixture state is “\(state)”, expected “\(text)”", file: file, line: line)
    }

    /// I03: the form keeps the squad it was opened for; if the Mac reports another one meanwhile, it says so and does
    /// not save. Opened again in the new squad, it saves for that one.
    func testTheRoutineFormKeepsItsSquadWhenTheMacSwitches() {
        launch(["-MochiFixtureOnSheet", "second"])
        let task = app.staticTexts["Preise im Shop prüfen"]
        XCTAssertTrue(task.waitForExistence(timeout: 30))
        XCTAssertTrue(openMenu(on: task, until: menuItem("menu-save-routine", "Als Routine speichern", in: app), in: app))
        menuItem("menu-save-routine", "Als Routine speichern", in: app).tap()
        let squad = app.staticTexts["routine-squad"]
        XCTAssertTrue(squad.waitForExistence(timeout: 5))
        XCTAssertEqual(squad.label, "First")
        // The Mac reports "Second" while the form is open.
        XCTAssertTrue(app.staticTexts["routine-moved"].waitForExistence(timeout: 10))
        XCTAssertEqual(squad.label, "First")
        XCTAssertFalse(app.navigationBars.buttons["Speichern"].isEnabled)
        app.navigationBars.buttons["Abbrechen"].tap()
        XCTAssertFalse(state.hasPrefix("routine|"))
        // Opened again: now for "Second", and saved for it.
        XCTAssertTrue(openMenu(on: task, until: menuItem("menu-save-routine", "Als Routine speichern", in: app), in: app))
        menuItem("menu-save-routine", "Als Routine speichern", in: app).tap()
        XCTAssertTrue(squad.waitForExistence(timeout: 5))
        XCTAssertEqual(squad.label, "Second")
        app.navigationBars.buttons["Speichern"].tap()
        waitFor("routine|Preise im Shop prüfen|Second|second-squad")
    }

    /// I15: an answer on its way keeps the card busy; when the Mac names it as not taken, the card is answerable again
    /// at once, without waiting two minutes.
    func testTheCardIsAnswerableAgainWhenTheMacDidNotTakeTheAnswer() {
        launch(["-MochiFixtureSteps", "refuse"])
        let allow = app.buttons["approval-allow"]
        XCTAssertTrue(allow.waitForExistence(timeout: 30))
        allow.tap()
        waitFor("answer|fixture-approval|1")
        // On its way: the card has shrunk to its one-line confirmation, nothing to tap twice.
        let answered = app.descendants(matching: .any)["approval-answered"]
        XCTAssertTrue(answered.waitForExistence(timeout: 5))
        XCTAssertFalse(allow.exists)
        step()
        // Not taken: the whole card is back and answerable.
        XCTAssertTrue(allow.waitForExistence(timeout: 10))
        let deadline = Date().addingTimeInterval(10)
        while Date() < deadline, !allow.isEnabled { RunLoop.current.run(until: Date().addingTimeInterval(0.2)) }
        XCTAssertTrue(allow.isEnabled)
        XCTAssertFalse(answered.exists)
    }

    /// I12, I11, I06: paired with another Mac, nothing of the first one stays (chat, question, team, contact); nothing
    /// is sent before the new Mac says which squad it is in; its first contact before the team still counts.
    func testAnotherMacShowsNothingOfThePreviousOneAndWaitsForItsSquad() {
        launch(["-MochiFixtureSteps", "newmac,welcome"])
        XCTAssertTrue(app.buttons["approval-allow"].waitForExistence(timeout: 30))
        step()
        waitFor("- · unheard · Other Mac · - · 0 · 0")
        XCTAssertFalse(app.buttons["approval-allow"].exists)
        XCTAssertFalse(app.staticTexts["Preise im Shop prüfen"].exists)
        XCTAssertTrue(app.staticTexts["awaiting-squad"].waitForExistence(timeout: 5))
        let field = app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch
        field.tap()
        field.typeText("Hallo")
        XCTAssertFalse(app.buttons["Senden"].isEnabled)
        // The Mac answers: welcome first (a contact before any team), then its team.
        step()
        waitFor("heard · Other Mac · Third")
        XCTAssertFalse(app.staticTexts["awaiting-squad"].exists)
        XCTAssertTrue(app.buttons["Senden"].isEnabled)
        // The hint above the field has gone: the row moves down, so it settles before the tap.
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        app.buttons["Senden"].tap()
        waitFor("chat|Hallo|third-squad")
    }
}
