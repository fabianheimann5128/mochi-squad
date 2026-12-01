import Foundation

/// An agent's plan reached its limit: it can go on with another plan of the user's (a stand-in) until its own one
/// starts over, and then comes back. The agent's own settings never change; `Agent.standIn` only says which plan its
/// sessions start with meanwhile (`Agent.running`). Both switches carry the conversation over as a summary that the
/// plan taking over writes (`SessionManager.handOver`), and the chat goes on below the earlier one.
///
/// What happens is the user's choice (`AppSettings.fallback`): ask each time (the default), switch on its own, or wait.
/// Switching on its own needs two things: usage numbers from the client itself that confirm the limit (a line on the
/// screen alone may be a quote or an answer), and a plan of the same program, so the chat stays with the same company.
/// Everything else is asked, with the plan, its company and what is sent there named on the card.

extension LimitOffer {
    /// Which plan of which company would get what: the agent's latest chat goes there once, in its original wording,
    /// to be summarised, and the chat continues there.
    @MainActor func text(agent name: String) -> String {
        let company = plan.provider.vendor
        let used = usage.map { t(" \(to) has used \(Int($0.rounded())) % so far.", " \(to) ist bisher zu \(Int($0.rounded())) % verbraucht.") }
            ?? t(" How much of \(to) is used is not known yet.", " Wie viel von \(to) verbraucht ist, ist noch nicht bekannt.")
        let starts = back.map { " " + t("\(own) starts over \(LimitStore.when($0.timeIntervalSince1970)).", "\(own) beginnt \(LimitStore.when($0.timeIntervalSince1970)) neu.") } ?? ""
        return t("\(name) can go on with your plan \(to) (\(company), \(model)) in the meantime. For that, \(name)'s latest chat in its original wording (at most about 60,000 characters) goes to \(to) once, which writes a summary, and the chat continues there. Once \(own) is free again, \(name) comes back.",
                 "\(name) kann so lange mit deinem Abo \(to) (\(company), \(model)) weitermachen. Dazu geht der letzte Chat von \(name) im Wortlaut (höchstens etwa 60.000 Zeichen) einmal an \(to), das eine Zusammenfassung schreibt, und der Chat geht dort weiter. Sobald \(own) wieder frei ist, wechselt \(name) zurück.")
            + starts + used
    }
}

/// The question shown in the agent's chat while the user decides. It holds for one session of the agent: it goes
/// when that session ends, and every condition is checked again on the click.
struct LimitOffer: Equatable {
    var id = UUID()
    /// The plan taking over, and the one that reached its limit: the plan the reporting session really ran with.
    let plan: SessionManager.Plan
    let source: SessionManager.Plan
    /// The session whose client reported the limit.
    let session: UUID
    /// Plan names for the text: "Claude", "ChatGPT · Work"; `own` is the agent's own plan it comes back to.
    let from: String, to: String, own: String
    /// The model the agent works with on `plan` ("Opus 5.5").
    let model: String
    /// When the agent's own plan starts over, if known.
    let back: Date?
    /// How full the plan taking over is; nil while no numbers are known for it.
    let usage: Double?
}

extension SessionManager {
    /// A plan: a program and one of its extra plans (nil: the regular sign-in).
    struct Plan: Hashable {
        let provider: Provider
        let account: String?
        var id: String { Agent.planID(provider, account) }
    }

    /// What the usage numbers say about a plan. `percent` is nil while the client has reported nothing for it:
    /// unknown is not the same as empty. `stamp` is when the numbers were reported.
    struct PlanUsage: Equatable {
        var percent: Double?
        var resets: Date?
        var stamp: Date?
    }

    /// A plan counts as full from here on; the usage numbers are only as fresh as the last answer, so the last 5 %
    /// are kept as a reserve.
    nonisolated static let fullAt: Double = 95
    /// Without a reset time from the client, the agent tries its own plan again after this long.
    nonisolated static let standInDefault: TimeInterval = 5 * 3600
    /// A plan whose limit only the screen showed is left out as a stand-in for this long.
    nonisolated static let unconfirmedBlock: TimeInterval = 3600
    /// A failed return is tried again after this long; the own plan's reset time itself stays.
    nonisolated static let returnRetry: TimeInterval = 1800

