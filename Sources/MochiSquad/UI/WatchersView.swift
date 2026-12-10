import SwiftUI

/// Every watcher of every squad: what it looks for, how often, when it last checked and what it saw; pause or remove.
struct WatchersView: View {
    @EnvironmentObject private var store: RoutineStore
    @EnvironmentObject private var agents: AgentStore
    @Environment(\.dismiss) private var dismiss
    @State private var removing: Routine?
    /// Puts a sentence into the coordinator's message field (the window then closes); nil: the examples are text only.
    var suggest: ((String) -> Void)? = nil

    private var watchers: [Routine] { store.routines.filter { $0.watch != nil } }

    /// What people ask for most: a price, a page that changes, a mail that comes.
    private var examples: [(symbol: String, text: String)] {
        [("tag", t("Tell me when the price of … falls below 200 €.", "Sag mir, wenn der Preis von … unter 200 € fällt.")),
         ("doc.text.magnifyingglass", t("Tell me when the page … shows something new.", "Sag mir, wenn auf der Seite … etwas Neues steht.")),
         ("calendar.badge.clock", t("Tell me when appointments at … become free.", "Sag mir, wenn bei … Termine frei werden."))]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: "eye.fill").font(.system(size: 15, weight: .semibold)).foregroundStyle(Desk.accent)
                    .frame(width: 38, height: 38).background(Desk.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(t("Watchers", "Beobachter")).font(.system(size: 18, weight: .bold))
                    Text(t("They check something for you and report only when it happens.",
                           "Sie prüfen etwas für dich und melden sich nur, wenn es eintritt.")).font(.system(size: 12.5)).foregroundStyle(Desk.dim)
                }
                Spacer()
                Button(t("Done", "Fertig")) { dismiss() }.buttonStyle(.primaryPill).keyboardShortcut(.cancelAction)
            }
            .padding(.bottom, 18)
            Rectangle().fill(Desk.rule).frame(height: 1).padding(.horizontal, -22)
            if watchers.isEmpty {
                empty
            } else {
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(watchers) { row($0) }
                    }.padding(.vertical, 18)
                }
            }
        }
        .padding(.horizontal, 22).padding(.top, 22)
        .frame(width: 600, height: 520, alignment: .top)
        .onAppear { store.readRuns() }
        .confirmationDialog(t("Remove this watcher?", "Diesen Beobachter entfernen?"), isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } })) {
            Button(t("Remove", "Entfernen"), role: .destructive) { if let removing { store.remove(removing) }; removing = nil }
        }
    }

    /// No watcher yet: what one is good for, and three ideas to start from.
    private var empty: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 20)
            VStack(spacing: 6) {
                Text(t("No watchers yet", "Noch keine Beobachter")).font(.system(size: 15, weight: .semibold))
                Text(suggest == nil ? t("Tell your Mochi what to keep an eye on, for example:", "Sag deinem Mochi, worauf er achten soll, zum Beispiel:")
                                    : t("Pick an idea; it lands in your Mochi's message field.", "Wähl eine Idee; sie landet im Nachrichtenfeld deines Mochi."))
                    .font(.system(size: 12.5)).foregroundStyle(Desk.dim).multilineTextAlignment(.center)
            }
            VStack(spacing: 8) {
                ForEach(examples, id: \.text) { example in
                    let line = HStack(spacing: 12) {
                        Image(systemName: example.symbol).font(.system(size: 13, weight: .medium)).foregroundStyle(Desk.accent).frame(width: 20)
                        Text(example.text).font(.system(size: 13)).foregroundStyle(Desk.text)
                        Spacer(minLength: 8)
                        if suggest != nil { Image(systemName: "arrow.up.right").font(.system(size: 11, weight: .semibold)).foregroundStyle(Desk.faint) }
                    }
                    .padding(.horizontal, 14).frame(height: 46).field(12)
                    if let suggest {
                        Button { suggest(example.text); dismiss() } label: { line.contentShape(Rectangle()) }.buttonStyle(.press)
                    } else {
                        line
                    }
                }
            }
            .frame(maxWidth: 440).padding(.top, 20)
            Spacer(minLength: 20)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func row(_ routine: Routine) -> some View {
        let watch = routine.watch!
        let last = store.runs.last { $0.routine == routine.id }
        return HStack(alignment: .top, spacing: 12) {
            Image(systemName: routine.active ? "eye.fill" : "eye.slash").font(.system(size: 13, weight: .semibold))
                .foregroundStyle(routine.active ? Desk.accent : Desk.faint)
                .frame(width: 34, height: 34).background((routine.active ? Desk.accent : Desk.faint).opacity(0.14), in: Circle())
            VStack(alignment: .leading, spacing: 4) {
                Text(watch.condition).font(.system(size: 13.5, weight: .semibold)).foregroundStyle(Desk.text).lineLimit(2)
                Text(watch.rhythm + " · " + (agents.agent(routine.agentID)?.name ?? routine.agent.name) + " · "
                     + URL(fileURLWithPath: routine.project).lastPathComponent)
                    .font(.system(size: 12)).foregroundStyle(Desk.faint)
                Text(status(last)).font(.system(size: 12)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                if watch.heavy {
                    Text(t("Checks often; that uses your plan noticeably.", "Prüft oft; das verbraucht spürbar von deinem Abo."))
                        .font(.system(size: 11.5)).foregroundStyle(Desk.warning)
                }
            }
            Spacer(minLength: 8)
            Toggle("", isOn: Binding(get: { routine.active }, set: { on in
                guard let agent = agents.agent(routine.agentID) else { return }
                var changed = routine
                changed.active = on
                store.save(changed, agent: agent)
            }))
            .toggleStyle(.switch).labelsHidden().help(routine.active ? t("Pause", "Pausieren") : t("Resume", "Fortsetzen"))
            .accessibilityLabel(watch.condition)
            Button { removing = routine } label: {
                Image(systemName: "trash").font(.system(size: 12)).foregroundStyle(Desk.dim).frame(width: 28, height: 28)
            }.buttonStyle(.press).help(t("Remove", "Entfernen")).accessibilityLabel(t("Remove", "Entfernen"))
        }
        .padding(14).field(14)
    }

    private func status(_ run: RoutineRun?) -> String {
        guard let run else { return t("Not checked yet.", "Noch nicht geprüft.") }
        let when = Timestamp.date(run.end ?? run.start).map { $0.formatted(date: .abbreviated, time: .shortened) } ?? ""
        if run.silent == true {
            let seen = (run.seen ?? "").isEmpty ? "" : t(" · saw: ", " · sah: ") + (run.seen ?? "")
            return t("Last checked \(when): not yet", "Zuletzt geprüft \(when): noch nicht") + seen
        }
        if run.code == 0 { return t("Reported \(when).", "Gemeldet \(when).") }
        if run.stopped == true { return t("Last check \(when) was stopped by you.", "Die letzte Prüfung \(when) hast du angehalten.") }
        if run.interrupted == true {
            return t("Last check \(when) was interrupted. It runs again at its next time.",
                     "Die letzte Prüfung \(when) wurde unterbrochen. Sie läuft zur nächsten Zeit wieder.")
        }
        if let provider = run.signInExpired { return SignInTrouble.message(provider, routines: true) }
        return t("Last check \(when) did not work.", "Die letzte Prüfung \(when) hat nicht geklappt.")
    }
}
