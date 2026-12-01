import AppKit
import SwiftUI

/// Right column: the agent's computer, its routines and the session's context.
struct AgentPanel: View {
    let agent: Agent
    @Binding var tab: PanelTab
    let openProcesses: () -> Void
    let openConnectors: () -> Void
    let close: () -> Void
    @EnvironmentObject private var manager: SessionManager

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                // The words while they fit; in a narrow column the signs, the words as help.
                ViewThatFits(in: .horizontal) {
                    tabs(words: true)
                    tabs(words: false)
                }
                Spacer(minLength: 4)
                Button(action: close) {
                    Image(systemName: "xmark").font(.system(size: 12, weight: .medium)).foregroundStyle(Desk.dim)
                        .frame(width: 28, height: 28).contentShape(Rectangle())
                }.buttonStyle(.press).help(t("Hide column", "Spalte ausblenden"))
            }.padding(.horizontal, 14).frame(height: 60)
            ScrollView {
                Group {
                    switch tab {
                    case .computer: ComputerView(agent: agent, session: manager.latestSession(for: agent.id), openProcesses: openProcesses)
                    case .library: LibraryView(agent: agent, session: manager.latestSession(for: agent.id))
                    case .routines: RoutinePanel(agent: agent)
                    case .context: ContextView(agent: agent, session: manager.latestSession(for: agent.id), openConnectors: openConnectors)
                    }
                }.padding(.horizontal, 16).padding(.bottom, 20)
            }
        }.frame(maxHeight: .infinity, alignment: .top).background(Desk.canvas)
    }

    private func tabs(words: Bool) -> some View {
        HStack(spacing: 4) {
            ForEach(PanelTab.allCases) { item in
                Button { tab = item } label: {
                    Group {
                        // Narrow: the chosen tab keeps its word, the others show their sign.
                        if words || tab == item { Text(item.title).lineLimit(1).fixedSize() } else { Image(systemName: item.symbol) }
                    }
                    .font(.system(size: 12.5, weight: tab == item ? .semibold : .regular))
                    .foregroundStyle(tab == item ? Desk.text : Desk.dim)
                    .padding(.horizontal, words ? 11 : 10).frame(height: 28)
                    .background { if tab == item { Capsule().fill(Desk.selected) } }
                    .contentShape(Capsule())
                }
                .buttonStyle(.press).help(item.title).accessibilityLabel(item.title)
            }
        }
    }
}

// MARK: Computer

/// A screen window in which you watch the agent at work.
private struct ComputerView: View {
    let agent: Agent
    let session: AgentSession?
    let openProcesses: () -> Void

    var body: some View {
        if let session { Live(agent: agent, session: session, openProcesses: openProcesses).id(session.id) }
        else {
            VStack(alignment: .leading, spacing: 16) {
                Screen(title: t("\(agent.name)'s computer", "Computer von \(agent.name)"), status: (t("asleep", "schläft"), Desk.dim)) {
                    VStack(spacing: 8) {
                        Image(systemName: "moon.zzz").font(.system(size: 24, weight: .light)).foregroundStyle(Desk.dim)
                        Text(t("Asleep", "Schläft")).font(.system(size: 13, weight: .semibold))
                        Text(t("Wakes up as soon as \(agent.name) gets a task.", "Wacht auf, sobald \(agent.name) einen Auftrag bekommt.")).font(.system(size: 11.5)).foregroundStyle(Desk.dim)
                            .multilineTextAlignment(.center).padding(.horizontal, 20)
                    }
                }
                Facts(agent: agent, extra: nil)
                MacMonitor()
            }
        }
    }

    private struct Live: View {
        let agent: Agent
        @ObservedObject var session: AgentSession
        let openProcesses: () -> Void
        @State private var events = [ActivityEvent]()

