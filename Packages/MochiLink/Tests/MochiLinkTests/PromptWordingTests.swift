import Foundation
import Testing
@testable import MochiLink

/// Questions on the phone in the phone's language (report point 65, old point 30): the Mac sends the kind and the
/// answers' meaning, the phone words them with its own `t`; older Macs and phones keep working.
@Suite struct PromptWordingTests {
    let english: PromptWording.Translate = { en, _ in en }
    let german: PromptWording.Translate = { _, de in de }

    /// What a German Mac sends for an everyday approval.
    private func germanApproval(kind: String? = PromptKind.approval.rawValue, roles: Bool = true) -> Approval {
        Approval(id: "a", agent: "Mira", avatar: "", permission: true, context: "npm test",
                 options: [.init(key: "1", title: "Erlauben", allow: true, role: roles ? AnswerRole.allow.rawValue : nil),
                           .init(key: "2", title: "Erlauben und nicht mehr fragen", detail: "Yes, and don't ask again for npm",
                                 role: roles ? AnswerRole.allowAndDontAsk.rawValue : nil),
                           .init(key: "3", title: "Ablehnen", allow: false, role: roles ? AnswerRole.deny.rawValue : nil)],
                 title: "Mira fragt, bevor es weitergeht", explanation: "Das möchte Mira als Nächstes tun. Erlaube es, wenn es für dich passt.",
                 kind: kind)
    }

    private func trip(_ approval: Approval) throws -> Approval {
        try JSONDecoder().decode(Approval.self, from: JSONEncoder().encode(approval))
    }

    @Test func anEnglishPhoneWordsAGermanMacsQuestionInEnglish() throws {
        let got = try trip(germanApproval())
        #expect(got.headline(english) == "Mira asks before going on")
        #expect(got.subline(english) == "This is what Mira wants to do. Allow it if it looks right to you.")
        #expect(got.options.map { $0.label(english) } == ["Allow", "Allow and don't ask again", "Deny"])
        // The program's own words below an answer stay as they are.
        #expect(got.options[1].detail == "Yes, and don't ask again for npm")
        #expect(got.options.map { $0.label(german) } == ["Erlauben", "Erlauben und nicht mehr fragen", "Ablehnen"])
    }

    @Test func everyKindAndAnswerHasItsWordsInBothLanguages() {
        for kind in PromptKind.allCases {
            for t in [english, german] {
                #expect(!PromptWording.title(kind, agent: "Mira", t).isEmpty && !PromptWording.text(kind, agent: "Mira", t).isEmpty)
            }
            #expect(PromptWording.title(kind, agent: "Mira", english) != PromptWording.title(kind, agent: "Mira", german))
        }
        for role in AnswerRole.allCases {
            #expect(!PromptWording.answer(role, english).isEmpty && !PromptWording.answer(role, german).isEmpty)
        }
        #expect(PromptWording.text(.folder, agent: "Mira", folder: "Shop", english).contains("“Shop”"))
        #expect(PromptWording.text(.folder, agent: "Mira", folder: "Shop", german).contains("„Shop“"))
    }

    @Test func aMacOrPhoneThatDoesNotKnowTheFieldsFallsBackToTheMacsWords() throws {
        // An older Mac: no kind and no roles. The phone shows the Mac's text.
        let old = try trip(germanApproval(kind: nil, roles: false))
        #expect(old.headline(english) == "Mira fragt, bevor es weitergeht")
        #expect(old.options.map { $0.label(english) } == ["Erlauben", "Erlauben und nicht mehr fragen", "Ablehnen"])
        // A newer Mac with a kind or a role this phone does not know.
        var json = try #require(String(data: JSONEncoder().encode(germanApproval()), encoding: .utf8))
        json = json.replacingOccurrences(of: "\"approval\"", with: "\"somethingNew\"").replacingOccurrences(of: "\"allowAndDontAsk\"", with: "\"later2\"")
        let newer = try JSONDecoder().decode(Approval.self, from: Data(json.utf8))
        #expect(newer.promptKind == nil && newer.headline(english) == "Mira fragt, bevor es weitergeht")
        #expect(newer.options[1].label(english) == "Erlauben und nicht mehr fragen" && newer.options[0].label(english) == "Allow")
        // An older phone decodes the new message: the extra field is simply not there for it.
        struct OldOption: Decodable { let key: String; let title: String; let detail: String?; let allow: Bool? }
        struct OldApproval: Decodable { let id: String; let options: [OldOption]; let title: String?; let kind: String? }
        let seen = try JSONDecoder().decode(OldApproval.self, from: JSONEncoder().encode(germanApproval()))
        #expect(seen.options.map(\.title) == ["Erlauben", "Erlauben und nicht mehr fragen", "Ablehnen"] && seen.title != nil)
    }

    @Test func approvalLabelsOfTheProgramsAreRecognised() {
        #expect(PromptWording.approvalRole("Yes")! == (.allow, false))
        #expect(PromptWording.approvalRole("No")! == (.deny, false))
        #expect(PromptWording.approvalRole("No, and tell Claude what to do differently (esc)")! == (.deny, true))
        #expect(PromptWording.approvalRole("Yes, and don't ask again for npm commands")! == (.allowAndDontAsk, true))
        #expect(PromptWording.approvalRole("Yes, allow all edits during this session")! == (.allowForSession, true))
        #expect(PromptWording.approvalRole("Yes, and auto-accept edits")! == (.allowAutoEdits, true))
        #expect(PromptWording.approvalRole("Yes, and manually approve edits")! == (.allowManualEdits, true))
        #expect(PromptWording.approvalRole("Yes, but only this once")! == (.allow, true))
        #expect(PromptWording.approvalRole("Pro") == nil)
    }

    @Test func ideasAndFolderQuestionsAreWordedOnThePhone() throws {
        let idea = try trip(Approval(id: "idea-1", agent: "Mochi", avatar: "", permission: false, context: "Squad: Shop\n\nCheck links",
                                     options: [.init(key: "yes", title: "Mach", role: "doIt"), .init(key: "later", title: "Später", role: "later"),
                                               .init(key: "no", title: "Nein", role: "no")], idea: true))
        #expect(idea.options.map { $0.label(english) } == ["Do it", "Later", "No"])
        let folder = try trip(Approval(id: "f", agent: "Mira", avatar: "", permission: true, context: "",
                                       options: [.init(key: "1", title: "Ja, hier arbeiten", allow: true, role: "workHere"),
                                                 .init(key: "2", title: "Nein", allow: false, role: "no")],
                                       title: "Darf Mira in diesem Ordner arbeiten?", explanation: "…", folder: "/Users/a/Shop", kind: "folder"))
        #expect(folder.headline(english) == "May Mira work in this folder?")
        #expect(folder.subline(english).contains("“Shop”") && folder.options.map { $0.label(english) } == ["Yes, work here", "No"])
    }
}