    /// The plan an agent at its limit goes on with: another plan of the same program first (the same models), then
    /// the other program's. Only plans that are signed in, not full and not seen at their limit lately (`blocked`);
    /// never the plan it is on now, nor its own while that one is still at its limit. Unknown numbers do not exclude
    /// a plan (a plan that was never used has none); the card then says they are unknown.
    nonisolated static func standInPlan(for agent: Agent, extra: [Provider: [String]], ready: (Plan) -> Bool,
                                        used: (Plan) -> Double?, blocked: (Plan) -> Bool = { _ in false }) -> Plan? {
        let now = agent.running
        let own = Plan(provider: agent.provider, account: agent.account)
        let current = Plan(provider: now.provider, account: now.account)
        let order = [now.provider, now.provider == .claude ? .codex : .claude]
        let candidates = order.flatMap { provider in [Plan(provider: provider, account: nil)] + (extra[provider] ?? []).map { Plan(provider: provider, account: $0) } }
        return candidates.first { plan in
            plan != current && !(agent.standIn != nil && plan == own) && !blocked(plan) && ready(plan) && (used(plan) ?? 0) < fullAt
        }
    }

    /// What the agent runs with on `plan`: on its own program it keeps model and reasoning where that plan offers them,
    /// otherwise it takes the plan's standard model; Codex keeps a model list per plan. A second stand-in keeps when
    /// the first began and when the agent's own plan starts over: those belong to the own plan, not to the one that
    /// filled up in between.
    nonisolated static func standIn(for agent: Agent, on plan: Plan, until: Date?, now: Date = Date(),
                                    models: (Plan) -> [String] = { $0.provider.models(account: $0.account) },
                                    efforts: (Plan, String) -> [String] = { $0.provider.efforts(for: $1, account: $0.account) }) -> Agent.StandIn {
        let offered = models(plan)
        var model = plan.provider == agent.provider ? agent.model : (offered.first ?? plan.provider.defaultModel(account: plan.account))
        if plan.provider == .claude, plan.provider != agent.provider { model = ClaudeModels.standard }
        if !offered.isEmpty, !offered.contains(model) { model = plan.provider == .claude ? ClaudeModels.standard : offered[0] }
        let efforts = efforts(plan, model)
        let effort = plan.provider == agent.provider && (agent.effort.isEmpty || efforts.contains(agent.effort))
            ? agent.effort : (efforts.contains("medium") ? "medium" : "")
        let earlier = agent.standIn
        return Agent.StandIn(provider: plan.provider, model: model, effort: effort, account: plan.account,
                             since: earlier?.since ?? now, until: earlier == nil ? until : earlier?.until)
    }

    /// "Claude", "ChatGPT", or with an extra plan's name: "ChatGPT · Work".
    func planName(_ plan: Plan) -> String {
        let base = plan.provider == .claude ? "Claude" : "ChatGPT"
        guard let account = plan.account, let name = settings.accounts(for: plan.provider).first(where: { $0.id == account })?.name else { return base }
        return base + " · " + name
    }

    // MARK: Plans seen at their limit

    /// Remembers that a plan is at its limit until `until`, so it is not offered as a stand-in meanwhile.
    func block(_ plan: Plan, until: Date) {
        blockedPlans[plan.id] = max(blockedPlans[plan.id] ?? .distantPast, until)
    }

    func isBlocked(_ plan: Plan, now: Date = Date()) -> Bool {
        blockedPlans[plan.id].map { $0 > now } ?? false
    }

    /// Is the plan signed in? An extra plan by its program and id: old data may hold a Claude and a ChatGPT plan
    /// with the same id.
    nonisolated static func signedIn(_ plan: Plan, _ status: ClientStatus?) -> Bool {
        guard let status else { return false }
        guard let account = plan.account else { return status.entry(plan.provider).loggedIn }
        return status.signedIn(plan.provider, account)
    }

    /// Why `plan` cannot take over right now, or nil: removed, signed out, full or seen at its limit.
    func planProblem(_ plan: Plan, status: ClientStatus?) -> String? {
        let name = planName(plan)
        if let account = plan.account, !settings.accounts(for: plan.provider).contains(where: { $0.id == account }) {
            return t("the plan \(name) was removed.", "Das Abo \(name) wurde entfernt.")
        }
        guard Self.signedIn(plan, status) else { return t("\(name) is not signed in.", "\(name) ist nicht angemeldet.") }
        guard (planUsage(plan.id).percent ?? 0) < Self.fullAt, !isBlocked(plan) else {
            return t("\(name) is at its limit as well.", "\(name) ist ebenfalls am Limit.")
        }
        return nil
    }