        var body: some View {
            VStack(alignment: .leading, spacing: 16) {
                Screen(title: t("\(agent.name)'s computer", "Computer von \(agent.name)"), status: status) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(shownFolderPath(session.project) + " · " + session.provider.title)
                            .font(.system(size: 10.5, design: .monospaced)).foregroundStyle(Color.white.opacity(0.38)).lineLimit(1)
                            .truncationMode(.head).help(session.project.path)
                        if events.isEmpty {
                            // A cue of the app is named in the user's language, not as the internal task.
                            Text("› " + (RelayedMessage.cueLabel(session.task, agent: agent.name)
                                         ?? (RelayedMessage.parse(session.task)?.body ?? session.task)).replacingOccurrences(of: "\n", with: " ")).lineLimit(3)
                        }
                        ForEach(events.suffix(7)) { Text("› " + $0.text.replacingOccurrences(of: "\n", with: " ")).lineLimit(2) }
                        Spacer(minLength: 0)
                    }.font(.system(size: 11, design: .monospaced)).foregroundStyle(Color(white: 0.86))
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).padding(12)
                }
                HStack(spacing: 8) {
                    Button { NSWorkspace.shared.open(session.project) } label: { Label(t("In Finder", "Im Finder"), systemImage: "folder") }.buttonStyle(.pill)
                    Button(action: openProcesses) { Label(t("Running tasks", "Laufende Aufgaben"), systemImage: "list.bullet.rectangle") }.buttonStyle(.pill)
                }
                TimelineView(.periodic(from: session.started, by: 1)) { moment in
                    Facts(agent: agent, extra: session.isRunning ? (t("Running for", "Läuft seit"), clock(moment.date.timeIntervalSince(session.started))) : ("Status", session.status))
                }
                MacMonitor()
                if !files.isEmpty {
                    Text(t("Recently edited", "Zuletzt bearbeitet")).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(Desk.dim)
                    ForEach(files, id: \.path) { url in
                        Button { NSWorkspace.shared.activateFileViewerSelecting([url]) } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "doc.text").font(.system(size: 13)).foregroundStyle(Desk.dim)
                                    .frame(width: 28, height: 28).background(Desk.selected, in: RoundedRectangle(cornerRadius: 7))
                                Text(url.lastPathComponent).font(.system(size: 13)).lineLimit(1).truncationMode(.middle)
                                Spacer(minLength: 0)
                            }.contentShape(Rectangle())
                        }.buttonStyle(.press).help(t("Show in Finder", "Im Finder zeigen"))
                    }
                }
            }
            .task(id: session.usage.historyPath) {
                guard let path = session.usage.historyPath else { return }
                var lastSize = -1
                while !Task.isCancelled {
                    let size = (try? FileManager.default.attributesOfItem(atPath: path)[.size] as? NSNumber)?.intValue ?? -1
                    if size != lastSize, let next = try? await PythonTool.run("history", ["activity", path, session.provider.rawValue], as: [ActivityEvent].self) {
                        lastSize = size
                        events = next
                        files = recentFiles(next)
                    }
                    try? await Task.sleep(for: .seconds(3))
                }
            }
        }

        @State private var files = [URL]()

        private var status: (String, Color) {
            if !session.isRunning { return (session.status.lowercased(), Desk.dim) }
            if session.prompt != nil { return (t("waiting for you", "wartet auf dich"), Desk.warning) }
            return session.working ? (t("working", "arbeitet"), Desk.success) : (t("ready", "bereit"), Desk.dim)
        }

        private func recentFiles(_ events: [ActivityEvent]) -> [URL] {
            var seen = Set<String>(), result = [URL]()
            for event in events.reversed() {
                guard let file = event.file else { continue }
                let url = URL(fileURLWithPath: file, relativeTo: session.project).standardizedFileURL
                guard url.path.hasPrefix(session.project.path + "/"), FileManager.default.fileExists(atPath: url.path),
                      seen.insert(url.path).inserted else { continue }
                result.append(url)
                if result.count == 4 { break }
            }
            return result
        }
    }

    private struct Screen<Content: View>: View {
        let title: String
        let status: (String, Color)
        @ViewBuilder let content: () -> Content
        var body: some View {
            VStack(spacing: 0) {
                HStack(spacing: 6) {
                    ForEach(0..<3, id: \.self) { _ in Circle().fill(Color.white.opacity(0.16)).frame(width: 8, height: 8) }
                    Text(title).font(.system(size: 11.5, weight: .medium)).foregroundStyle(Desk.dim).lineLimit(1).padding(.leading, 6)
                    Spacer(minLength: 4)
                    Circle().fill(status.1).frame(width: 6, height: 6)
                    Text(status.0).font(.system(size: 11, weight: .medium)).foregroundStyle(status.1)
                }.padding(.horizontal, 11).frame(height: 30).background(Desk.dialog)
                ZStack { Color.black; content() }.aspectRatio(16 / 10, contentMode: .fit).clipped()
            }.clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Desk.edge) }
        }
    }

    private struct Facts: View {
        let agent: Agent
        let extra: (String, String)?
        @EnvironmentObject private var agents: AgentStore
        @EnvironmentObject private var manager: SessionManager
        @EnvironmentObject private var settings: SettingsStore
        var body: some View {
            VStack(alignment: .leading, spacing: 9) {
                line(t("Working folder", "Arbeitsordner"), URL(fileURLWithPath: agent.project).lastPathComponent)
                line(t("Provider", "Anbieter"), agent.provider.title)
                HStack {
                    Text(t("Model", "Modell")).foregroundStyle(Desk.dim)
                    Spacer(minLength: 6)
                    Picker(t("Model", "Modell"), selection: Binding(get: { agent.model }, set: { model in
                        agents.update(agent.id) { $0.model = model; if !$0.efforts.contains($0.effort) { $0.effort = "" } }
                    })) {
                        ForEach(agent.models, id: \.self) { Text(agent.provider.label(for: $0, account: agent.account)).tag($0) }
                    }.labelsHidden().fixedSize().controlSize(.small)
                }.font(.system(size: 12.5))
                if let account = settings.accounts.first(where: { $0.id == agent.account }) { line(Account.kind(account.program), account.name) }
                HStack {
                    Text(t("Access", "Zugriff")).foregroundStyle(Desk.dim)
                    Spacer(minLength: 6)
                    Picker(t("Access", "Zugriff"), selection: Binding(get: { agent.access }, set: { level in
                        agents.update(agent.id) { $0.access = level }
                        if let changed = agents.agent(agent.id) { manager.settle(changed) }
                    })) {
                        ForEach(Agent.Access.allCases) { Text($0.title).tag($0) }
                    }.labelsHidden().fixedSize().controlSize(.small)
                }.font(.system(size: 12.5))
                if agent.access == .full {
                    Text(Agent.Access.full.note).font(.system(size: 11.5)).foregroundStyle(Desk.warning).fixedSize(horizontal: false, vertical: true)
                }
                HStack {
                    Text(t("Operate computer", "Computer bedienen")).foregroundStyle(Desk.dim)
                    Spacer(minLength: 6)
                    Toggle(t("Operate computer", "Computer bedienen"), isOn: Binding(get: { agent.computerUse == true }, set: { on in
                        agents.update(agent.id) { $0.computerUse = on ? true : nil }
                        if let changed = agents.agent(agent.id) { manager.settle(changed) }
                    }))
                        .toggleStyle(.switch).controlSize(.mini).labelsHidden()
                }.font(.system(size: 12.5))
                if agent.computerUse == true {
                    // Explained for the program the agent really works with now; a stand-in may be the other one.
                    Text(agent.running.provider == .claude ? t("Takes over screen, mouse and keyboard in any app, and controls Chrome through the Claude extension.\n\nmacOS asks once to allow Mochi Squad under Accessibility and Screen Recording.\n\nChrome is opened for you; if the extension does not connect the first time, quit and reopen Chrome once.",
                                                    "Übernimmt Bildschirm, Maus und Tastatur in jedem Programm und steuert Chrome über die Claude-Erweiterung.\n\nmacOS fragt einmal, ob Mochi Squad unter Bedienungshilfen und Bildschirmaufnahme erlaubt wird.\n\nChrome wird für dich geöffnet; verbindet sich die Erweiterung beim ersten Mal nicht, Chrome einmal beenden und neu öffnen.")
                         : t("Takes over screen, apps and browser through Codex's computer control.", "Übernimmt Bildschirm, Programme und Browser über die Computersteuerung von Codex."))
                        .font(.system(size: 11.5)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                }
                // What was fixed at the start of a session applies until it ends; a restart applies changes at once.
                if let live = manager.liveSession(for: agent.id), live.signature != agent.running.sessionSignature {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(t("The running session still works with the old settings.", "Die laufende Sitzung arbeitet noch mit den alten Einstellungen.")
                             + (agent.running.provider == .codex ? t(" Codex starts a new chat on restart.", " Codex beginnt beim Neustart einen neuen Chat.") : ""))
                            .font(.system(size: 11.5)).foregroundStyle(Desk.dim)
                            .fixedSize(horizontal: false, vertical: true)
                        Button(t("Restart agent", "Agent neu starten")) { manager.restart(agent) }.buttonStyle(.pill)
                    }
                }
                if let extra { line(extra.0, extra.1) }
            }.padding(14).background(Desk.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        private func line(_ name: String, _ value: String) -> some View {
            HStack {
                Text(name).foregroundStyle(Desk.dim)
                Spacer(minLength: 6)
                Text(value).lineLimit(1).truncationMode(.middle)
            }.font(.system(size: 12.5))
        }
    }
}

/// The real folder, relative to the home where it lies there ("~/chats/Berichte/Juli"), otherwise absolute; two
/// squads with the same last folder name stay apart.
func shownFolderPath(_ folder: URL, home: String = NSHomeDirectory()) -> String {
    let path = folder.standardizedFileURL.path
    return path.hasPrefix(home + "/") ? "~" + path.dropFirst(home.count) : path
}

func clock(_ seconds: TimeInterval) -> String {
    let total = max(0, Int(seconds))
    return total >= 3600 ? String(format: "%d:%02d:%02d", total / 3600, total / 60 % 60, total % 60)
        : String(format: "%02d:%02d", total / 60, total % 60)
}

// MARK: Context

/// "Tidy up": summarise a long conversation and go on in a fresh session. Suggested once the context fills up.
private struct TidyUp: View {
    let agent: Agent
    let usage: Usage
    @EnvironmentObject private var manager: SessionManager
    @State private var issue: String?

    var body: some View {
        let busy = manager.compacting.contains(agent.id)
        let full = (usage.percent ?? 0) >= 60
        VStack(alignment: .leading, spacing: 8) {
            Button {
                issue = nil
                Task { issue = await manager.compact(agent) }
            } label: {
                HStack(spacing: 8) {
                    if busy { ProgressView().controlSize(.small) } else { Image(systemName: "sparkles") }
                    Text(busy ? t("Summarising …", "Fasse zusammen …") : t("Start fresh", "Frisch weitermachen"))
                }
            }
            .buttonStyle(.pill).disabled(busy || manager.latestConversation(of: agent) == nil)
            Text(full ? t("The chat is getting full for \(agent.name). Tidying up makes \(agent.name) faster and saves usage; the old chat stays under “More chats”.",
                          "Der Chat wird für \(agent.name) voll. Aufräumen macht \(agent.name) schneller und spart Verbrauch; der alte Chat bleibt unter „Weitere Chats“.")
                      : t("Sums up the chat in a few lines and starts a new one with it. The old chat stays under “More chats”.",
                          "Fasst den Chat kurz zusammen und startet damit neu. Der alte Chat bleibt unter „Weitere Chats“."))
                .font(.system(size: 12)).foregroundStyle(full ? Desk.warning : Desk.dim).fixedSize(horizontal: false, vertical: true)
            if let issue {
                Label(issue, systemImage: "exclamationmark.triangle.fill").font(.system(size: 12)).foregroundStyle(Desk.warning).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private struct ContextView: View {
    let agent: Agent
    let session: AgentSession?
    let openConnectors: () -> Void
    @EnvironmentObject private var hub: TranscriptHub

    var body: some View {
        // The numbers of this agent's chat on screen; none when another chat is open.
        Numbers(agent: agent, session: session, openConnectors: openConnectors, transcript: hub.store(for: agent.id) ?? Self.empty)
    }
    private static let empty = TranscriptStore()
}

private struct Numbers: View {
    let agent: Agent
    let session: AgentSession?
    let openConnectors: () -> Void
    @ObservedObject var transcript: TranscriptStore

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(t("How full is the chat?", "Wie voll ist der Chat?")).font(.system(size: 15, weight: .semibold))
                Text(t("Everything \(agent.name) has in mind right now. The fuller, the slower.",
                       "Alles, was \(agent.name) gerade im Kopf hat. Je voller, desto langsamer."))
                    .font(.system(size: 12.5)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
            }
            if let session { Live(session: session, fallback: transcript.usage, agent: agent) } else { UsageNumbers(usage: transcript.usage, agent: agent) }
            TidyUp(agent: agent, usage: session?.usage.used != nil ? session!.usage : transcript.usage)
            Button(action: openConnectors) {
                HStack(spacing: 12) {
                    Image(systemName: "puzzlepiece.extension").font(.system(size: 14)).foregroundStyle(Desk.accent)
                        .frame(width: 34, height: 34).background(Desk.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(t("Connected services", "Verbundene Dienste")).font(.system(size: 13.5, weight: .medium)).foregroundStyle(Desk.text)
                        Text(t("Services like Google Drive that \(agent.name) may use", "Dienste wie Google Drive, die \(agent.name) nutzen darf"))
                            .font(.system(size: 12)).foregroundStyle(Desk.dim).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold)).foregroundStyle(Desk.faint)
                }
                .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                .background(Desk.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous)).contentShape(Rectangle())
            }.buttonStyle(.press)
        }
    }

    private struct Live: View {
        @ObservedObject var session: AgentSession
        let fallback: Usage
        var agent: Agent?
        var body: some View { UsageNumbers(usage: session.usage.used != nil ? session.usage : fallback, agent: agent) }
    }
}

private struct UsageNumbers: View {
    let usage: Usage
    /// The agent whose numbers these are: its provider and plan name the model.
    var agent: Agent?
    @State private var details = false

    static func color(_ part: ContextPart) -> Color {
        switch part {
        case .base: return Color(red: 0.62, green: 0.48, blue: 1.0)
        case .conversation: return Desk.accent
        case .answer: return Desk.success
        case .free: return Color.white.opacity(0.10)
        }
    }

    var body: some View {
        let parts = usage.parts
        let total = max(1, parts.reduce(0) { $0 + $1.tokens })
        VStack(alignment: .leading, spacing: 12) {
            if !parts.isEmpty {
                HStack(alignment: .center, spacing: 16) {
                    Donut(parts: parts.map { (Self.color($0.kind), Double($0.tokens)) }, lineWidth: 14) {
                        VStack(spacing: 0) {
                            if usage.limit != nil {
                                let used = 100 * Double(total - (parts.first { $0.kind == .free }?.tokens ?? 0)) / Double(total)
                                Text("\(Int(used.rounded())) %").font(.system(size: 22, weight: .semibold).monospacedDigit())
                                Text(t("full", "belegt")).font(.system(size: 11)).foregroundStyle(Desk.dim)
                            } else {
                                Text(Self.tokens(total)).font(.system(size: 20, weight: .semibold).monospacedDigit())
                                Text(t("text pieces", "Textbausteine")).font(.system(size: 11)).foregroundStyle(Desk.dim)
                            }
                        }
                    }.frame(width: 118, height: 118)
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(parts, id: \.kind) { part in
                            HStack(alignment: .firstTextBaseline, spacing: 7) {
                                Circle().fill(part.kind == .free ? Desk.faint : Self.color(part.kind)).frame(width: 8, height: 8)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(part.kind.title).font(.system(size: 12)).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                                    Text("\(Int((100 * Double(part.tokens) / Double(total)).rounded())) % · " + Self.tokens(part.tokens))
                                        .font(.system(size: 11).monospacedDigit()).foregroundStyle(Desk.dim)
                                }
                            }
                        }
                    }
                }
                Rectangle().fill(Desk.rule).frame(height: 1)
            }
            if let model = usage.model {
                // The model the client actually reports; a Claude id becomes its name, anything else stays as it is.
                line(t("Model", "Modell"), (agent?.provider ?? .claude).label(for: model, account: agent?.account))
            }
            if let five = usage.five { line(t("Plan used (5 hours)", "Abo verbraucht (5 Std.)"), five.formatted(.number.precision(.fractionLength(0))) + " %") }
            if let week = usage.week { line(t("Plan used (week)", "Abo verbraucht (Woche)"), week.formatted(.number.precision(.fractionLength(0))) + " %") }
            if usage.limit != nil || usage.cached != nil || usage.skills != nil || usage.tools != nil {
                DisclosureGroup(isExpanded: $details) {
                    VStack(spacing: 8) {
                        if let limit = usage.limit { line(t("Room for this chat", "Platz für diesen Chat"), Self.tokens(limit)) }
                        if let used = usage.used, let cached = usage.cached, used > 0 {
                            line(t("From the cache", "Aus dem Zwischenspeicher"), "\(Int((100 * Double(min(cached, used)) / Double(used)).rounded())) %")
                        }
                        if let skills = usage.skills { line("Skills", "\(skills)") }
                        if let tools = usage.tools { line(t("Tools", "Werkzeuge"), "\(tools)") }
                    }.padding(.top, 8)
                } label: {
                    Text(t("Details", "Details")).font(.system(size: 12.5)).foregroundStyle(Desk.dim).contentShape(Rectangle())
                        .onTapGesture { withAnimation(.easeOut(duration: 0.15)) { details.toggle() } }
                }
            }
            if usage.used == nil && usage.model == nil {
                Text(t("Usage appears with the agent's first answer.", "Die Auslastung erscheint mit der ersten Antwort des Agenten.")).font(.system(size: 12.5)).foregroundStyle(Desk.dim)
            }
        }.padding(14).frame(maxWidth: .infinity, alignment: .leading).background(Desk.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    /// 12 400 → "12.4k", 1 000 000 → "1M".
    static func tokens(_ value: Int) -> String {
        if value >= 1_000_000 { return (Double(value) / 1_000_000).formatted(.number.precision(.fractionLength(0...1))) + "M" }
        if value >= 1000 { return (Double(value) / 1000).formatted(.number.precision(.fractionLength(0...1))) + "k" }
        return "\(value)"
    }

    private func line(_ name: String, _ value: String) -> some View {
        HStack {
            Text(name).foregroundStyle(Desk.dim)
            Spacer(minLength: 6)
            Text(value).font(.system(size: 12, design: .monospaced)).lineLimit(1)
        }.font(.system(size: 12.5))
    }
}

// MARK: Routines

/// An agent's routines: task, time, test run and run log.
private struct RoutinePanel: View {
    let agent: Agent
    @EnvironmentObject private var store: RoutineStore
    @EnvironmentObject private var nav: Navigation
    @State private var draft: Routine?
    /// What the draft from a chat comes with (a cut task, a squad message for several agents).
    @State private var draftNote: String?
    @State private var confirmDelete = false
    private var days: [(Int, String)] { (1...7).map { ($0, Routine.dayNames[$0]) } }

    private var saved: [Routine] { store.routines(for: agent.id) }
    private var isNew: Bool { draft.map { d in !saved.contains { $0.id == d.id } } ?? false }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if saved.count > 1 {
                VStack(spacing: 2) {
                    ForEach(saved) { routine in
                        Button { draft = routine } label: {
                            HStack(spacing: 10) {
                                Image(systemName: routine.watch != nil ? "eye" : ["folder": "folder", "keyword": "number", "link": "link"][routine.kind.rawValue] ?? "clock").font(.system(size: 12)).foregroundStyle(Desk.dim)
                                Text(routine.summary.prefix(1).uppercased() + routine.summary.dropFirst()).font(.system(size: 13, weight: .medium)).lineLimit(1)
                                Spacer()
                                Circle().fill(routine.active ? Desk.success : Desk.faint).frame(width: 6, height: 6)
                            }.padding(.horizontal, 10).frame(height: 36)
                                .background(shown?.id == routine.id ? Desk.selected : .clear, in: RoundedRectangle(cornerRadius: 10))
                                .contentShape(Rectangle())
                        }.buttonStyle(.press)
                    }
                }
            }
            if let draftNote, draft != nil {
                Label(draftNote, systemImage: "info.circle").font(.system(size: 12.5)).foregroundStyle(Desk.dim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let shown { form(shown) } else if saved.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text(t("Let \(agent.name) work on their own", "Lass \(agent.name) von selbst arbeiten")).font(.system(size: 15, weight: .semibold))
                    Text(t("A routine repeats a task automatically. Pick when:", "Eine Routine erledigt eine Aufgabe automatisch immer wieder. Wähle, wann:"))
                        .font(.system(size: 12.5)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                }
                VStack(spacing: 6) {
                    // Each example comes as a task to edit, with what it needs said beside it; no right is changed on its own.
                    starter("sunrise", t("Every morning at 8", "Jeden Morgen um 8 Uhr"), t("e.g. a news summary (needs web access)", "z. B. eine Nachrichten-Übersicht (braucht Webzugriff)"), .time,
                            task: t("Summarise the most important news of the day on … in five short points.", "Fasse die wichtigsten Nachrichten des Tages zu … in fünf kurzen Punkten zusammen."),
                            note: t("For current news the routine needs web access: switch it on below if you want it.", "Für aktuelle Nachrichten braucht die Routine Webzugriff: Schalte ihn unten ein, wenn du das willst."))
                    starter("arrow.triangle.2.circlepath", t("Every few hours", "Alle paar Stunden"), t("e.g. sum up new files in the squad folder", "z. B. neue Dateien im Squad-Ordner zusammenfassen"), .hours,
                            task: t("Look at which files in the squad folder are new since the last run and sum them up briefly.", "Sieh nach, welche Dateien im Squad-Ordner seit dem letzten Lauf neu sind, und fasse sie kurz zusammen."),
                            note: nil)
                    starter("folder", t("When a folder changes", "Wenn sich ein Ordner ändert"), t("e.g. sort new invoices (needs a folder and the right to change it)", "z. B. neue Rechnungen sortieren (braucht einen Ordner und das Recht, ihn zu ändern)"), .folder,
                            task: t("Sort the new invoices in the watched folder into subfolders by month.", "Sortiere die neuen Rechnungen im beobachteten Ordner nach Monat in Unterordner."),
                            note: t("Choose the folder to watch. To move files, \(agent.name) needs “\(Agent.Access.edit.title)” or full access; the routine uses \(agent.name)'s rights.",
                                    "Wähle den Ordner, der beobachtet wird. Zum Verschieben braucht \(agent.name) „\(Agent.Access.edit.title)“ oder Vollzugriff; die Routine nutzt die Rechte von \(agent.name)."))
                }
                Label(t("Runs even when Mochi Squad is closed. You get the result as a notification.",
                        "Läuft auch, wenn Mochi Squad geschlossen ist. Das Ergebnis kommt als Mitteilung."), systemImage: "bell")
                    .font(.system(size: 12)).foregroundStyle(Desk.faint).fixedSize(horizontal: false, vertical: true)
            }
            if !isNew, shown != nil {
                Button { var fresh = Routine(agent: agent); fresh.active = true; draft = fresh } label: {
                    Label(t("New routine", "Neue Routine"), systemImage: "plus").font(.system(size: 13, weight: .medium))
                        .frame(maxWidth: .infinity).frame(height: 40)
                        .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Desk.edge) }
                        .contentShape(Rectangle())
                }.buttonStyle(.press)
            }
        }
        .onChange(of: agent.id) { _, _ in draft = nil; draftNote = nil; takeDraft() }
        .onChange(of: nav.routineDraft) { _, _ in takeDraft() }
        .onAppear(perform: takeDraft)
    }

    /// One way to start, as a row: a click opens a new routine with that kind already chosen.
    private func starter(_ icon: String, _ title: String, _ example: String, _ kind: Routine.Trigger, task: String, note: String?) -> some View {
        Button {
            var fresh = Routine(agent: agent)
            fresh.active = true
            fresh.trigger = kind == .time ? nil : kind
            if kind == .hours { fresh.every = 3 }
            fresh.task = task
            draft = fresh
            draftNote = note
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon).font(.system(size: 14)).foregroundStyle(Desk.accent)
                    .frame(width: 34, height: 34).background(Desk.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 13.5, weight: .medium)).foregroundStyle(Desk.text)
                    Text(example).font(.system(size: 12)).foregroundStyle(Desk.dim)
                }
                Spacer(minLength: 4)
                Image(systemName: "plus").font(.system(size: 12, weight: .semibold)).foregroundStyle(Desk.faint)
            }
            .padding(10).frame(maxWidth: .infinity, alignment: .leading)
            .background(Desk.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous)).contentShape(Rectangle())
        }.buttonStyle(.press)
    }

    /// A task sent here with "Save as routine": a new routine with that task, waiting for its time to be chosen.
    private func takeDraft() {
        guard let request = nav.routineDraft, request.agent == agent.id else { return }
        nav.routineDraft = nil
        var fresh = Routine(agent: agent)
        fresh.task = request.task
        fresh.active = true
        draft = fresh
        draftNote = request.note
    }

    /// The routine being edited: the draft, otherwise the first saved one.
    private var shown: Routine? { draft ?? saved.first }

    @ViewBuilder private func form(_ routine: Routine) -> some View {
        let stored = saved.first { $0.id == routine.id }
        // Only what the user edits here counts as a change; agent details are refreshed by the store on every save.
        let changed = stored?.plan != routine.plan
        let ready = !routine.task.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && (routine.kind != .folder || routine.folder != nil)
            && (routine.kind != .keyword || (Routine.normalized(keyword: routine.keyword) != nil && keywordIssue(routine) == nil)) && (routine.kind != .link || routine.key != nil)
        HStack(spacing: 8) {
            Toggle("", isOn: Binding(get: { routine.active }, set: { on in
                var copy = routine; copy.active = on
                draft = copy
                if stored != nil, ready { store.save(copy, agent: agent) }
            })).labelsHidden().toggleStyle(.switch).controlSize(.small)
            Text(routine.active ? t("Active", "Aktiv") : t("Paused", "Pausiert")).font(.system(size: 13))
            Spacer()
            if let stored {
                Button(t("Delete", "Löschen")) { confirmDelete = true }.buttonStyle(.pill)
                    .confirmationDialog(t("Delete routine?", "Routine löschen?"), isPresented: $confirmDelete) {
                        Button(t("Delete routine", "Routine löschen"), role: .destructive) { store.remove(stored); draft = nil }
                        Button(t("Cancel", "Abbrechen"), role: .cancel) {}
                    }
                let running = store.testing.contains(stored.id)
                Button(running ? t("Running …", "Läuft …") : t("Test run", "Testlauf")) { store.runNow(stored) }
                    .buttonStyle(.pill).help(t("Run once now", "Jetzt einmal ausführen")).disabled(running)
            }
        }
        if routine.active, let issue = store.scheduleIssues[routine.id] {
            Label(issue, systemImage: "exclamationmark.triangle.fill").font(.system(size: 12)).foregroundStyle(Desk.warning)
                .fixedSize(horizontal: false, vertical: true)
        }
        label(t("Task", "Auftrag"))
        TextEditor(text: Binding(get: { routine.task }, set: { var c = routine; c.task = $0; draft = c }))
            .font(.system(size: 13.5)).scrollContentBackground(.hidden).padding(.horizontal, 7).padding(.vertical, 8)
            .frame(minHeight: 96, maxHeight: 160).field()
            .overlay(alignment: .topLeading) {
                if routine.task.isEmpty {
                    Text(t("What should \(agent.name) do each time?", "Was soll \(agent.name) jedes Mal tun?")).font(.system(size: 13.5)).foregroundStyle(.tertiary)
                        .padding(.horizontal, 12).padding(.vertical, 8).allowsHitTesting(false)
                }
            }
        label(t("When", "Wann"))
        VStack(alignment: .leading, spacing: 10) {
            PillMenu(title: Self.triggerTitle(routine.kind),
                     options: Routine.Trigger.allCases.map { ($0.rawValue, Self.triggerTitle($0)) }, current: routine.kind.rawValue) { raw in
                var c = routine
                let kind = Routine.Trigger(rawValue: raw) ?? .time
                c.trigger = kind == .time ? nil : kind
                if kind == .link, c.key == nil { c.key = Routine.newKey() }
                draft = c
            }
            switch routine.kind {
            case .time:
            HStack(spacing: 8) {
                Image(systemName: "clock").foregroundStyle(Desk.dim)
                Text(routine.rhythm.prefix(1).uppercased() + routine.rhythm.dropFirst()).font(.system(size: 13.5, weight: .medium))
                Spacer()
                Picker("", selection: Binding(get: { routine.hour }, set: { var c = routine; c.hour = $0; draft = c })) {
                    ForEach(0..<24, id: \.self) { Text(String(format: "%02d", $0)).tag($0) }
                }.labelsHidden().fixedSize()
                Picker("", selection: Binding(get: { routine.minute }, set: { var c = routine; c.minute = $0; draft = c })) {
                    ForEach(Array(stride(from: 0, to: 60, by: 5)), id: \.self) { Text(String(format: "%02d", $0)).tag($0) }
                }.labelsHidden().fixedSize()
            }
            HStack(spacing: 4) {
                ForEach(days, id: \.0) { day in
                    let on = routine.days.isEmpty || routine.days.contains(day.0)
                    Button {
                        var set = Set(routine.days.isEmpty ? Array(1...7) : routine.days)
                        if on { set.remove(day.0) } else { set.insert(day.0) }
                        guard !set.isEmpty else { return }
                        var c = routine; c.days = set.count == 7 ? [] : set.sorted(); draft = c
                    } label: {
                        Text(day.1).font(.system(size: 11.5, weight: on ? .semibold : .regular)).foregroundStyle(on ? Desk.onPrimary : Desk.dim)
                            .frame(maxWidth: .infinity).frame(height: 26).background(on ? Desk.primary : Desk.selected, in: Capsule())
                            .contentShape(Capsule())
                    }.buttonStyle(.press)
                }
            }
            case .hours:
                HStack(spacing: 8) {
                    Image(systemName: "clock.arrow.circlepath").foregroundStyle(Desk.dim)
                    Text(t("Every", "Alle")).font(.system(size: 13.5, weight: .medium))
                    Picker("", selection: Binding(get: { routine.hours }, set: { var c = routine; c.every = $0; draft = c })) {
                        ForEach(Routine.hourChoices, id: \.self) { Text(t($0 == 1 ? "hour" : "\($0) hours", $0 == 1 ? "Stunde" : "\($0) Stunden")).tag($0) }
                    }.labelsHidden().fixedSize()
                    Spacer()
                }
            case .folder:
                HStack(spacing: 8) {
                    Image(systemName: "folder").foregroundStyle(Desk.dim)
                    Text(routine.folder.map { $0.replacingOccurrences(of: NSHomeDirectory(), with: "~") } ?? t("No folder chosen", "Kein Ordner gewählt"))
                        .font(.system(size: 13)).lineLimit(1).truncationMode(.head).foregroundStyle(routine.folder == nil ? Desk.dim : Desk.text)
                    Spacer()
                    Button(routine.folder == nil ? t("Choose …", "Wählen …") : t("Change", "Ändern")) {
                        let panel = NSOpenPanel()
                        panel.canChooseFiles = false; panel.canChooseDirectories = true; panel.allowsMultipleSelection = false
                        panel.prompt = t("Watch", "Beobachten")
                        if panel.runModal() == .OK, let url = panel.url { var c = routine; c.folder = url.path; draft = c }
                    }.buttonStyle(.pill)
                }
                Text(t("macOS starts the routine as soon as something in the folder changes, at most every two minutes.",
                       "macOS startet die Routine, sobald sich im Ordner etwas ändert, höchstens alle zwei Minuten."))
                    .font(.system(size: 11.5)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
            case .keyword:
                HStack(spacing: 8) {
                    Image(systemName: "number").foregroundStyle(Desk.dim)
                    TextField(t("e.g. #report", "z. B. #bericht"), text: Binding(get: { routine.keyword ?? "" }, set: { var c = routine; c.keyword = $0; draft = c }))
                        .textFieldStyle(.plain).font(.system(size: 13.5)).padding(.horizontal, 10).frame(height: 30).field(8)
                }
                if let issue = keywordIssue(routine) {
                    Text(issue).font(.system(size: 11.5)).foregroundStyle(Desk.warning).fixedSize(horizontal: false, vertical: true)
                }
                Text(t("Write “\(Routine.normalized(keyword: routine.keyword) ?? "#report") …” to your coordinator from the paired iPhone app, Telegram or WhatsApp. The routine starts, and the rest of your message goes along as part of the task. Works while Mochi Squad is running on your Mac.",
                       "Schreib „\(Routine.normalized(keyword: routine.keyword) ?? "#bericht") …“ in der gekoppelten iPhone-App, per Telegram oder WhatsApp an deinen Koordinator. Die Routine startet, und der Rest deiner Nachricht geht als Teil des Auftrags mit. Mochi Squad muss dafür auf dem Mac laufen."))
                    .font(.system(size: 11.5)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
            case .link:
                if let link = routine.startLink {
                    HStack(spacing: 8) {
                        Image(systemName: "link").foregroundStyle(Desk.dim)
                        Text(link.absoluteString).font(.system(size: 11.5, design: .monospaced)).lineLimit(1).truncationMode(.middle).textSelection(.enabled)
                        Spacer(minLength: 4)
                        Button(t("Copy", "Kopieren")) {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(link.absoluteString, forType: .string)
                        }.buttonStyle(.pill)
                    }
                }
                Text(t("Open this link from Shortcuts, Raycast, a Stream Deck or a script to start the routine; add “&text=…” to give it a task. Mochi Squad opens if it is closed.\n\nAnyone with the link can start the routine, so keep it to yourself.",
                       "Öffne diesen Link aus Kurzbefehlen, Raycast, einem Stream Deck oder einem Skript, um die Routine zu starten; mit „&text=…“ gibst du ihr einen Auftrag mit. Mochi Squad öffnet sich, wenn es zu ist.\n\nWer den Link hat, kann die Routine starten, also behalte ihn für dich."))
                    .font(.system(size: 11.5)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                Button(t("New link (the old one stops working)", "Neuer Link (der alte geht dann nicht mehr)")) { var c = routine; c.key = Routine.newKey(); draft = c }
                    .buttonStyle(.press).font(.system(size: 11.5, weight: .medium)).foregroundStyle(Desk.accent)
            }
        }.padding(12).overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Desk.edge) }
        Toggle(isOn: Binding(get: { routine.quiet == true }, set: { var c = routine; c.quiet = $0 ? true : nil; draft = c })) {
            VStack(alignment: .leading, spacing: 2) {
                Text(t("Only tell me when there is something new", "Nur melden, wenn es etwas Neues gibt")).font(.system(size: 12.5))
                Text(t("The agent compares with its last run; quiet runs leave no message.", "Der Agent vergleicht mit seinem letzten Lauf; stille Läufe hinterlassen keine Nachricht."))
                    .font(.system(size: 11.5)).foregroundStyle(Desk.dim)
            }
        }.toggleStyle(.checkbox)
        Toggle(isOn: Binding(get: { routine.allowWeb }, set: { var c = routine; c.allowWeb = $0; draft = c })) {
            Text(t("May search the web and read pages", "Darf im Internet suchen und Seiten lesen")).font(.system(size: 12.5))
        }.toggleStyle(.checkbox)
        HStack {
            Button(stored == nil ? t("Create routine", "Routine anlegen") : t("Save", "Speichern")) {
                var copy = routine
                copy.task = copy.task.trimmingCharacters(in: .whitespacesAndNewlines)
                store.save(copy, agent: agent); draft = copy
            }.buttonStyle(.primaryPill).disabled(!changed || !ready).opacity(changed && ready ? 1 : 0.45)
            if stored == nil { Button(t("Discard", "Verwerfen")) { draft = nil }.buttonStyle(.pill) }
        }
        if let stored {
            let runs = Array(store.runs(for: stored.id).reversed().prefix(10))
            Text(t("Run log", "Ablaufprotokoll")).font(.system(size: 15, weight: .semibold)).padding(.top, 10)
            if runs.isEmpty { Text(t("No run yet. “Test run” starts the routine right away.", "Noch kein Lauf. „Testlauf“ startet die Routine sofort.")).font(.system(size: 12.5)).foregroundStyle(Desk.dim) }
            ForEach(runs) { run in
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text(Timestamp.date(run.start).map { $0.formatted(.dateTime.day().month(.abbreviated).hour().minute()) } ?? run.start)
                            .font(.system(size: 13).monospacedDigit())
                        Spacer()
                        Text(run.silent == true ? t("nothing new", "nichts Neues") : run.code == 0 ? t("done", "fertig") : run.code == 75 ? t("skipped", "übersprungen") : t("error \(run.code ?? -1)", "Fehler \(run.code ?? -1)")).font(.system(size: 12))
                            .foregroundStyle(run.code == 0 ? Desk.dim : Desk.danger)
                    }
                    if let output = run.output, !output.isEmpty {
                        Text(output.trimmingCharacters(in: .whitespacesAndNewlines)).font(.system(size: 12)).foregroundStyle(Desk.dim).lineLimit(3)
                    }
                }.padding(.vertical, 6)
                Rectangle().fill(Desk.rule).frame(height: 1)
            }
        }
    }

    private func label(_ text: String) -> some View { Text(text).font(.system(size: 12.5)).foregroundStyle(Desk.dim) }

    static func triggerTitle(_ kind: Routine.Trigger) -> String {
        switch kind {
        case .time: return t("At a time", "Zur Uhrzeit")
        case .hours: return t("Every few hours", "Alle paar Stunden")
        case .folder: return t("When a folder changes", "Wenn sich ein Ordner ändert")
        case .keyword: return t("When I send a keyword", "Wenn ich ein Stichwort schicke")
        case .link: return t("With a start link", "Über einen Start-Link")
        }
    }

    /// A keyword must be one word and belong to one routine only.
    private func keywordIssue(_ routine: Routine) -> String? {
        guard let word = Routine.normalized(keyword: routine.keyword) else {
            return (routine.keyword ?? "").isEmpty ? nil : t("Use one word, for example #report.", "Nimm ein Wort, zum Beispiel #bericht.")
        }
        if store.routines.contains(where: { $0.id != routine.id && $0.kind == .keyword && Routine.normalized(keyword: $0.keyword) == word }) {
            return t("Another routine already uses \(word).", "\(word) nutzt schon eine andere Routine.")
        }
        return nil
    }
}


