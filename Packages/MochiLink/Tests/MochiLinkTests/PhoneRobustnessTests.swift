import Foundation
import Network
import Testing
@testable import MochiLink

/// The iPhone's ways to the Mac when something stands in the way: a refused local network, iOS holding back pushes.
@Suite struct PhoneRobustnessTests {
    // MARK: Local network refused

    /// "Don't Allow" on the local network question: the browser waits with PolicyDenied, which the app must tell
    /// apart from a network that is simply not there (no Wi-Fi), so it can point to the settings instead of a new code.
    @Test func refusedLocalNetworkIsToldApartFromOtherProblems() {
        let denied = NWError.dns(LocalClient.policyDenied)
        #expect(LocalClient.localNetworkDenied(.waiting(denied)) == true)
        #expect(LocalClient.localNetworkDenied(.failed(denied)) == true)
        // Allowed again (the user changed it in the settings): the browser runs.
        #expect(LocalClient.localNetworkDenied(.ready) == false)
        // Other problems say nothing about the permission.
        #expect(LocalClient.localNetworkDenied(.waiting(.posix(.ENETDOWN))) == nil)
        #expect(LocalClient.localNetworkDenied(.waiting(.dns(-65537))) == nil)
        #expect(LocalClient.localNetworkDenied(.setup) == nil)
        #expect(LocalClient.localNetworkDenied(.cancelled) == nil)
    }

    // MARK: Questions through iCloud

    private func question(_ id: String) -> Approval {
        Approval(id: id, agent: "Mochi", avatar: "", permission: true, context: "npm test",
                 options: [.init(key: "1", title: "Allow", allow: true), .init(key: "3", title: "Deny", allow: false)])
    }

    /// Only a list that brings a question the phone has not heard of makes a visible notification: the same list
    /// sent again (after a hello, after an answer) or a shorter one does not.
    @Test func onlyANewQuestionIsMarkedForAVisibleNotification() {
        let pairing = Pairing(name: "Mac")
        let mac = LinkChannel(pairing: pairing, side: .mac, useCloud: true, cloudBackend: MemoryCloud())
        #expect(mac.announces(.approvals([question("a")])))
        #expect(!mac.announces(.approvals([question("a")])))
        #expect(mac.announces(.approvals([question("a"), question("b")])))
        #expect(!mac.announces(.approvals([question("b")])))
        #expect(!mac.announces(.approvals([])))
        // Asked again after it was gone: news again.
        #expect(mac.announces(.approvals([question("a")])))
        // Nothing else is marked, and the phone marks nothing.
        #expect(!mac.announces(.chat(ChatLine(kind: .coordinator, from: "Mochi", text: "Done"))))
        let phone = LinkChannel(pairing: pairing, side: .phone, useCloud: true, cloudBackend: MemoryCloud())
        #expect(!phone.announces(.approvals([question("c")])))
    }

    /// Through iCloud the mark travels with the frame (the phone's subscription shows the notification for it); the
    /// frame itself stays sealed.
    @Test func aNewQuestionGoesToICloudWithTheMark() async throws {
        let cloud = MemoryCloud()
        let mac = LinkChannel(pairing: Pairing(name: "Mac"), side: .mac, useCloud: true, cloudBackend: cloud)
        #expect(try await mac.send(.approvals([question("a")])))
        #expect(try await mac.send(.approvals([question("a")])))
        #expect(try await mac.send(.chat(ChatLine(kind: .coordinator, from: "Mochi", text: "Done"))))
        let frames = cloud.frames
        #expect(frames.count == 3)
        #expect(frames.filter(\.alert).count == 1)
    }

    /// A list that reached no one (iCloud refused it) has not told the phone: the next list still makes the notification.
    @Test func aQuestionThatWentNowhereIsStillNews() async throws {
        let cloud = MemoryCloud()
        cloud.failSave = [.other("refused")]
        let mac = LinkChannel(pairing: Pairing(name: "Mac"), side: .mac, useCloud: true, cloudBackend: cloud)
        #expect(try await mac.send(.approvals([question("a")])) == false)
        #expect(try await mac.send(.approvals([question("a")])))
        #expect(cloud.frames.filter(\.alert).count == 1)
    }
}
