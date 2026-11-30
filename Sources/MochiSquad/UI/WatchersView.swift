import SwiftUI

/// Every watcher of every squad: what it looks for, how often, when it last checked and what it saw; pause or remove.
struct WatchersView: View {
    @EnvironmentObject private var store: RoutineStore
    @EnvironmentObject private var agents: AgentStore
    @Environment(\.dismiss) private var dismiss
    @State private var removing: Routine?

    private var watchers: [Routine] { store.routines.filter { $0.watch != nil } }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(t("Watchers", "Beobachter")).font(.system(size: 20, weight: .bold))
                    Text(t("They check something for you and report only when it happens.",
                           "Sie prüfen etwas für dich und melden sich nur, wenn es eintritt.")).font(.system(size: 13)).foregroundStyle(Desk.dim)
                }
                Spacer()
                Button(t("Done", "Fertig")) { dismiss() }.buttonStyle(.primaryPill).keyboardShortcut(.cancelAction)
            }
            if watchers.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "eye").font(.system(size: 26, weight: .light)).foregroundStyle(Desk.faint)
                    Text(t("No watchers yet", "Noch keine Beobachter")).font(.system(size: 14, weight: .semibold))
                    Text(t("Tell your coordinator, for example: “Tell me when the price of … falls below 200 €.”",
                           "Sag deinem Koordinator zum Beispiel: „Sag mir, wenn der Preis von … unter 200 € fällt.“"))
                        .font(.system(size: 12.5)).foregroundStyle(Desk.dim).multilineTextAlignment(.center).frame(maxWidth: 380)
                }.frame(maxWidth: .infinity).padding(.vertical, 50)
            } else {
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(watchers) { row($0) }
                    }
                }
            }
        }
        .padding(22).frame(width: 600, height: 520)
        .onAppear { store.readRuns() }
        .confirmationDialog(t("Remove this watcher?", "Diesen Beobachter entfernen?"), isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } })) {
            Button(t("Remove", "Entfernen"), role: .destructive) { if let removing { store.remove(removing) }; removing = nil }
        }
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
            Button { removing = routine } label: {
                Image(systemName: "trash").font(.system(size: 12)).foregroundStyle(Desk.dim).frame(width: 28, height: 28)
            }.buttonStyle(.press).help(t("Remove", "Entfernen"))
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
        return t("Last check \(when) did not work.", "Die letzte Prüfung \(when) hat nicht geklappt.")
    }
}