// MARK: Library

/// Everything the agent made: the files it created or changed in the squad's folder, newest first. A click opens one,
/// the menu shows it in the Finder. Read again whenever the agent finishes a step.
private struct LibraryView: View {
    let agent: Agent
    let session: AgentSession?
    @State private var items: [AgentLibrary.Item]?

    private var project: URL { URL(fileURLWithPath: agent.project) }
    private var histories: [String] { agent.journals + (agent.routineJournals ?? []) + (agent.archivedJournals ?? []) }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let items, items.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "books.vertical").font(.system(size: 22, weight: .light)).foregroundStyle(Desk.faint)
                    Text(t("Files \(agent.name) creates or changes show up here.", "Dateien, die \(agent.name) anlegt oder ändert, erscheinen hier."))
                        .font(.system(size: 12.5)).foregroundStyle(Desk.dim).multilineTextAlignment(.center)
                }.frame(maxWidth: .infinity).padding(.top, 40)
            } else if let items {
                ForEach(items) { item in row(item) }
            } else {
                ProgressView().controlSize(.small).frame(maxWidth: .infinity).padding(.top, 40)
            }
        }
        .task(id: [agent.id.uuidString, String(histories.count), String(describing: session?.working)]) {
            let histories = histories, project = project
            items = await Task.detached(priority: .utility) { AgentLibrary.items(histories: histories, project: project) }.value
        }
    }

    private func row(_ item: AgentLibrary.Item) -> some View {
        let folder = item.url.deletingLastPathComponent().path.replacingOccurrences(of: project.path, with: "").trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        return Button { NSWorkspace.shared.open(item.url) } label: {
            HStack(spacing: 10) {
                Image(nsImage: NSWorkspace.shared.icon(forFile: item.url.path)).resizable().frame(width: 28, height: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.url.lastPathComponent).font(.system(size: 13, weight: .medium)).foregroundStyle(Desk.text).lineLimit(1).truncationMode(.middle)
                    Text((folder.isEmpty ? "" : folder + " · ") + item.modified.formatted(.relative(presentation: .named)))
                        .font(.system(size: 11.5)).foregroundStyle(Desk.faint).lineLimit(1).truncationMode(.head)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8).padding(.vertical, 6).contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .help(item.url.path.replacingOccurrences(of: NSHomeDirectory(), with: "~"))
        .contextMenu {
            Button(t("Open", "Öffnen")) { NSWorkspace.shared.open(item.url) }
            Button(t("Show in Finder", "Im Finder zeigen")) { NSWorkspace.shared.activateFileViewerSelecting([item.url]) }
        }
    }
}
