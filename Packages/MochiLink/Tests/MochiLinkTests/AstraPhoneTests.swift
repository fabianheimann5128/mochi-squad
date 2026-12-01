import Foundation
import Testing
@testable import MochiLink

/// Rules of the phone from the Astra audit: the progress under the latest own message (B59), what notifications show
/// with the message text switched off (B31), and which messages still need their files (B54).
@Suite struct AstraPhoneTests {
    private let en: PromptWording.Translate = { en, _ in en }

    private func question(at time: Date, agent: String = "Jahresabschluss") -> Approval {
        Approval(id: "q", agent: agent, avatar: "", permission: true, context: "rm -rf build", options: [.init(key: "1", title: "Yes", allow: true)], time: time)
    }

    @Test func anOlderQuestionDoesNotOverruleTheStateOfANewMessage() {
        let now = Date()
        let line = ChatLine(kind: .user, from: "", text: "Neuer Auftrag", time: now.addingTimeInterval(-60))
        let older = question(at: now.addingTimeInterval(-600))
        var box = Outbox(pending: [line.id])
        // Not delivered yet: "sent", not "needs you".
        #expect(box.progress(lines: [line], approvals: [older], coordinatorWorking: false, now: now) == .sent)
        // Failed: no progress at all, the bubble says what happened.
        box.sent(line.id, ok: false)
        #expect(box.progress(lines: [line], approvals: [older], coordinatorWorking: false, now: now) == nil)
        // Delivered: the older question is no reason to say this task needs the user.
        box.receipt(line.id, read: false, at: now)
        #expect(box.progress(lines: [line], approvals: [older], coordinatorWorking: false, now: now) == .arrived)
        // A question asked after the message: it needs the user.
        #expect(box.progress(lines: [line], approvals: [question(at: now)], coordinatorWorking: false, now: now) == .needsYou)
        box.receipt(line.id, read: true, at: now)
        #expect(box.progress(lines: [line], approvals: [older], coordinatorWorking: false, now: now) == .working)
    }

    @Test func withoutMessageTextNotificationsNameNobody() {
        let answer = ChatLine(kind: .coordinator, from: "Jahresabschluss", text: "Fertig: /Users/a/Kunden/Bilanz.pdf")
        let hidden = NotificationWording.line(answer, showText: false, en)
        #expect(!hidden.title.contains("Jahresabschluss") && !hidden.body.contains("Jahresabschluss") && !hidden.body.contains("Bilanz"))
        let shown = NotificationWording.line(answer, showText: true, en)
        #expect(shown.title == "Jahresabschluss" && shown.body.contains("Bilanz"))
        let ask = question(at: Date())
        let quiet = NotificationWording.approval(ask, showText: false, en)
        #expect(!quiet.title.contains("Jahresabschluss") && !quiet.body.contains("Jahresabschluss") && !quiet.body.contains("rm -rf"))
        let loud = NotificationWording.approval(ask, showText: true, en)
        #expect(loud.title.contains("Jahresabschluss") && loud.body.contains("rm -rf"))
    }

    @Test func onlyMessagesStillOnTheirWayOrNotPassedOnNeedTheirFiles() {
        let a = UUID(), b = UUID(), c = UUID(), d = UUID(), e = UUID()
        var box = Outbox(pending: [a, b, c, d, e])
        box.receipt(b, read: false, at: Date())
        box.receipt(c, read: false, refused: true, at: Date())
        box.receipt(d, read: false, failed: true, at: Date())
        box.inHistory([e])
        #expect(box.needingFiles == [a, c, d])
        box.discard(a)
        #expect(box.needingFiles == [c, d])
    }
}
