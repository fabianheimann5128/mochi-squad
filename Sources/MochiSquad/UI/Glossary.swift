import SwiftUI

/// The words of Mochi Squad in one sentence each, for someone who has never used an agent app.
struct Glossary: View {
    @Environment(\.dismiss) private var dismiss

    struct Entry: Identifiable {
        let symbol: String
        let word: String
        let text: String
        var id: String { word }
    }

    static var entries: [Entry] { [
        Entry(symbol: "person.3.fill", word: "Squad",
              text: t("Your team for one project. Every squad has its own folder where its work is saved.",
                      "Dein Team für ein Projekt. Jeder Squad hat einen eigenen Ordner, in dem seine Arbeit liegt.")),
        Entry(symbol: "star.fill", word: t("Coordinator", "Koordinator"),
              text: t("The one you talk to. Tell it what you need; it hires agents and hands out the work.",
                      "Dein Ansprechpartner. Sag ihm, was du brauchst; er stellt Agenten an und verteilt die Arbeit.")),
        Entry(symbol: "person.fill", word: "Agent",
              text: t("A team member with one job, such as research or code. It runs on Claude Code or Codex.",
                      "Ein Teammitglied mit einer Aufgabe, zum Beispiel Recherche oder Code. Es läuft mit Claude Code oder Codex.")),
        Entry(symbol: "hand.raised.fill", word: t("Approval", "Freigabe"),
              text: t("Before an agent does something important, it asks you. You see in plain words what will happen and say yes or no.",
                      "Bevor ein Agent etwas Wichtiges tut, fragt er dich. Du siehst in klaren Worten, was passiert, und sagst Ja oder Nein.")),
        Entry(symbol: "lock.fill", word: t("Rights", "Rechte"),
              text: t("“Look only” looks but changes nothing. “Work in its folder” changes files only in the squad's folder, also reads your Downloads, Documents and Desktop and uses the web: the right choice for most agents. “Full access” may do anything on this Mac: only for agents you trust completely.",
                      "„Nur anschauen“ schaut, ändert aber nichts. „Im Squad-Ordner arbeiten“ ändert nur im Ordner des Squads Dateien, liest aber auch Downloads, Dokumente und Schreibtisch und nutzt das Web: für die meisten Agenten das Richtige. „Vollzugriff“ darf alles auf diesem Mac: nur für Agenten, denen du voll vertraust.")),
        Entry(symbol: "clock.arrow.circlepath", word: t("Routine", "Routine"),
              text: t("A task an agent does by itself at set times, for example every Monday morning.",
                      "Eine Aufgabe, die ein Agent zu festen Zeiten von selbst erledigt, zum Beispiel jeden Montagmorgen.")),
        Entry(symbol: "graduationcap.fill", word: "Skills",
              text: t("Extra abilities your agents can use, for example editing videos or reading PDFs.",
                      "Zusätzliche Fähigkeiten, die deine Agenten nutzen können, zum Beispiel Videos schneiden oder PDFs lesen.")),
        Entry(symbol: "brain", word: "Mochi Memory",
              text: t("What your agents remember about you and your work. You can read and change all of it.",
                      "Was sich deine Agenten über dich und deine Arbeit merken. Du kannst alles lesen und ändern.")),
        Entry(symbol: "creditcard.fill", word: t("Subscription", "Abo"),
              text: t("Your agents work with your own Claude or ChatGPT subscription. Mochi Squad stores no passwords.",
                      "Deine Agenten arbeiten mit deinem eigenen Claude- oder ChatGPT-Abo. Mochi Squad speichert keine Passwörter.")),
    ] }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(t("Words in brief", "Begriffe kurz erklärt")).font(.system(size: 20, weight: .bold))
                    Text(t("Everything you need, in one sentence each.", "Alles Wichtige, je in einem Satz.")).font(.system(size: 13)).foregroundStyle(Desk.dim)
                }
                Spacer()
                Button(t("Done", "Fertig")) { dismiss() }.buttonStyle(.primaryPill).keyboardShortcut(.cancelAction)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(Self.entries.enumerated()), id: \.element.id) { index, entry in
                        HStack(alignment: .top, spacing: 14) {
                            Image(systemName: entry.symbol).font(.system(size: 14, weight: .semibold)).foregroundStyle(Desk.accent)
                                .frame(width: 34, height: 34).background(Desk.accent.opacity(0.13), in: Circle())
                            VStack(alignment: .leading, spacing: 3) {
                                Text(entry.word).font(.system(size: 14, weight: .semibold))
                                Text(entry.text).font(.system(size: 13)).foregroundStyle(Desk.dim).lineSpacing(2.5)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(12).field(14)
                        .rise(Double(index) * 0.03, distance: 8)
                    }
                }
            }
        }
        .padding(22).frame(width: 520, height: 620)
    }
}
