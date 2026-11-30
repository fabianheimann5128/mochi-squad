import XCTest

/// How quickly the app is there: the cold start, the first chat with a long conversation on disk, and a burst of
/// answers from the Mac. The numbers are printed ("MEASURE …") for the report; the limits only catch a real regression.
final class SpeedUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    func testLongConversationOpensAndTakesABurstQuickly() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-MochiBench", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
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
        // Generous for a cold simulator; a long conversation must not hold up the first chat for seconds.
        XCTAssertLessThan(render, 3000)
        XCTAssertLessThan(burst, 3000)
        // The conversation keeps its window on the phone.
        XCTAssertTrue(label.contains("lines=300"))
        // Written in the background, and complete.
        XCTAssertTrue(label.contains("saved=300"))
        // Only the latest lines are drawn at first; the earlier ones come on request ("show-earlier" at the top).
        XCTAssertTrue(label.contains("drawn=60"))
    }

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
