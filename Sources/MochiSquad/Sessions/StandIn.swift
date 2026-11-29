import Foundation

/// An agent's plan reached its limit: it can go on with another plan of the user's (a stand-in) until its own one
/// starts over, and then comes back. The agent's own settings never change; `Agent.standIn` only says which plan its
/// sessions start with meanwhile (`Agent.running`). Both switches carry the conversation over as a summary that the
/// plan taking over writes (`SessionManager.handOver`), and the chat goes on below the earlier one.
///
/// What happens is the user's choice (`AppSettings.fallback`): ask each time (the default), switch on its own, or wait.

/// The question shown in the agent's chat while the user decides.
struct LimitOffer: Equatable {
    let plan: SessionManager.Plan
    /// Plan names for the text: "Claude", "ChatGPT · Work".
    let from: String, to: String
    let resets: Date?
}

extension SessionManager {
    /// A plan: a program and one of its extra plans (nil: the regular sign-in).
    struct Plan: Hashable {
        let provider: Provider
        let account: String?
        var id: String { Agent.planID(provider, account) }
    }

    /// A plan counts as full from here on; the usage numbers are only as fresh as the last answer.
    nonisolated static let fullAt: Double = 95
    /// Without a reset time from the client, the agent tries its own plan again after this long.
    nonisolated static let standInDefault: TimeInterval = 5 * 3600

    /// The plan an agent at its limit goes on with: another plan of the same program first (the same models), then
    /// the other program's. Only plans that are signed in and not full; never the plan it is on now, nor its own while
    /// that one is still at its limit.
    nonisolated static func standInPlan(for agent: Agent, extra: [Provider: [String]], ready: (Plan) -> Bool,
                                        used: (Plan) -> Double) -> Plan? {
        let now = agent.running
        let own = Plan(provider: agent.provider, account: agent.account)
        let current = Plan(provider: now.provider, account: now.account)
        let order = [now.provider, now.provider == .claude ? .codex : .claude]
        let candidates = order.flatMap { provider in [Plan(provider: provider, account: nil)] + (extra[provider] ?? []).map { Plan(provider: provider, account: $0) } }
        return candidates.first { plan in
            plan != current && !(agent.standIn != nil && plan == own) && ready(plan) && used(plan) < fullAt
        }
    }

    /// What the agent runs with on `plan`: on its own program it keeps model and reasoning, on the other one it takes
    /// that program's standard model.
    nonisolated static func standIn(for agent: Agent, on plan: Plan, until: Date?, now: Date = Date()) -> Agent.StandIn {
        if plan.provider == agent.provider {
            return Agent.StandIn(provider: plan.provider, model: agent.model, effort: agent.effort, account: plan.account, since: now, until: until)
        }
        let model = plan.provider.defaultModel(account: plan.account)
        let efforts = plan.provider.efforts(for: model, account: plan.account)
        return Agent.StandIn(provider: plan.provider, model: model, effort: efforts.contains("medium") ? "medium" : "",
                             account: plan.account, since: now, until: until)
    }

    /// "Claude", "ChatGPT", or with an extra plan's name: "ChatGPT · Work".
    func planName(_ plan: Plan) -> String {
        let base = plan.provider == .claude ? "Claude" : "ChatGPT"
        guard let account = plan.account, let name = settings.accounts(for: plan.provider).first(where: { $0.id == account })?.name else { return base }
        return base + " · " + name
    }

