import SwiftUI

/// Create a new agent, step by step: one question per page, Return moves on.
struct AgentWizard: View {
    @State var agent: Agent
    let save: (Agent) -> Void
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var agents: AgentStore
    @State private var step = Step.name
    /// Fetching the Codex model list of the chosen plan did not work.
    @State private var fetchFailed = false
    @FocusState private var focus: Step?

    private enum Step: Int, CaseIterable { case name, job, tasks, manner, engine, rights }
    private static let names = ["Mira", "Otto", "Juna", "Finn", "Lia", "Nico", "Ida", "Theo", "Emil", "Nora"]

    /// It only moves on once the page's question is answered.
    private var canContinue: Bool {
        func filled(_ text: String) -> Bool { !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        switch step {
        case .name: return filled(agent.name) && !nameTaken
        case .job: return filled(agent.job)
        case .tasks: return filled(agent.instructions)
        case .manner: return filled(agent.persona)
        // If Codex does not know its models yet (fresh install), it goes on with Codex's own default.
        case .engine: return !agent.model.isEmpty || agent.models.isEmpty
        case .rights: return true
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            MochiAvatar(key: agent.avatar, size: 84).padding(.top, 26)
            Group {
                switch step {
                case .name: name
                case .job: job
                case .tasks: tasks
                case .manner: manner
                case .engine: engine
                case .rights: rights
                }
            }.padding(.horizontal, 34).padding(.top, 16).frame(height: 268, alignment: .top)
            HStack(spacing: 6) {
                ForEach(Step.allCases, id: \.self) { item in
                    Capsule().fill(item == step ? Desk.text : Desk.edge).frame(width: item == step ? 18 : 6, height: 6)
                }
            }.padding(.bottom, 14).accessibilityHidden(true)
            Rectangle().fill(Desk.rule).frame(height: 1)
            HStack(spacing: 10) {
                Button(t("Cancel", "Abbrechen")) { dismiss() }.buttonStyle(.pill).keyboardShortcut(.cancelAction)
                Spacer()
                if step != .name { Button(t("Back", "Zurück")) { go(-1) }.buttonStyle(.pill) }
                Button(step == .rights ? t("Create agent", "Agent anlegen") : t("Continue", "Weiter")) { step == .rights ? finish() : go(1) }
                    .buttonStyle(.primaryPill).keyboardShortcut(.defaultAction).disabled(!canContinue).opacity(canContinue ? 1 : 0.5)
            }.padding(.horizontal, 22).padding(.vertical, 16)
        }
        .frame(width: 520)
        // Codex signed in but never run: its model list is fetched first, then the first model is offered.
        .task(id: agent.provider.rawValue + (agent.account ?? "")) {
            fetchFailed = false
            guard agent.provider == .codex, CodexCatalog.missing(account: agent.account) else { return }
            let fetched = await CodexCatalog.fetchIfMissing(account: agent.account)
            fetchFailed = !fetched
            if fetched, agent.model.isEmpty || !agent.models.contains(agent.model) {
                agent.model = agent.provider.defaultModel(account: agent.account)
            }
        }
        .onAppear {
            // A suggestion that is still free in the project.
            if agent.name.isEmpty { agent.name = Self.names.filter { !taken.contains($0.lowercased()) }.randomElement() ?? "" }
            focus = .name
        }
    }

    // MARK: Steps

    private var name: some View {
        VStack(spacing: 14) {
            question(t("What should the new agent be called?", "Wie soll der neue Agent heißen?"),
                     t("A permanent agent keeps its name and its own chat. Your Mochi stays as it is.",
                       "Ein fester Agent behält seinen Namen und seinen eigenen Chat. Dein Mochi bleibt, wie er ist."))
            TextField("Name", text: $agent.name).textFieldStyle(.plain).font(.system(size: 15)).multilineTextAlignment(.center)
                .focused($focus, equals: .name).padding(.horizontal, 14).frame(width: 240, height: 40).field(12)
            if nameTaken {
                Text(Self.nameText(agents.nameIssue(agent.name, by: agent)))
                    .font(.system(size: 12.5)).foregroundStyle(Desk.warning).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            }
            Button { agent.avatar = MochiLook.random().key } label: { Label(t("Shuffle look", "Aussehen würfeln"), systemImage: "dice") }.buttonStyle(.pill)
        }
    }

    private var job: some View {
        VStack(spacing: 14) {
            question(t("What is \(shownName)'s job title?", "Wie ist \(shownName)s Jobbezeichnung?"),
                     t("Type your own or take a suggestion.", "Tipp eine eigene ein oder nimm einen Vorschlag."))
            TextField(Self.jobPlaceholder, text: $agent.job).textFieldStyle(.plain).font(.system(size: 15))
                .multilineTextAlignment(.center).focused($focus, equals: .job).padding(.horizontal, 14).frame(width: 320, height: 40).field(12)
            HStack(spacing: 6) {
                ForEach(AgentTemplate.all) { template in
                    Button {
                        // A suggestion brings fitting tasks and rights along; both can be changed in the next steps.
                        agent.job = template.job; agent.instructions = template.instructions; agent.canEdit = template.canEdit
                    } label: { Label(template.job, systemImage: template.symbol) }.buttonStyle(.pill)
                }
            }
        }
    }

    private var tasks: some View {
        VStack(spacing: 14) {
            question(t("What is \(shownName)'s task?", "Was ist \(shownName)s Aufgabe?"),
                     t("Recurring tasks are set up later as routines.", "Wiederkehrende Aufgaben legst du später als Routinen fest."))
            TextEditor(text: $agent.instructions).font(.system(size: 14)).scrollContentBackground(.hidden).focused($focus, equals: .tasks)
                .padding(.horizontal, 9).padding(.vertical, 8).frame(height: 130).field(10)
        }
    }

    private var manner: some View {
        VStack(spacing: 14) {
            question(t("How should \(shownName) behave?", "Wie soll \(shownName) sich verhalten?"),
                     t("A few keywords on tone and way of working are enough.", "Ein paar Stichworte zu Ton und Arbeitsweise genügen."))
            TextField(t("e.g. thorough and sceptical, dry humour", "z. B. gründlich und skeptisch, trockener Humor"), text: $agent.persona).textFieldStyle(.plain).font(.system(size: 15))
                .multilineTextAlignment(.center).focused($focus, equals: .manner).padding(.horizontal, 14).frame(width: 360, height: 40).field(12)
        }
    }

    private var engine: some View {
        VStack(spacing: 16) {
            question(t("Which provider and model should \(shownName) use?", "Welchen Anbieter und welches Modell soll \(shownName) haben?"),
                     t("Both run on your existing subscription. You can change this at any time.", "Beide laufen über dein bestehendes Abo. Du kannst das jederzeit ändern."))
            PillPicker(selection: Binding(get: { agent.provider }, set: { agent.provider = $0; agent.model = ""; agent.effort = ""; agent.account = nil }),
                       options: Provider.allCases.map { ($0, $0.brand) })
            HStack(spacing: 8) {
                PillMenu(title: agent.model.isEmpty ? t("Choose a model", "Modell wählen") : agent.modelLabel,
                         options: agent.models.map { ($0, agent.provider.label(for: $0, account: agent.account)) }, current: agent.model) { model in
                    agent.model = model
                    if !agent.efforts.contains(agent.effort) { agent.effort = "" }
                }
                if !agent.efforts.isEmpty {
                    PillMenu(title: agent.effort.isEmpty ? Self.autoEffort : t("Reasoning depth: \(agent.effort)", "Denktiefe: \(agent.effort)"),
                             options: [("", Self.autoEffort)] + agent.efforts.map { ($0, $0) }, current: agent.effort) { agent.effort = $0 }
                }
            }
            if let hint = Self.modelHint(agent, fetchFailed: fetchFailed) {
                Text(hint).font(.system(size: 12)).foregroundStyle(Desk.dim).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            }
            if !settings.accounts(for: agent.provider).isEmpty {
                HStack(spacing: 8) {
                    Text(Account.kind(agent.provider)).font(.system(size: 13)).foregroundStyle(Desk.dim)
                    PillMenu(title: settings.accounts(for: agent.provider).first { $0.id == agent.account }?.name ?? Self.mainPlan,
                             options: [("", Self.mainPlan)] + settings.accounts(for: agent.provider).map { ($0.id, $0.name) }, current: agent.account ?? "") { id in
                        agent.account = id.isEmpty ? nil : id
                        agent.model = ""
                    }
                }
            }
            // The hint is there only while it is needed.
            Text(agent.model.isEmpty ? t("Choose a model. The reasoning depth can stay on automatic.", "Wähle ein Modell. Die Denktiefe kann auf automatisch bleiben.")
                                     : t("Fable is the most capable, Opus a strong all-rounder, Sonnet and Haiku are faster and use less of your plan.",
                                         "Fable ist am stärksten, Opus ein starker Allrounder, Sonnet und Haiku sind schneller und verbrauchen weniger von deinem Abo."))
                .font(.system(size: 12.5)).foregroundStyle(Desk.dim).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                .opacity(agent.provider == .codex && !agent.model.isEmpty ? 0 : 1)
        }
    }

    private var rights: some View {
        VStack(spacing: 16) {
            question(t("What may \(shownName) do?", "Was darf \(shownName)?"), t("You can change this at any time later.", "Das kannst du später jederzeit umstellen."))
            PillPicker(selection: $agent.access, options: Agent.Access.allCases.map { ($0, $0.title) })
            Text((agent.access == .edit ? t("Recommended. ", "Empfohlen. ") : "") + agent.access.note).font(.system(size: 12.5)).foregroundStyle(agent.access == .full ? Desk.warning : Desk.dim)
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            Toggle(Self.computerUseLabel(agent.provider),
                   isOn: Binding(get: { agent.computerUse == true }, set: { agent.computerUse = $0 ? true : nil }))
                .toggleStyle(.checkbox).font(.system(size: 13))
        }
    }

    // MARK: Helpers

    /// Names of the other agents in the project, lowercased (for the name suggestion).
    private var taken: Set<String> {
        Set(agents.agents(in: URL(fileURLWithPath: agent.project)).filter { $0.id != agent.id }.map { $0.name.lowercased() })
    }
    private var nameTaken: Bool { agents.nameTaken(agent.name, by: agent) }

    private var shownName: String {
        let trimmed = agent.name.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? t("your agent", "dein Agent") : trimmed
    }

    /// One sentence under the model choice when the list is not the plan's own: still the main plan's while the
    /// plan's list is missing, or the fetch failed. Nil when there is nothing to say.
    static func modelHint(_ agent: Agent, fetchFailed: Bool) -> String? {
        guard agent.provider == .codex else { return nil }
        if fetchFailed {
            return t("The model list of this plan could not be loaded. Open the dialog again later, or start Codex once with this plan.",
                     "Die Modellliste dieses Abos ließ sich nicht laden. Öffne den Dialog später noch einmal oder starte Codex einmal mit diesem Abo.")
        }
        if CodexCatalog.provisional(account: agent.account) {
            return t("Models of the main plan, until the list of this plan is there.", "Modelle des Hauptabos, bis die Liste dieses Abos da ist.")
        }
        return nil
    }

    // Texts shared with the editor.
    static var nameTakenText: String {
        t("This name does not work here: it exists already as an agent or group, or is too close to another name. In the squad chat it would be unclear who is meant.",
          "Dieser Name geht hier nicht: Es gibt ihn schon als Agent oder Gruppe, oder er ähnelt einem anderen Namen zu sehr. Im Squad-Chat wäre unklar, wer gemeint ist.")
    }
    /// The reason a name does not work, said as it is.
    static func nameText(_ issue: AgentStore.NameIssue?) -> String {
        switch issue {
        case .tooLong: return t("This name is too long: at most 40 characters.", "Dieser Name ist zu lang: höchstens 40 Zeichen.")
        case .characters: return t("This name contains a character the squad chat reads as structure (@, colon, line break or a control character).",
                                   "Dieser Name enthält ein Zeichen, das der Squad-Chat als Struktur liest (@, Doppelpunkt, Zeilenumbruch oder ein Steuerzeichen).")
        case .everyone: return t("This name calls everyone (like “all”), so it cannot name one agent.", "Dieser Name ruft alle (wie „alle“) und kann darum keinen einzelnen Agenten bezeichnen.")
        case .taken, nil: return nameTakenText
        }
    }
    static var jobPlaceholder: String { t("e.g. researcher, developer, editor", "z. B. Researcherin, Entwickler, Lektor") }
    static var autoEffort: String { t("Reasoning depth: automatic", "Denktiefe automatisch") }
    static var mainPlan: String { t("Main plan", "Haupt-Abo") }
    static func computerUseLabel(_ provider: Provider) -> String {
        t("May operate the computer (screen, apps and browser)", "Darf den Computer bedienen (Bildschirm, Programme und Browser)")
    }

    private func go(_ delta: Int) {
        guard delta < 0 || canContinue, let next = Step(rawValue: step.rawValue + delta) else { return }
        step = next
        focus = next
    }

    private func finish() {
        agent.name = agent.name.trimmingCharacters(in: .whitespaces)
        save(agent)
        dismiss()
    }

    private func question(_ title: String, _ hint: String) -> some View {
        VStack(spacing: 6) {
            Text(title).font(.system(size: 19, weight: .semibold)).multilineTextAlignment(.center)
            Text(hint).font(.system(size: 13)).foregroundStyle(Desk.dim).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
        }
    }
}