    /// The plan an agent's next session really starts with.
    func runningPlan(of agent: Agent) -> Plan {
        let running = agent.running
        return Plan(provider: running.provider, account: effectiveAccount(running))
    }

    /// Every extra plan id by program.
    private var extraPlans: [Provider: [String]] {
        Dictionary(uniqueKeysWithValues: Provider.allCases.map { ($0, settings.accounts(for: $0).map(\.id)) })
    }

    // MARK: Going to a stand-in

    /// A session's client showed that its plan is at the limit. The event belongs to that session and to the plan it
    /// was started with; it counts only while it is the agent's running session.
    func limitReached(_ session: AgentSession) {
        guard sessions.contains(where: { $0.id == session.id }), session.isRunning else { return }
        limitReached(session: session.id, agent: session.agentID, source: Plan(provider: session.provider, account: session.account))
    }

    func limitReached(session: UUID, agent id: UUID, source: Plan) {
        guard let agent = agents.agent(id), agent.archived != true, runningSessionID(id) == session,
              !switching.contains(id), limitOffers[id] == nil else { return }
        let usage = planUsage(source.id)
        // The screen alone may be wrong (a quote or an answer that looks like the client's line). Only the client's own
        // numbers confirm the limit; without them the user is asked, never switched on its own.
        let confirmed = (usage.percent ?? 0) >= Self.fullAt
        block(source, until: confirmed ? (usage.resets ?? Date().addingTimeInterval(Self.standInDefault)) : Date().addingTimeInterval(Self.unconfirmedBlock))
        guard settings.value.fallbackMode != .off else {
            // "Wait": no other plan is looked for, but the chat says why the agent does not answer and until when.
            notice = Self.waitNotice(agent: agent.name, plan: planName(source), resets: confirmed ? usage.resets : nil, confirmed: confirmed)
            return
        }
        Task { await offerStandIn(session: session, agent: id, source: source, resets: usage.resets, confirmed: confirmed) }
    }

    /// The agent is still at the limit its session reported: the same session runs, on the same plan.
    private func stillAtLimit(_ id: UUID, session: UUID, source: Plan) -> Agent? {
        guard let agent = agents.agent(id), agent.archived != true, runningSessionID(id) == session,
              runningPlan(of: agent) == source, !switching.contains(id), limitOffers[id] == nil else { return nil }
        return agent
    }

    /// What the chat says when an agent waits for its plan ("Wait" chosen for plans at the limit).
    static func waitNotice(agent: String, plan: String, resets: Date?, confirmed: Bool) -> String {
        let when = resets.map { " " + t("It starts over \(LimitStore.when($0.timeIntervalSince1970)).", "Es beginnt \(LimitStore.when($0.timeIntervalSince1970)) neu.") } ?? ""
        let head = confirmed
            ? t("\(agent)'s plan \(plan) has reached its limit.", "Das Abo \(plan) von \(agent) ist am Limit.")
            : t("\(agent)'s plan \(plan) seems to have reached its limit.", "Das Abo \(plan) von \(agent) scheint am Limit zu sein.")
        return head + when + " " + t("\(agent) waits until then, as set for plans at the limit (“Wait”).",
                                     "\(agent) wartet bis dahin, so wie für Abos am Limit eingestellt („Warten“).")
    }

    func offerStandIn(session: UUID, agent id: UUID, source: Plan, resets: Date?, confirmed: Bool) async {
        let status = await clientStatus()
        let ready: (Plan) -> Bool = { Self.signedIn($0, status) }
        let pick = { (agent: Agent) in
            Self.standInPlan(for: agent, extra: self.extraPlans, ready: ready, used: { self.planUsage($0.id).percent }, blocked: { self.isBlocked($0) })
        }
        guard let agent = stillAtLimit(id, session: session, source: source), settings.value.fallbackMode != .off else { return }
        guard var plan = pick(agent) else {
            let when = resets.map { " " + t("It starts over \(LimitStore.when($0.timeIntervalSince1970)).", "Es beginnt \(LimitStore.when($0.timeIntervalSince1970)) neu.") } ?? ""
            notice = t("\(agent.name)'s plan \(planName(source)) has reached its limit, and no other plan of yours is free.",
                       "Das Abo \(planName(source)) von \(agent.name) ist am Limit, und kein anderes Abo von dir ist frei.") + when
            return
        }
        // Codex keeps a model list per plan: the one taking over is looked up before its model is named.
        if plan.provider == .codex {
            await fetchCatalog(plan.account)
            guard let again = stillAtLimit(id, session: session, source: source), let next = pick(again) else { return }
            plan = next
        }
        guard let current = stillAtLimit(id, session: session, source: source), settings.value.fallbackMode != .off else { return }
        let standIn = Self.standIn(for: current, on: plan, until: resets)
        let ownPlan = Plan(provider: current.provider, account: effectiveAccount(current))
        let offer = LimitOffer(plan: plan, source: source, session: session, from: planName(source), to: planName(plan), own: planName(ownPlan),
                               model: plan.provider.label(for: standIn.model, account: plan.account), back: standIn.until,
                               usage: planUsage(plan.id).percent)
        if settings.value.fallbackMode == .auto, confirmed, plan.provider == source.provider {
            await useStandIn(current.id, offer: offer, auto: true)
        } else {
            limitOffers[current.id] = offer
            Notifier.post(title: t("\(current.name) has reached the limit", "\(current.name) ist am Limit"),
                          body: t("Go on with \(offer.to)? Answer in the chat.", "Mit \(offer.to) weitermachen? Antworte im Chat."))
        }
    }