    /// A session's client said its plan is at the limit.
    func limitReached(_ session: AgentSession) {
        guard sessions.contains(where: { $0.id == session.id }), let agent = agents.agent(session.agentID),
              !switching.contains(agent.id), limitOffers[agent.id] == nil else { return }
        let running = agent.running
        let from = Plan(provider: running.provider, account: effectiveAccount(running))
        let resets = planUsage(from.id).resets
        let mode = settings.value.fallbackMode
        Task {
            let extra = Dictionary(uniqueKeysWithValues: Provider.allCases.map { ($0, settings.accounts(for: $0).map(\.id)) })
            let status = await clientStatus()
            let ready: (Plan) -> Bool = { plan in
                guard let status else { return false }
                return plan.account.map { status.accounts?[$0] == true } ?? status.entry(plan.provider).loggedIn
            }
            guard let current = agents.agent(agent.id), current.running.provider == running.provider,
                  current.running.account == running.account else { return }
            let plan = Self.standInPlan(for: current, extra: extra, ready: ready, used: { self.planUsage($0.id).percent })
            let when = resets.map { " " + t("It starts over \(LimitStore.when($0.timeIntervalSince1970)).", "Es beginnt \(LimitStore.when($0.timeIntervalSince1970)) neu.") } ?? ""
            guard let plan, mode != .off else {
                if mode != .off {
                    notice = t("\(current.name)'s plan \(planName(from)) has reached its limit, and no other plan of yours is free.",
                               "Das Abo \(planName(from)) von \(current.name) ist am Limit, und kein anderes Abo von dir ist frei.") + when
                }
                return
            }
            let offer = LimitOffer(plan: plan, from: planName(from), to: planName(plan), resets: resets)
            if mode == .auto {
                await useStandIn(current.id, offer: offer)
            } else {
                limitOffers[current.id] = offer
                Notifier.post(title: t("\(current.name) has reached the limit", "\(current.name) ist am Limit"),
                              body: t("Go on with \(offer.to)? Answer in the chat.", "Mit \(offer.to) weitermachen? Antworte im Chat."))
            }
        }
    }

    /// The user said yes (or switching on its own is set): the agent goes on with the offered plan.
    func useStandIn(_ id: UUID, offer: LimitOffer) async {
        limitOffers[id] = nil
        guard let agent = agents.agent(id), !switching.contains(id) else { return }
        switching.insert(id)
        defer { switching.remove(id) }
        let standIn = Self.standIn(for: agent, on: offer.plan, until: offer.resets)
        let problem = await handOver(agent, change: { $0.standIn = standIn }, archive: false,
                                     idle: t("\(agent.name) is still working.", "\(agent.name) arbeitet noch."),
                                     task: { Self.standInTask($0, from: offer.from, to: offer.to) })
        notice = problem.map { t("\(agent.name) could not switch to \(offer.to): ", "\(agent.name) konnte nicht zu \(offer.to) wechseln: ") + $0 }
            ?? t("\(offer.from) is at its limit: \(agent.name) goes on with \(offer.to).", "\(offer.from) ist am Limit: \(agent.name) macht mit \(offer.to) weiter.")
    }

    func declineStandIn(_ id: UUID) { limitOffers[id] = nil }

    /// Agents on a stand-in whose own plan has started over go back to it, once they are idle. A failed return is
    /// tried again later.
    func returnFromStandIns(now: Date = Date()) async {
        for agent in agents.agents where agent.standIn != nil && agent.archived != true {
            guard let standIn = agent.standIn, Self.ownPlanBack(standIn, usage: planUsage(Agent.planID(agent.provider, agent.account)).percent, now: now),
                  !switching.contains(agent.id), liveSession(for: agent.id)?.working != true else { continue }
            await returnToOwnPlan(agent.id)
        }
    }

    /// The own plan is usable again once its reset time has passed (or, without one, after `standInDefault`) and
    /// the numbers do not say it is still full.
    nonisolated static func ownPlanBack(_ standIn: Agent.StandIn, usage: Double, now: Date) -> Bool {
        let back = standIn.until ?? standIn.since.addingTimeInterval(standInDefault)
        return back <= now && usage < fullAt
    }

    /// Back to the agent's own plan, with the conversation carried over. Without a conversation there is nothing to
    /// carry: the stand-in simply ends.
    func returnToOwnPlan(_ id: UUID) async {
        guard let agent = agents.agent(id), agent.standIn != nil, !switching.contains(id) else { return }
        switching.insert(id)
        defer { switching.remove(id) }
        let own = planName(Plan(provider: agent.provider, account: effectiveAccount(agent)))
        guard latestConversation(of: agent) != nil else {
            agents.update(id) { $0.standIn = nil }
            return
        }
        let problem = await handOver(agent, change: { $0.standIn = nil }, archive: false,
                                     idle: t("\(agent.name) is still working.", "\(agent.name) arbeitet noch."),
                                     task: { Self.returnTask($0, to: own) })
        if problem != nil {
            // Tried again in half an hour, not every minute.
            agents.update(id) { $0.standIn?.until = Date().addingTimeInterval(1800) }
        } else {
            notice = t("\(own) is free again: \(agent.name) is back on it.", "\(own) ist wieder frei: \(agent.name) arbeitet wieder damit.")
        }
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
