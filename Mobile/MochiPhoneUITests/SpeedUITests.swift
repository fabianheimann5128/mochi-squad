import XCTest

/// How quickly the app is there: the cold start, the first chat with a long conversation on disk, and a burst of
/// answers from the Mac. The numbers are printed ("MEASURE …") for the report; the limits only catch a real regression.
final class SpeedUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    func testLongConversationOpensAndTakesABurstQuickly() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-MochiBench", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        // A first launch after installing pays for the simulator's caches (11 s once under load, finding B07): it is
        // not the app's work. Measured is the next start, as a user meets it.
        app.launch()
        _ = app.otherElements["bench-state"].firstMatch.waitForExistence(timeout: 60)
        app.terminate()
        app.launch()
        let state = app.otherElements["bench-state"].firstMatch
        let done = NSPredicate(format: "label CONTAINS 'lines=' AND NOT (label CONTAINS 'burst=-')")
        let found = expectation(for: done, evaluatedWith: state)
        wait(for: [found], timeout: 60)
        let label = state.label
        print("MEASURE bench \(label)")
        func value(_ key: String) -> Double? {
            label.split(separator: " ").first { $0.hasPrefix(key + "=") }.flatMap { Double($0.dropFirst(key.count + 1)) }
        }
        let render = try XCTUnwrap(value("render")), burst = try XCTUnwrap(value("burst"))
        let root = try XCTUnwrap(value("root")), restore = try XCTUnwrap(value("restore"))
        // The shared CI runners are several times slower than a Mac at a desk (tools/test.sh sets MOCHI_CI there):
        // the limits stay strict here and get room there, so a slow runner does not hide a real regression nor fake one.
        let slack: Double = ProcessInfo.processInfo.environment["MOCHI_CI"] == "1" ? 3 : 1
        // Generous for a simulator; a long conversation must not hold up the first chat for seconds.
        XCTAssertLessThan(render, 3000 * slack)
        XCTAssertLessThan(burst, 3000 * slack)
        // The parts apart (finding B07): reading the conversation, the app's way to its first screen, and drawing the chat.
        XCTAssertLessThan(restore, 500 * slack, "reading the saved conversation")
        XCTAssertLessThan(root, 1000 * slack, "from the app's code starting to its first screen")
        XCTAssertLessThan(render - root, 2000 * slack, "drawing the long chat")
        // The conversation keeps its window on the phone.
        XCTAssertTrue(label.contains("lines=300"))
        // Written in the background, and complete.
        XCTAssertTrue(label.contains("saved=300"))
        // Only the latest lines are drawn at first; the earlier ones come on request ("show-earlier" at the top).
        XCTAssertTrue(label.contains("drawn=60"))
    }

    /// The launch as XCTest measures it, for the report. Its numbers include the simulator's own work; the app's part
    /// of the way is checked against one second above ("root").
    func testColdStart() {
        let options = XCTMeasureOptions()
        options.iterationCount = 3
        measure(metrics: [XCTApplicationLaunchMetric(waitUntilResponsive: true)], options: options) {
            let app = XCUIApplication()
            app.launchArguments = ["-MochiDemo"]
            app.launch()
        }
    }
}
