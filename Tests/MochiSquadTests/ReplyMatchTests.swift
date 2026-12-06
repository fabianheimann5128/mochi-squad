import Foundation
import Testing
@testable import MochiSquad

/// Instant replies: a new message is matched to the right open application and read as the right stage.
/// Invented companies only; the store lives in a scratch folder.
@MainActor @Suite struct ReplyMatchTests {
    private func store() -> JobApplicationStore {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("reply-match-" + UUID().uuidString, isDirectory: true)
        let store = JobApplicationStore(folder: folder)
        store.record(["company": "Nordlicht Digital", "role": "Frontend", "key": "a1", "email": "jobs@nordlicht.example",
                      "website": "https://www.nordlicht.example"])
        store.record(["company": "Kranich Weber", "role": "Backend", "key": "a2", "email": "karriere@kranich.example"])
        return store
    }

    @Test func aReplyFromTheCompanysDomainIsATalk() throws {
        let hit = try #require(store().match(["from": "Anna <anna@nordlicht.example>", "subject": "Ihre Bewerbung",
                                              "text": "Wir würden Sie gern zu einem Kennenlernen einladen."]))
        #expect(hit.0.company == "Nordlicht Digital")
        #expect(hit.1 == .talking)
    }

    @Test func aRejectionIsARejection() throws {
        let hit = try #require(store().match(["from": "karriere@kranich.example", "subject": "Ihre Bewerbung",
                                              "text": "Leider haben wir uns für eine andere Person entschieden."]))
        #expect(hit.0.company == "Kranich Weber")
        #expect(hit.1 == .rejected)
    }

    @Test func aBounceNamesTheAddressItFailedFor() throws {
        let hit = try #require(store().match(["from": "Mail Delivery Subsystem <mailer-daemon@googlemail.com>",
                                              "subject": "Delivery Status Notification (Failure)",
                                              "text": "Your message wasn't delivered to jobs@nordlicht.example"]))
        #expect(hit.0.company == "Nordlicht Digital")
        #expect(hit.1 == .bounced)
    }

    @Test func otherMailIsLeftAlone() {
        #expect(store().match(["from": "newsletter@shop.example", "subject": "Angebote der Woche", "text": "Nur heute"]) == nil)
    }

    @Test func aReplyIsRecordedOnTheSameApplication() throws {
        let store = store()
        let item = try #require(store.items.first { $0.key == "a1" })
        store.record(["id": item.id.uuidString, "company": item.company, "role": item.role, "stage": "talking",
                      "reply": "Einladung", "replied": "2026-12-06T10:00:00"])
        #expect(store.items.count == 2)
        #expect(store.items.first { $0.id == item.id }?.stage == .talking)
    }
}
