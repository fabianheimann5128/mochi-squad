import CryptoKit
import Foundation
import MochiLink
import Testing
@testable import MochiSquad

/// Approvals for the phone, routine wakes and the parts around them.
@MainActor @Suite struct PhoneFeatureTests {
    private let agent = Agent(name: "Otto", job: "Developer", project: "/tmp/p")

    @Test func approvalsGetShortWordingAndAStableId() {
        let session = UUID()
        let ask = ClientPrompt(context: ["Bash command", "npm test"], options: [
            .init(key: "1", label: "Yes"),
            .init(key: "2", label: "Yes, and don't ask again for npm commands"),
            .init(key: "3", label: "No, and tell Claude what to do differently (esc)"),
        ])
        let approval = MessengerHub.approval(ask, agent: agent, session: session, since: nil)
        #expect(approval.permission && approval.agent == "Otto" && approval.context == "Bash command\nnpm test")
        #expect(approval.allowOption?.key == "1" && approval.denyOption?.key == "3")
        #expect(approval.options[1].allow == nil && approval.options[1].detail != nil)
        // The same question keeps its id; another question, or the same one in another session, gets a new one.
        #expect(MessengerHub.approval(ask, agent: agent, session: session, since: nil).id == approval.id)
        #expect(MessengerHub.approval(ask, agent: agent, session: UUID(), since: nil).id != approval.id)
        // The same question asked again is a new one: an answer to the first cannot confirm it.
        #expect(MessengerHub.approval(ask, agent: agent, session: session, serial: 1, since: nil).id != approval.id)
        let other = ClientPrompt(context: ["Bash command", "rm -rf build"], options: ask.options)
        #expect(MessengerHub.approval(other, agent: agent, session: session, since: nil).id != approval.id)
        // A question that is no approval keeps the program's own answers and has no allow or deny.
        let menu = ClientPrompt(context: ["Which plan?"], options: [.init(key: "1", label: "Pro"), .init(key: "2", label: "Max")])
        let question = MessengerHub.approval(menu, agent: agent, session: session, since: nil)
        #expect(!question.permission && question.options.map(\.title) == ["Pro", "Max"] && question.allowOption == nil)
    }

    @Test func wakesComeAMinuteBeforeTimedRoutinesOnly() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        // Wednesday, 25 November 2026, 10:00.
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 11, day: 25, hour: 10)))
        var daily = Routine(agent: agent); daily.active = true; daily.hour = 8; daily.minute = 30
        var weekly = Routine(agent: agent); weekly.active = true; weekly.hour = 12; weekly.days = [3]  // Wednesdays
        var paused = Routine(agent: agent); paused.hour = 9
        var hourly = Routine(agent: agent); hourly.active = true; hourly.trigger = .hours; hourly.every = 2
        let times = MacWake.times(for: [daily, weekly, paused, hourly], now: now, calendar: calendar)
        let dates = times.map { Date(timeIntervalSince1970: TimeInterval($0)) }
        // Today 08:30 is past; the next seven mornings, plus Wednesday noon today and next week.
        #expect(dates.count == 7 + 2)
        #expect(dates.first == calendar.date(from: DateComponents(year: 2026, month: 11, day: 25, hour: 11, minute: 59)))
        #expect(dates.contains(try #require(calendar.date(from: DateComponents(year: 2026, month: 11, day: 26, hour: 8, minute: 29)))))
        #expect(times == times.sorted())
    }

    @Test func helperIsInstalledFromARootOnlyCopy() throws {
        let script = MacWake.installScript(helper: URL(fileURLWithPath: "/Applications/Mochi Squad.app/Contents/Resources/wake.sh"),
                                           times: URL(fileURLWithPath: "/Users/o'neil/Library/Application Support/Mochi Squad/wake-times"))
        // The helper runs from a root-owned folder, never from the app bundle the user can change.
        #expect(script.contains("install -o root -g wheel -m 755 '/Applications/Mochi Squad.app/Contents/Resources/wake.sh' '/Library/Application Support/Mochi Squad/.wake.sh.new'"))
        // Only the checked copy replaces the helper, in one step.
        #expect(script.contains("mv -f '/Library/Application Support/Mochi Squad/.wake.sh.new' '/Library/Application Support/Mochi Squad/wake.sh'"))
        #expect(script.contains("<string>/Library/Application Support/Mochi Squad/wake.sh</string>"))
        // Quotes in a path cannot break out of the shell quoting.
        #expect(script.contains("o'\\''neil"))
        #expect(script.contains("launchctl bootstrap system '/Library/LaunchDaemons/dev.mochisquad.wake.plist'"))
        // The copy is checked as root against the known helper before anything runs it.
        #expect(script.contains("shasum -a 256 '/Library/Application Support/Mochi Squad/.wake.sh.new'"))
        let check = try #require(script.range(of: "shasum")), move = try #require(script.range(of: "mv -f"))
        #expect(check.lowerBound < move.lowerBound)
        #expect(script.contains(MacWake.helperSHA256))
    }

    @Test func theKnownHelperIsTheOneInTheRepository() throws {
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("scripts/wake.sh")
        let digest = SHA256.hash(data: try Data(contentsOf: file)).map { String(format: "%02x", $0) }.joined()
        #expect(digest == MacWake.helperSHA256)
    }
}
