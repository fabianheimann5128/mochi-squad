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
        let field = app.textViews.firstMatch.exists ? app.textViews.firstMatch : app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        // The idea's start is in the field, ready to finish (finding B55: the value, not only the field).
        let filled = NSPredicate(format: "value BEGINSWITH %@", "Sag mir Bescheid, wenn")
        expectation(for: filled, evaluatedWith: field)
        waitForExpectations(timeout: 5)
        XCTAssertTrue(app.buttons["Senden"].exists)
        shot("super-02-idea-in-field")
    }

    /// The menu offers the scanner exactly where the iPhone can scan (finding B55: a controlled switch, since a
    /// simulator never can; the scan itself is checked on a real device).
    func testPlusOffersPhotoLibraryScanAndFile() {
        for scanner in ["yes", "no"] {
            let app = launch(["-MochiScanner", scanner])
            let attach = app.buttons["attach"]
            XCTAssertTrue(attach.waitForExistence(timeout: 60))
            attach.tap()
            XCTAssertTrue(app.buttons["Foto aufnehmen"].waitForExistence(timeout: 5))
            XCTAssertTrue(app.buttons["Fotos auswählen"].exists)
            XCTAssertTrue(app.buttons["Datei auswählen"].exists)
            XCTAssertEqual(app.buttons["Dokument scannen"].exists, scanner == "yes")
            if scanner == "yes" { shot("super-03-attach-menu") }
            app.terminate()
        }
    }

    /// A photo alone is sent: it leaves the composer and the sent message names it (findings B29, B30, B55).
    func testAPhotoWaitsInTheComposerAndCanBeSentWithoutText() {
        let app = launch(["-MochiDraftPhoto", "-MochiEmpty"])
        let remove = app.buttons["Heizung.jpg entfernen"]
        XCTAssertTrue(remove.waitForExistence(timeout: 60))
        // The "x" has a full 44 pt target (finding B83).
        XCTAssertGreaterThanOrEqual(remove.frame.width, 44)
        XCTAssertGreaterThanOrEqual(remove.frame.height, 44)
        // With a photo waiting, the send button replaces the microphone.
        XCTAssertTrue(app.buttons["Senden"].exists)
        shot("super-04-photo-in-composer")
        app.buttons["Senden"].tap()
        let sent = app.descendants(matching: .any).matching(identifier: "sent-file").firstMatch
        XCTAssertTrue(sent.waitForExistence(timeout: 10))
        XCTAssertEqual(sent.label, "Anhang: Heizung.jpg")
        XCTAssertFalse(remove.exists)
        XCTAssertTrue(app.buttons["Sprechen"].waitForExistence(timeout: 5))
        shot("super-05-photo-sent")
    }

    /// The "x" removes the photo from the composer.
    func testThePhotosXRemovesIt() {
        let app = launch(["-MochiDraftPhoto", "-MochiEmpty"])
        let remove = app.buttons["Heizung.jpg entfernen"]
        XCTAssertTrue(remove.waitForExistence(timeout: 60))
        remove.tap()
        XCTAssertFalse(remove.waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["Sprechen"].exists)
    }

    /// In landscape the chat stays usable: the question can be answered and a message written (finding B56).
    func testTheChatWorksInLandscape() {
        let app = launch()
        XCTAssertTrue(app.buttons["approval-allow"].waitForExistence(timeout: 60))
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        let window = app.windows.firstMatch
        let deadline = Date().addingTimeInterval(10)
        while Date() < deadline, window.frame.width <= window.frame.height { RunLoop.current.run(until: Date().addingTimeInterval(0.2)) }
        XCTAssertGreaterThan(window.frame.width, window.frame.height, "the app turned with the device")
        shot("super-06-landscape")
        let allow = app.buttons["approval-allow"]
        let chat = app.scrollViews.firstMatch
        for _ in 0..<6 where !allow.isHittable { chat.swipeUp() }
        XCTAssertTrue(allow.isHittable)
        allow.tap()
        XCTAssertTrue(app.staticTexts["📱 Otto: „Erlauben“ vom iPhone"].waitForExistence(timeout: 15))
        let field = app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch
        XCTAssertTrue(field.isHittable)
        field.tap()
        field.typeText("Quer")
        XCTAssertTrue(app.buttons["Senden"].isHittable)
        app.buttons["Senden"].tap()
        XCTAssertTrue(app.staticTexts["Quer"].waitForExistence(timeout: 5))
    }
}
