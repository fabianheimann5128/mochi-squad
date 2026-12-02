import Foundation
import Testing
@testable import MochiLink

/// The working steps ride along in the squad's snapshot without breaking older apps on either side.
struct MemberStepsTests {
    @Test func aMemberFromAnOlderMacHasNoSteps() throws {
        let json = #"{"id":"5A7B1C2D-0000-0000-0000-000000000001","name":"Mira","job":"Research","avatar":"","working":true,"coordinator":false}"#
        let member = try JSONDecoder().decode(TeamSnapshot.Member.self, from: Data(json.utf8))
        #expect(member.steps == nil)
    }

    @Test func stepsAreKeptShortAndLatestLast() throws {
        let long = String(repeating: "x", count: 300)
        let member = TeamSnapshot.Member(id: UUID(), name: "Mochi", job: "", avatar: "", working: true, coordinator: true,
                                         steps: (1...8).map { "step \($0)" } + [long])
        #expect(member.steps?.count == TeamSnapshot.Member.maxSteps)
        #expect(member.steps?.last?.count == 120)
        #expect(member.steps?.first == "step 5")
        let back = try JSONDecoder().decode(TeamSnapshot.Member.self, from: JSONEncoder().encode(member))
        #expect(back == member)
    }

    @Test func noStepsAreSentAsNone() {
        let member = TeamSnapshot.Member(id: UUID(), name: "Otto", job: "", avatar: "", working: false, coordinator: false, steps: [])
        #expect(member.steps == nil)
    }
}
