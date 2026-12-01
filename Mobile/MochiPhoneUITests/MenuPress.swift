import XCTest

/// The context menu of a chat line, opened reliably (finding C08). A long press while the chat still moves (the
/// scroll to the end after launch, the momentum of a swipe, the spring back of a pull to refresh) is taken as a
/// scroll and opens no menu; so the press starts once the line has kept its place for half a second, and is tried
/// again if the menu does not come.
extension XCTestCase {
    /// A menu entry by its accessibility identifier, or by its title where the identifier does not reach the menu.
    func menuItem(_ identifier: String, _ title: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier == %@ OR label == %@", identifier, title)).firstMatch
    }

    /// Long-presses `element` until `item` is there; false after `attempts` presses without it (each kept as a picture).
    @discardableResult
    func openMenu(on element: XCUIElement, until item: XCUIElement, in app: XCUIApplication, attempts: Int = 3) -> Bool {
        for attempt in 1...attempts {
            waitUntilStill(element)
            element.press(forDuration: 1.3)
            if item.waitForExistence(timeout: 5) { return true }
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = "no menu after long press \(attempt), line at \(element.frame)"
            shot.lifetime = .keepAlways
            add(shot)
        }
        return false
    }

    /// Waits (up to 5 s) until `element` has kept its frame for half a second.
    func waitUntilStill(_ element: XCUIElement) {
        var before = element.frame
        var still = 0
        for _ in 0..<20 {
            Thread.sleep(forTimeInterval: 0.25)
            let now = element.frame
            still = now == before ? still + 1 : 0
            before = now
            if still >= 2 { return }
        }
    }
}
