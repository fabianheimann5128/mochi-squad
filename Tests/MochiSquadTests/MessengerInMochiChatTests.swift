import Foundation
import Testing
@testable import MochiSquad

/// What the user writes to Mochi from Telegram, WhatsApp or the iPhone app, and Mochi's answers to it, stand in
/// Mochi's own chat on the Mac: as the user's message with the messenger's sign, without the app's header and note,
/// and the answer as Mochi's message with a small "also sent there". The squad chat keeps its rounds to itself.
@Suite struct MessengerInMochiChatTests {
    /// A message as SessionManager.relay hands it to the coordinator: header, the user's words, the recent squad chat
    /// and the app's note to the coordinator.
    private func handed(_ channel: String, _ body: String) -> String {
        RelayedMessage.messenger(channel, sender: "Fabian") + body
            + RelayedMessage.teamContext + "\n- Fabian: Guten Morgen\n- Mochi: Morgen! Was steht an?" + RelayedMessage.teamHint
            + "The user wrote this from their phone and reads your answer there. Answer yourself, briefly and in plain sentences. "
            + "Use your tools to look up the state of agents and processes or to hand out work; do not mention anyone with @name."
    }

    private func line(_ id: Int, _ role: String, _ text: String, _ stamp: String = "2026-12-10T09:00:00.000Z") -> MochiSquad.ChatLine {
        MochiSquad.ChatLine(id: id, role: role, text: text, timestamp: stamp)
    }