    /// Why `offer` no longer holds, or nil. Checked on the click and again right before anything leaves the Mac:
    /// the agent, its session and its plan must be the ones the offer was made for, the plan taking over must still be
    /// registered, signed in and free, and a switch on its own needs the setting that allows it.
    func offerProblem(_ offer: LimitOffer, for id: UUID, auto: Bool, status: ClientStatus?) -> String? {
        guard let agent = agents.agent(id), agent.archived != true else {
            return t("the agent was archived or removed meanwhile.", "Der Agent wurde inzwischen archiviert oder entfernt.")
        }
        guard runningSessionID(id) == offer.session else {
            return t("its session was ended meanwhile.", "Seine Sitzung wurde inzwischen beendet.")
        }
        guard runningPlan(of: agent) == offer.source else {
            return t("its program or plan was changed meanwhile.", "Programm oder Abo wurden inzwischen geändert.")
        }
        if auto, settings.value.fallbackMode != .auto || offer.plan.provider != offer.source.provider {
            return t("switching on its own is no longer allowed.", "Selbst wechseln ist nicht mehr erlaubt.")
        }
        return planProblem(offer.plan, status: status)
    }

    /// The user said yes (or switching on its own is allowed): the agent goes on with the offered plan. `always`
    /// (the card's checkbox) allows switching on its own from now on, once this switch has worked.
    func useStandIn(_ id: UUID, offer: LimitOffer, auto: Bool = false, always: Bool = false) async {
        // The card the user answered must still be the open one; a switch on its own had none.
        if !auto { guard limitOffers[id] == offer else { return } }
        limitOffers[id] = nil
        guard !switching.contains(id) else { return }
        switching.insert(id)
        defer { switching.remove(id) }
        let name = agents.agent(id)?.name ?? t("The agent", "Der Agent")
        let failed = t("\(name) did not switch to \(offer.to): ", "\(name) wurde nicht zu \(offer.to) gewechselt: ")
        let status = await clientStatus()
        if let problem = offerProblem(offer, for: id, auto: auto, status: status) { notice = failed + problem; return }
        guard let agent = agents.agent(id) else { return }
        let standIn = Self.standIn(for: agent, on: offer.plan, until: offer.back)
        let outcome = await handOver(agent, change: { $0.standIn = standIn }, archive: false, startsAnyway: true,
                                     idle: t("\(agent.name) is still working.", "\(agent.name) arbeitet noch."),
                                     task: { Self.standInTask($0, from: offer.from, to: offer.to) },
                                     still: { [weak self] in self?.offerProblem(offer, for: id, auto: auto, status: status) })
        switch outcome {
        case .done:
            if always, offer.plan.provider == offer.source.provider { settings.value.fallback = Fallback.auto.rawValue }
            notice = t("\(offer.from) is at its limit: \(agent.name) goes on with \(offer.to).", "\(offer.from) ist am Limit: \(agent.name) macht mit \(offer.to) weiter.")
        case .busy(let problem), .failed(let problem):
            notice = failed + problem
            // The question stays, so the user can try again once the reason is gone.
            if !auto, limitOffers[id] == nil, offerProblem(offer, for: id, auto: false, status: status) == nil { limitOffers[id] = offer }
        case .cancelled(let problem):
            notice = failed + problem
        }
    }

    func declineStandIn(_ id: UUID) { limitOffers[id] = nil }

    // MARK: Coming back

