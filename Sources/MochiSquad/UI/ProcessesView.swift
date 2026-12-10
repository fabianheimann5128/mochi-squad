import SwiftUI

/// What every Mochi is doing right now, across all squads: who waits for you first, then who works, then the rest.
/// Each row says in plain words what the agent is doing at this moment and what it was asked to do.
struct ProcessesView: View {
    let project: URL
    /// Leaves the view for the chat that was open before.
    let back: () -> Void
    let open: (AgentSession) -> Void
    @EnvironmentObject private var agents: AgentStore
    @EnvironmentObject private var manager: SessionManager
    @EnvironmentObject private var routines: RoutineStore
    /// Routine runs going right now (macOS starts them even when the app is closed), read every two seconds.
    @SwiftUI.State private var running = [Routine]()
    /// Runs the user stopped that have not ended yet.
    @SwiftUI.State private var stopping = Set<String>()

    enum State: Int { case waiting, working, ready, ended }

    static func state(of session: AgentSession) -> State {
        if !session.isRunning { return .ended }
        if session.prompt != nil || session.needsLogin { return .waiting }
        return session.working ? .working : .ready
    }

    var body: some View {
        // A page of its own, with the same header as the marketplace, the memory and the settings.
        VStack(spacing: 0) {
            PageHeader(symbol: "waveform.path.ecg", title: t("Running tasks", "Laufende Aufgaben"), close: back,
                       closeHelp: t("Back to the chat", "Zurück zum Chat")) {
                let working = manager.sessions.filter { Self.state(of: $0) == .working }.count + running.count
                if working > 0 {
                    Text(t("\(working) working", "\(working) arbeiten")).font(.system(size: 13)).foregroundStyle(Desk.dim)
                }
            }
            Rectangle().fill(Desk.rule).frame(height: 1)
            list
        }.background(Desk.canvas)
        .task {
            while !Task.isCancelled {
                running = routines.runningNow()
                stopping.formIntersection(running.map(\.id))
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    private var list: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                if manager.sessions.isEmpty, running.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "moon.zzz").font(.system(size: 34, weight: .light)).foregroundStyle(Desk.dim)
                        Text(t("Everyone is free right now", "Gerade sind alle frei")).font(.system(size: 17, weight: .semibold))
                        Text(t("As soon as your Mochi or a helper works on something, you see it here.", "Sobald dein Mochi oder ein Helfer an etwas arbeitet, siehst du es hier."))
                            .font(.system(size: 13.5)).foregroundStyle(Desk.dim)
                    }.frame(maxWidth: .infinity).padding(.vertical, 70)
                }
                ForEach(running) { routine in
                    RoutineRow(routine: routine, agent: agents.agent(routine.agentID), stopping: stopping.contains(routine.id)) {
                        if routines.stopRun(routine) { stopping.insert(routine.id) }
                    }
                }
                ForEach(manager.sessions.sorted { a, b in
                    let (x, y) = (Self.state(of: a).rawValue, Self.state(of: b).rawValue)
                    return x == y ? a.started > b.started : x < y
                }) { session in
                    if let agent = agents.agent(session.agentID) {
                        Row(agent: agent, session: session, otherSquad: session.project == project ? nil : session.project.lastPathComponent,
                            open: { open(session) }, stop: { manager.close(session) })
                    }
                }
            }.frame(maxWidth: 860, alignment: .leading).padding(.horizontal, 24).padding(.top, 24).padding(.bottom, 28).frame(maxWidth: .infinity)
        }
    }

    /// A routine at work: what it was asked to do, and a way to stop this run (the routine itself stays as it is).
    private struct RoutineRow: View {
        let routine: Routine
        let agent: Agent?
        let stopping: Bool
        let stop: () -> Void

        var body: some View {
            HStack(alignment: .center, spacing: 14) {
                MochiAvatar(key: agent?.avatar ?? "", size: 44, working: !stopping)
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 8) {
                        Text(routine.shortTitle).font(.system(size: 15, weight: .semibold)).lineLimit(1)
                        Text(t("Routine", "Routine") + " · " + (agent?.name ?? routine.agent.name)).font(.system(size: 13)).foregroundStyle(Desk.dim).lineLimit(1)
                        Text(stopping ? t("stopping …", "wird angehalten …") : t("working", "arbeitet"))
                            .font(.system(size: 11.5, weight: .medium)).foregroundStyle(stopping ? Desk.faint : Desk.success)
                            .padding(.horizontal, 8).frame(height: 20).background((stopping ? Desk.faint : Desk.success).opacity(0.12), in: Capsule())
                    }
                    Text(routine.summary).font(.system(size: 13.5)).foregroundStyle(Desk.dim).lineLimit(1)
                }
                Spacer(minLength: 10)
                Button(action: stop) { Image(systemName: "stop.fill") }.buttonStyle(.pill).disabled(stopping)
                    .help(t("Stop this run", "Diesen Lauf anhalten"))
                    .accessibilityLabel(t("Stop this run", "Diesen Lauf anhalten"))
            }
            .padding(16)
            .background(Desk.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private struct Row: View {
        let agent: Agent
        @ObservedObject var session: AgentSession
        let otherSquad: String?
        let open: () -> Void
        let stop: () -> Void
        @SwiftUI.State private var hovered = false
        /// The latest step from the history, read every two seconds off the main thread.
        @SwiftUI.State private var step: String?

        var body: some View {
            let state = ProcessesView.state(of: session)
            HStack(alignment: .top, spacing: 14) {
                MochiAvatar(key: agent.avatar, size: 44, working: state == .working)
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 8) {
                        Text(agent.name).font(.system(size: 15, weight: .semibold)).lineLimit(1)
                        Text(agent.jobTitle).font(.system(size: 13)).foregroundStyle(Desk.dim).lineLimit(1)
                        if let otherSquad {
                            Text(otherSquad).font(.system(size: 11.5, weight: .medium)).foregroundStyle(Desk.dim)
                                .padding(.horizontal, 7).frame(height: 18).background(Desk.pillSelected.opacity(0.6), in: Capsule())
                        }
                        chip(state)
                    }
                    // What it does at this very moment, read live from its history.
                    Text(now(state)).font(.system(size: 13.5)).foregroundStyle(state == .waiting ? Desk.warning : Desk.text)
                        .lineLimit(1)
                    if !session.task.isEmpty, !RelayedMessage.isTeam(session.task), !session.task.hasPrefix(RelayedMessage.appPrefix),
                       RelayedMessage.handoverNote(session.task) == nil {
                        Text(t("Task: ", "Auftrag: ") + session.task.replacingOccurrences(of: "\n", with: " "))
                            .font(.system(size: 12)).foregroundStyle(Desk.faint).lineLimit(1)
                    }
                }
                Spacer(minLength: 10)
                VStack(alignment: .trailing, spacing: 8) {
                    TimelineView(.periodic(from: session.started, by: 1)) { moment in
                        Text(session.isRunning ? clock(moment.date.timeIntervalSince(session.started)) : session.status)
                            .font(.system(size: 13).monospacedDigit()).foregroundStyle(Desk.dim)
                    }
                    HStack(spacing: 6) {
                        Button(state == .waiting ? t("Answer", "Antworten") : t("Open chat", "Chat öffnen"), action: open)
                            .buttonStyle(state == .waiting ? .primaryPill : .pill)
                        Button(action: stop) { Image(systemName: session.isRunning ? "stop.fill" : "xmark") }.buttonStyle(.pill)
                            .help(session.isRunning ? t("Stop \(agent.name)", "\(agent.name) anhalten") : t("Remove from the list", "Aus der Liste nehmen"))
                            .accessibilityLabel(session.isRunning ? t("Stop \(agent.name)", "\(agent.name) anhalten") : t("Remove from the list", "Aus der Liste nehmen"))
                    }
                }
            }
            .padding(16)
            .background(Desk.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(state == .waiting ? Desk.warning.opacity(0.4) : hovered ? Desk.edge : .clear)
            }
            .onHover { hovered = $0 }
            .opacity(state == .ended ? 0.7 : 1)
            .task(id: session.id) {
                while !Task.isCancelled {
                    let path = session.usage.historyPath
                    step = await Task.detached(priority: .utility) { Activity.describe(historyPath: path) }.value
                    try? await Task.sleep(for: .seconds(2))
                }
            }
        }

        private func now(_ state: ProcessesView.State) -> String {
            switch state {
            case .waiting:
                return session.needsLogin ? t("Waits for your sign-in", "Wartet auf deine Anmeldung")
                    : t("Waits for your answer to a question", "Wartet auf deine Antwort auf eine Frage")
            case .ended: return t("Finished", "Fertig")
            case .ready, .working:
                if state == .ready { return step.map { t("Last: ", "Zuletzt: ") + $0 } ?? t("Ready for the next task", "Bereit für den nächsten Auftrag") }
                return step ?? t("Getting started …", "Legt los …")
            }
        }

        private func chip(_ state: ProcessesView.State) -> some View {
            let (title, color): (String, Color) = {
                switch state {
                case .waiting: return (t("waits for you", "wartet auf dich"), Desk.warning)
                case .working: return (t("working", "arbeitet"), Desk.success)
                case .ready: return (t("ready", "bereit"), Desk.dim)
                case .ended: return (t("ended", "beendet"), Desk.faint)
                }
            }()
            return HStack(spacing: 5) {
                Circle().fill(color).frame(width: 6, height: 6)
                Text(title).font(.system(size: 11.5, weight: .medium)).foregroundStyle(color)
            }
            .padding(.horizontal, 8).frame(height: 20).background(color.opacity(0.12), in: Capsule())
        }
    }
}