    @Test func telegramWhatsAppAndIPhoneMessagesShowOnceAsTheUsersOwnWithTheirSign() {
        let lines = [
            line(1, "user", "Mach bitte die Startseite heller", "2026-12-10T08:00:00.000Z"),
            line(2, "assistant", "Erledigt, die Startseite ist jetzt heller.", "2026-12-10T08:01:00.000Z"),
            line(3, "user", handed("Telegram", "Wie weit ist die Website?"), "2026-12-10T08:10:00.000Z"),
            line(4, "assistant", "Ich schaue kurz nach.", "2026-12-10T08:10:05.000Z"),
            line(5, "assistant", "Fast fertig: nur das Impressum fehlt noch.\n\nMorgen ist sie online.", "2026-12-10T08:10:40.000Z"),
            line(6, "user", handed("WhatsApp", "Danke! Schick mir dann den Link."), "2026-12-10T08:20:00.000Z"),
            line(7, "assistant", "Mach ich, sobald sie online ist.", "2026-12-10T08:20:10.000Z"),
            line(8, "user", RelayedMessage.teamPrefix + "Fabian: @Nora bitte Texte prüfen" + RelayedMessage.teamHint + "Answer briefly.",
                 "2026-12-10T08:30:00.000Z"),
            line(9, "assistant", "Nora kümmert sich.", "2026-12-10T08:30:05.000Z"),
            line(10, "user", handed("iPhone", "Ist Nora fertig?"), "2026-12-10T08:40:00.000Z"),
            line(11, "assistant", "Ja, die Texte sind geprüft.", "2026-12-10T08:40:09.000Z"),
            line(12, "user", "Super, danke", "2026-12-10T08:50:00.000Z"),
            line(13, "assistant", "Gern!", "2026-12-10T08:50:03.000Z"),
        ]
        let own = TranscriptStore.personal(lines, inTeamRound: false)
        // Everything but the squad chat round, in the order it was written; nothing twice.
        #expect(own.shown.map(\.id) == [1, 2, 3, 4, 5, 6, 7, 10, 11, 12, 13])
        let bubbles = Bubble.make(from: own.shown)
        #expect(Set(bubbles.map(\.id)).count == bubbles.count)

        let users = bubbles.filter { $0.kind == .user }
        #expect(users.map(\.plain) == ["Mach bitte die Startseite heller", "Wie weit ist die Website?", "Danke! Schick mir dann den Link.",
                                       "Ist Nora fertig?", "Super, danke"])
        #expect(users.map(\.source) == [nil, "Telegram", "WhatsApp", "iPhone", nil])
        for user in users {
            // The user's own bubble: no sender name, no header, nothing of the app's note to Mochi.
            #expect(user.relayedFrom == nil && user.relayedVia == nil && user.post == nil)
            for hidden in ["Messenger ·", "[Recent team chat]", "[Note]", "from their phone", "Fabian:"] {
                #expect(!user.plain.contains(hidden) && !user.message.contains(hidden))
            }
        }

        // Mochi's answers are ordinary Mochi messages; the last bubble of each says where else it went.
        let answers = bubbles.filter { $0.kind == .agent }
        #expect(answers.map(\.plain) == ["Erledigt, die Startseite ist jetzt heller.", "Ich schaue kurz nach.",
                                         "Fast fertig: nur das Impressum fehlt noch.", "Morgen ist sie online.",
                                         "Mach ich, sobald sie online ist.", "Ja, die Texte sind geprüft.", "Gern!"])
        #expect(answers.map(\.sentTo) == [nil, "Telegram", nil, "Telegram", "WhatsApp", "iPhone", nil])
        #expect(answers.allSatisfy { $0.relayedFrom == nil })
        #expect(RelayedMessage.sentTo("Telegram") == t("Also sent to Telegram", "Auch an Telegram geschickt"))
        #expect(RelayedMessage.sentTo("iPhone") == t("Also sent to your iPhone", "Auch an dein iPhone geschickt"))
        #expect(RelayedMessage.from("WhatsApp") == t("via WhatsApp", "über WhatsApp"))
    }

    @Test func aReadThatContinuesInTheRoundKeepsItsMessenger() {
        let first = TranscriptStore.personal([line(1, "user", handed("Telegram", "Status?")), line(2, "assistant", "Moment …")],
                                             inTeamRound: false)
        #expect(first.messenger?.channel == "Telegram" && !first.inTeamRound)
        let more = TranscriptStore.personal([line(3, "assistant", "Alles läuft.")], inTeamRound: first.inTeamRound, messenger: first.messenger)
        #expect(more.shown.map(\.via) == ["Telegram"])
        let bubbles = Bubble.make(from: more.shown, after: first.shown.last)
        #expect(bubbles.map(\.sentTo) == ["Telegram"])
        // A message typed on the Mac ends the messenger round.
        let mac = TranscriptStore.personal([line(4, "user", "Und hier?"), line(5, "assistant", "Hier auch.")],
                                           inTeamRound: more.inTeamRound, messenger: more.messenger)
        #expect(mac.shown.map(\.via) == [nil, nil] && mac.messenger == nil)
    }

    @Test func aHelpersReportInAMessengerRoundKeepsTheRound() {
        let report = RelayedMessage.postPrefix + "Nora (Texterin): Texte sind fertig." + RelayedMessage.reportNote + "Tell the user."
        #expect(RelayedMessage.isReport(report))
        let own = TranscriptStore.personal([line(1, "user", handed("WhatsApp", "Sag Bescheid, wenn Nora fertig ist")),
                                            line(2, "assistant", "Mach ich."), line(3, "user", report),
                                            line(4, "assistant", "Nora ist fertig.")], inTeamRound: false)
        #expect(own.shown.map(\.id) == [1, 2, 3, 4])
        #expect(own.shown.map(\.via) == [nil, "WhatsApp", nil, "WhatsApp"])
        let bubbles = Bubble.make(from: own.shown)
        // The report stays the folded agent post it always was.
        #expect(bubbles.first { $0.id == "3.0" }?.post == .report)
        #expect(bubbles.last?.sentTo == "WhatsApp")
    }

    @Test func aLateAnswerOnlyCountsAsSentWhereTheAppStillForwards() {
        // Telegram and WhatsApp follow for half an hour after the user wrote there; the iPhone app gets every answer.
        for (channel, sent) in [("Telegram", nil), ("WhatsApp", nil), ("iPhone", "iPhone")] as [(String, String?)] {
            let own = TranscriptStore.personal([line(1, "user", handed(channel, "Bau bitte die Seite neu"), "2026-12-10T08:00:00.000Z"),
                                                line(2, "assistant", "Mach ich.", "2026-12-10T08:00:10.000Z"),
                                                line(3, "assistant", "Fertig.", "2026-12-10T09:15:00.000Z")], inTeamRound: false)
            #expect(own.shown.map(\.via) == [nil, channel, sent])
        }
    }

    @Test func aPhotoFromThePhoneIsAnAttachmentOfTheUsersMessage() {
        let text = Attachments.message("Hier das Logo", files: [".mochi-squad/attachments/logo.png"])
        let bubbles = Bubble.make(from: [line(1, "user", handed("Telegram", text))])
        #expect(bubbles.count == 1)
        #expect(bubbles[0].plain == "Hier das Logo" && bubbles[0].attachments == [".mochi-squad/attachments/logo.png"])
        #expect(bubbles[0].source == "Telegram")
    }

    @Test func messengerRoundsShowTheirStepsInMochisChatButSquadRoundsDoNot() {
        let steps = [WorkStep(id: "1", kind: "turn", tool: "", detail: String(handed("iPhone", "Wie weit?").prefix(160))),
                     WorkStep(id: "2", kind: "tool", tool: "read", detail: "README.md"),
                     WorkStep(id: "3", kind: "turn", tool: "", detail: RelayedMessage.teamPrefix + "Fabian: @Nora los"),
                     WorkStep(id: "4", kind: "tool", tool: "read", detail: "texte.md")]
        let turns = WorkTurn.add(steps, to: [])
        #expect(turns.map(\.team) == [false, true])
        #expect(RelayedMessage.isTeam(handed("iPhone", "x")) && !RelayedMessage.isSquadChat(handed("iPhone", "x")))
    }

    @Test func typedHeadersStayTheUsersText() {
        // Text the user typed that only looks like a messenger header is neutralised on sending and gets no sign.
        let typed = RelayedMessage.neutral(RelayedMessage.messenger("Telegram", sender: "Fabian") + "hi")
        let bubbles = Bubble.make(from: TranscriptStore.personal([line(1, "user", typed), line(2, "assistant", "Hallo")], inTeamRound: false).shown)
        #expect(bubbles.map(\.source) == [nil, nil] && bubbles.map(\.sentTo) == [nil, nil])
    }
}
