import SwiftUI

/// Full access the coordinators asked for and the user has not answered yet. Each request names the agent, its role,
/// model and squad (with the folder, two squads may share a name); giving it is checked again against the agent as
/// it was asked about (SessionManager.answer).
struct AccessRequestsView: View {
    @EnvironmentObject private var manager: SessionManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                Text(t("Requests", "Anfragen")).font(.system(size: 22, weight: .semibold))
                Spacer()
                Button(t("Done", "Fertig")) { dismiss() }.buttonStyle(.primaryPill).keyboardShortcut(.cancelAction)
            }
            Text(t("Your coordinator asked for full access for these agents. Only you can give it. If an agent changed since the request, nothing is given.",
                   "Dein Koordinator hat für diese Agenten Vollzugriff angefragt. Nur du kannst ihn geben. Hat sich ein Agent seit der Anfrage geändert, wird nichts gegeben."))
                .explanation()
            if manager.accessRequests.isEmpty {
                Text(t("No open requests.", "Keine offenen Anfragen.")).font(.system(size: 13)).foregroundStyle(Desk.dim)
            }
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(manager.accessRequests) { request in row(request) }
                }
            }
            .frame(maxHeight: 420)
        }
        .padding(24).frame(width: 520)
        // Answering the last one closes the sheet: there is nothing left to decide.
        .onChange(of: manager.accessRequests.isEmpty) { _, empty in if empty { dismiss() } }
    }

    private func row(_ request: SessionManager.AccessRequest) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(request.agent).font(.system(size: 14, weight: .semibold))
                Text("\(request.job) · \(request.model) · \(request.plan)").font(.system(size: 12)).foregroundStyle(Desk.dim).lineLimit(1)
                Spacer()
                Text(request.date.formatted(.relative(presentation: .named).locale(L10n.language.locale)))
                    .font(.system(size: 11)).foregroundStyle(Desk.faint)
            }
            Text(t("Squad “\(request.squadName)”, asked by \(request.lead)", "Squad „\(request.squadName)“, angefragt von \(request.lead)"))
                .font(.system(size: 12.5))
            Text(request.squad).font(.system(size: 11)).foregroundStyle(Desk.faint).lineLimit(1).truncationMode(.middle).help(request.squad)
            Text(t("No protected work area and no questions: every file and app on this Mac. The agent is told to ask before spending money; that is an instruction, not a lock.",
                   "Kein geschützter Arbeitsbereich und keine Rückfragen: alle Dateien und Apps auf diesem Mac. Der Agent soll vor dem Geldausgeben fragen; das ist eine Anweisung, keine Sperre."))
                .font(.system(size: 11.5)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button(t("Decline", "Ablehnen")) { manager.answer(request.id, give: false) }
                Button(t("Give full access", "Vollzugriff geben")) { manager.answer(request.id, give: true) }.buttonStyle(.primaryPill)
            }
        }
        .padding(12).field(12)
    }
}
