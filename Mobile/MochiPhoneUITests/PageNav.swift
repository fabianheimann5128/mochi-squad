import XCTest

/// The chat is the only screen; the squad (with its routines) and the settings open from its title bar.
extension XCUIApplication {
    /// Opens a page from the chat's title bar ("open-squad", "open-settings"), closing the keyboard first: while
    /// typing, the gear makes room for the button that hides it.
    func openPage(_ identifier: String) {
        let button = buttons[identifier]
        if !button.waitForExistence(timeout: 3) {
            let hide = buttons.matching(NSPredicate(format: "label IN %@", ["Hide keyboard", "Tastatur ausblenden"])).firstMatch
            if hide.exists { hide.tap() }
        }
        XCTAssertTrue(button.waitForExistence(timeout: 10), "no \(identifier) in the title bar")
        button.tap()
    }

    /// Back to the chat from a page.
    func backToChat() {
        let back = navigationBars.buttons.element(boundBy: 0)
        XCTAssertTrue(back.waitForExistence(timeout: 5))
        back.tap()
    }
}
