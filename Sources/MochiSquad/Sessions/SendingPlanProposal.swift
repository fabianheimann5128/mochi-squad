import Foundation

/// A sending plan of the app "Job applications" that Mochi asked for and that switches sending on or sends more.
/// Like a SettingProposal it waits for the user's click, but only on the Mac: it is never offered to the phone or a
/// messenger, since a message there may come from anyone who writes to the user. Nothing changes before "Switch on",
/// and only if the plan is still the one the card was made from.
struct SendingPlanProposal: Identifiable, Equatable {
    let id: String
    /// The squad whose coordinator asked; its chat shows the card.
    let project: String
    let before: SendingPlan
    let after: SendingPlan
    let time: Date

    /// What the card says, worded by the app.
    var change: String {
        before.active
            ? t("Send more: \(after.summary)", "Mehr senden: \(after.summary)")
            : t("Switch sending on: \(after.summary)", "Versand einschalten: \(after.summary)")
    }
}

extension SessionManager {
    /// The tool applications_plan. Pausing, and any change while sending is off, apply at once. Switching sending on,
    /// or sending more while it is on, becomes a card the user confirms in the app.
    func changeSendingPlan(_ args: [String: String], project: String, store: JobApplicationStore) -> [String: Any] {
        var plan = store.plan
        if let active = args["active"], active != "-" { plan.active = ["yes", "on", "true", "ja"].contains(active.lowercased()) }
        if let minutes = Int(args["minutes"] ?? "") { plan.minutes = minutes }
        if let from = Int(args["from_hour"] ?? "") { plan.from = from }
        if let until = Int(args["until_hour"] ?? "") { plan.until = until }
        if let limit = Int(args["daily_limit"] ?? "") { plan.dailyLimit = max(limit, 1) }
        if let days = args["days"], days != "-" {
            plan.days = days.lowercased() == "all" ? [] : days.split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
        }
        plan.clamp()
        let day = ISO8601DateFormatter()
        day.formatOptions = [.withFullDate, .withTime, .withColonSeparatorInTime]
        if plan.sendsMore(than: store.plan) {
            let proposal = SendingPlanProposal(id: String(UUID().uuidString.prefix(8)).lowercased(), project: project,
                                               before: store.plan, after: plan, time: Date())
            planProposal = proposal
            return ["waiting_for_user": "Nothing changed yet. Sending applications in the user's name needs the user's own click: "
                    + "they see a card in the Mochi app on their Mac (in this chat and on the page 'Sending plan') and confirm it there. "
                    + "It cannot be confirmed from a messenger or the phone. Tell them in one short sentence to confirm it in the app on the Mac.",
                    "proposed": plan.summary, "per_day": plan.perDay, "active": store.plan.active]
        }
        store.setPlan(plan)
        if !store.plan.active { planProposal = nil }
        return ["plan": store.plan.summary, "active": store.plan.active, "per_day": store.plan.perDay,
                "next": store.plan.next().map { day.string(from: $0) } ?? "off"]
    }

    /// The user's click on the card in the app. False when the plan changed meanwhile (then nothing changes).
    @discardableResult
    func confirmSendingPlan(_ id: String, store: JobApplicationStore) -> Bool {
        guard let proposal = planProposal, proposal.id == id else { return false }
        planProposal = nil
        guard store.plan == proposal.before else {
            team.notice("📮 " + t("Not changed, the sending plan changed meanwhile.", "Nicht geändert, der Versandplan hat sich inzwischen geändert."),
                        project: proposal.project)
            return false
        }
        store.setPlan(proposal.after)
        team.notice("📮 " + t("Sending plan: ", "Versandplan: ") + proposal.after.summary, project: proposal.project)
        return true
    }

    func declineSendingPlan(_ id: String) {
        guard planProposal?.id == id else { return }
        planProposal = nil
    }
}