/// View, sign in to and add the clients' connectors (MCP servers).
struct ConnectorsView: View {
    let project: URL
    @Environment(\.dismiss) private var dismiss
    @State private var provider = Provider.claude
    @State private var rows = [Row]()
    @State private var name = ""
    @State private var address = ""
    @State private var notice = ""
    @State private var busy = false
    @State private var adding = false

    /// "claude.ai Supabase" → "Supabase", from claude.ai: the prefix only says where it was set up.
    static func display(_ name: String) -> (name: String, source: String?) {
        let prefix = "claude.ai "
        if name.hasPrefix(prefix), name.count > prefix.count { return (String(name.dropFirst(prefix.count)), t("from claude.ai", "aus claude.ai")) }
        return (name, nil)
    }

    struct Row: Decodable {
        let name, state: String
        var label: String {
            switch state {
            case "ok": return t("connected", "verbunden")
            case "login": return t("sign-in needed", "Anmeldung nötig")
            case "off": return t("switched off", "abgeschaltet")
            case "unknown": return t("status unknown", "Status unbekannt")
            default: return t("not reachable", "nicht erreichbar")
            }
        }
        var color: SwiftUI.Color { state == "ok" ? Desk.success : state == "off" || state == "unknown" ? Desk.faint : Desk.warning }
    }
    private struct Result: Decodable { let rows: [Row]?; let message, error: String? }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(t("Connected services", "Verbundene Dienste")).font(.system(size: 22, weight: .semibold))
                Spacer()
                Button(t("Done", "Fertig")) { dismiss() }.buttonStyle(.primaryPill).keyboardShortcut(.cancelAction)
            }
            .padding(.bottom, -2)
            Text(t("Connected services link your Mochi and its helpers to other services, for example Google Drive, Notion or your database.",
                   "Verbundene Dienste geben deinem Mochi und seinen Helfern Zugang zu anderen Angeboten, zum Beispiel Google Drive, Notion oder deiner Datenbank."))
                .explanation()
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "hand.raised").font(.system(size: 11)).foregroundStyle(Desk.faint).padding(.top, 2)
                Text(provider == .claude
                     ? t("Claude agents ask you before they use one.", "Claude-Agenten fragen dich, bevor sie einen nutzen.")
                     : t("Codex agents use them only with full access.", "Codex-Agenten nutzen sie nur mit Vollzugriff."))
                    .font(.system(size: 12)).foregroundStyle(Desk.faint).fixedSize(horizontal: false, vertical: true)
            }.padding(.bottom, 6)
            PillPicker(selection: $provider, options: Provider.allCases.map { ($0, $0.title) }).disabled(busy)
            ScrollView {
                VStack(spacing: 6) {
                    ForEach(rows, id: \.name) { row in
                        let shown = Self.display(row.name)
                        HStack(spacing: 12) {
                            BrandLogo(name: shown.name) {
                                Text(String(shown.name.prefix(1)).uppercased()).font(.system(size: 14, weight: .semibold)).foregroundStyle(Desk.text)
                                    .frame(width: 32, height: 32).background(Desk.selected, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                // Two lines and the whole name on hover: long names with different ends stay apart.
                                Text(shown.name).font(.system(size: 13.5, weight: .medium)).lineLimit(2).truncationMode(.middle)
                                    .fixedSize(horizontal: false, vertical: true).help(row.name)
                                HStack(spacing: 5) {
                                    Circle().fill(row.color).frame(width: 6, height: 6)
                                    Text(row.label).font(.system(size: 12)).foregroundStyle(Desk.dim)
                                    if let source = shown.source { Text("· " + source).font(.system(size: 12)).foregroundStyle(Desk.faint) }
                                }
                            }
                            Spacer()
                            if row.state == "login" { Button(t("Sign in", "Anmelden")) { Task { await perform("login", [row.name]) } }.buttonStyle(.pill).disabled(busy) }
                        }.padding(.horizontal, 10).padding(.vertical, 8).frame(minHeight: 52).background(Desk.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    if rows.isEmpty {
                        if busy { ProgressView().controlSize(.small).padding(.top, 40) }
                        else { Text(t("No services connected yet.", "Noch keine Dienste verbunden.")).font(.system(size: 12.5)).foregroundStyle(Desk.dim).padding(.vertical, 12) }
                    }
                }.frame(maxWidth: .infinity).padding(.bottom, 4)
            }.frame(height: 300)
            DisclosureGroup(isExpanded: $adding) {
                HStack(spacing: 8) {
                    TextField("Name", text: $name).textFieldStyle(.plain).padding(.horizontal, 12).frame(width: 130, height: 32).field(8)
                    TextField(t("Address (https://…)", "Adresse (https://…)"), text: $address).textFieldStyle(.plain).padding(.horizontal, 12).frame(height: 32).field(8)
                    Button(t("Add", "Hinzufügen")) { Task { await perform("add", [name, address]) } }.buttonStyle(.pill).disabled(name.isEmpty || address.isEmpty || busy)
                }.padding(.top, 8)
            } label: {
                Text(t("Add your own service (for experts)", "Eigenen Dienst hinzufügen (für Profis)")).font(.system(size: 13)).foregroundStyle(Desk.dim)
                    .contentShape(Rectangle()).onTapGesture { withAnimation(.easeOut(duration: 0.15)) { adding.toggle() } }
            }
            if !notice.isEmpty { Text(notice).font(.system(size: 12.5)).foregroundStyle(Desk.dim) }
        }
        .font(.system(size: 13.5)).padding(22).frame(width: 520)
        .task(id: provider) { rows = []; await perform("list", []) }
    }

    private func perform(_ action: String, _ args: [String]) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        let base = [provider.rawValue, project.path]
        guard let result = try? await PythonTool.run("connectors", [action] + base + args, as: Result.self) else {
            notice = t("The connected services could not be loaded.", "Die verbundenen Dienste konnten nicht geladen werden.")
            return
        }
        notice = result.error ?? result.message ?? ""
        if let list = result.rows { rows = list }
        if action != "list", result.error == nil {
            if action == "add" { name = ""; address = "" }
            rows = (try? await PythonTool.run("connectors", ["list"] + base, as: Result.self))?.rows ?? rows
        }
    }
}