    /// Agents on a stand-in whose own plan has started over go back to it. A running, idle session carries its chat
    /// over; an agent nobody is talking to starts nothing (a summary and a new session would each be a paid run): its
    /// next start is simply on its own plan again.
    func returnFromStandIns(now: Date = Date()) async {
        for agent in agents.agents where agent.standIn != nil && agent.archived != true {
            guard let standIn = agent.standIn, !switching.contains(agent.id),
                  Self.ownPlanBack(standIn, usage: planUsage(Agent.planID(agent.provider, effectiveAccount(agent))), now: now) else { continue }
            if let live = liveSession(for: agent.id) {
                guard !Self.busy(live) else { continue }
                await returnToOwnPlan(agent.id)
            } else {
                agents.update(agent.id) { $0.standIn = nil }
            }
        }
    }

    /// The own plan is usable again once its reset time has passed (or, without one, `standInDefault` after the
    /// switch), no retry is pending, and the numbers do not say it is still full. Full counts only from numbers that
    /// can know it: a window that starts over later, or a report from after the switch. A report from the moment of
    /// the limit itself without a reset time says nothing about now.
    nonisolated static func ownPlanBack(_ standIn: Agent.StandIn, usage: PlanUsage, now: Date) -> Bool {
        let back = standIn.until ?? standIn.since.addingTimeInterval(standInDefault)
        guard back <= now, (standIn.retry ?? .distantPast) <= now else { return false }
        guard let percent = usage.percent, percent >= fullAt else { return true }
        let later = usage.resets.map { $0 > now } ?? false
        let fresh = usage.stamp.map { $0 > standIn.since } ?? false
        return !later && !fresh
    }

    /// Back to the agent's own plan, with the conversation carried over. Without a conversation there is nothing to
    /// carry: the stand-in simply ends, and an idle session on it ends too, so the plan stored and the plan really in
    /// use agree. `asked`: the user pressed "Back now" and hears why it did not work.
    func returnToOwnPlan(_ id: UUID, asked: Bool = false) async {
        guard let agent = agents.agent(id), agent.standIn != nil, !switching.contains(id) else { return }
        switching.insert(id)
        defer { switching.remove(id) }
        let own = planName(Plan(provider: agent.provider, account: effectiveAccount(agent)))
        let idle = t("\(agent.name) is still working.", "\(agent.name) arbeitet noch.")
        let outcome: HandoverOutcome
        if latestConversation(of: agent) == nil {
            if let live = liveSession(for: id), Self.busy(live) {
                outcome = .busy(idle)
            } else {
                if let live = liveSession(for: id) { close(live, keepWaiting: true) }
                agents.update(id) { $0.standIn = nil }
                outcome = .done
            }
        } else {
            outcome = await handOver(agent, change: { $0.standIn = nil }, archive: false, idle: idle, task: { Self.returnTask($0, to: own) })
        }
        guard let problem = outcome.problem else {
            notice = t("\(own) is free again: \(agent.name) is back on it.", "\(own) ist wieder frei: \(agent.name) arbeitet wieder damit.")
            return
        }
        // The own plan's reset time stays as it was; only the next try waits.
        agents.update(id) { $0.standIn?.retry = Date().addingTimeInterval(Self.returnRetry) }
        if asked { notice = t("\(agent.name) could not go back to \(own): ", "\(agent.name) konnte nicht zu \(own) zurück: ") + problem }
    }

    /// The user removed a plan: no question offers it any more (AgentStore.releaseAccount moves the agents off it).
    func planRemoved(_ account: String, provider: Provider) {
        let plan = Plan(provider: provider, account: account)
        limitOffers = limitOffers.filter { $0.value.plan != plan && $0.value.source != plan }
        blockedPlans[plan.id] = nil
    }

    nonisolated static func standInTask(_ summary: String, from: String, to: String) -> String {
        compactMark + "\n" + summary + "\n\nThe plan \(from) reached its usage limit, so this conversation continues on \(to) in a "
            + "fresh session; the full earlier conversation is no longer in your context. Carry on with the open task from "
            + "the summary right away, where the conversation stopped. If nothing was open, reply with one short sentence "
            + "that you have the summary and wait for my next message."
    }

    nonisolated static func returnTask(_ summary: String, to own: String) -> String {
        compactMark + "\n" + summary + "\n\nYour own plan \(own) is free again, so this conversation is back on it in a fresh "
            + "session. Reply with one short sentence that you have the summary, then wait for my next message."
    }
}
