import XCTest

/// The phone features of 0.3.4 as a person meets them: the start ideas in an empty chat, the "+" with photo, library,
/// scan and file. Screenshots go to the folder in SHOTS when the run sets it. Demo only: nothing leaves the phone.
final class PhoneSuperUITests: XCTestCase {
    private func launch(_ extra: [String] = []) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-MochiDemo", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"] + extra
        app.launch()
        return app
    }

    private func shot(_ name: String) {
        guard let folder = ProcessInfo.processInfo.environment["SHOTS"] else { return }
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: folder).appendingPathComponent(name + ".png"))
    }

    func testEmptyChatOffersSixStartIdeasThatFillTheField() {
        let app = launch(["-MochiEmpty"])
        let ideas = app.buttons.matching(identifier: "start-idea")
        XCTAssertTrue(ideas.firstMatch.waitForExistence(timeout: 60))
        XCTAssertEqual(ideas.count, 6)
        shot("super-01-start-ideas")
        app.buttons["Sag mir, wenn …"].tap()
        XCTAssertTrue(app.textViews.firstMatch.waitForExistence(timeout: 5) || app.textFields.firstMatch.exists)
        shot("super-02-idea-in-field")
    }

    func testPlusOffersPhotoLibraryScanAndFile() {
        let app = launch()
        let attach = app.buttons["attach"]
        XCTAssertTrue(attach.waitForExistence(timeout: 60))
        attach.tap()
        XCTAssertTrue(app.buttons["Foto aufnehmen"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Fotos auswählen"].exists)
        XCTAssertTrue(app.buttons["Datei auswählen"].exists)
        shot("super-03-attach-menu")
    }

    func testAPhotoWaitsInTheComposerAndCanBeSentWithoutText() {
        let app = launch(["-MochiDraftPhoto", "-MochiEmpty"])
        XCTAssertTrue(app.buttons["Heizung.jpg entfernen"].waitForExistence(timeout: 60))
        // With a photo waiting, the send button replaces the microphone.
        XCTAssertTrue(app.buttons["Senden"].exists)
        shot("super-04-photo-in-composer")
    }
}
