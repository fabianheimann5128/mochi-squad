import UniformTypeIdentifiers
import SwiftTerm
import MochiLink
import SwiftUI

/// What the user typed into an agent's input and the files picked for it, kept while another chat is open; only
/// sending clears it. In memory for the running app.
@MainActor enum ComposerDrafts {
    static var texts = [UUID: String]()
    static var files = [UUID: [URL]]()
    /// Unsent text of each squad chat, by squad folder.
    static var squads = [String: String]()
}

/// Chat with an agent: header, history or console, input.
struct AgentChat: View {
    let agent: Agent
    @Binding var showRail: Bool
    @Binding var showPanel: Bool
    @Binding var panelTab: PanelTab
    let edit: () -> Void

    @EnvironmentObject private var agents: AgentStore
    /// This chat's own history: every chat view has its store, so a late read of another chat cannot reach it.
    @StateObject private var transcript = TranscriptStore()
    @EnvironmentObject private var hub: TranscriptHub
    @EnvironmentObject private var manager: SessionManager
    @EnvironmentObject private var nav: Navigation
    @EnvironmentObject private var settings: SettingsStore
    @State private var draft = ""
    /// History file the transcript currently shows.
    @State private var shownHistory: String?
    /// Reads the history the moment the client writes to it (see HistoryWatch).
    @State private var watch = HistoryWatch()
    @ObservedObject private var demo = DemoCenter.shared
    @EnvironmentObject private var skills: SkillStore

    private var session: AgentSession? { manager.latestSession(for: agent.id) }

    /// A forwarded message lands in the input field, so the user can add a line before sending it.
    private func takeForward() {
        guard let forward = nav.forwardDraft, forward.agent == agent.id else { return }
        nav.forwardDraft = nil
        draft = draft.isEmpty ? forward.text : draft + "\n\n" + forward.text
    }

    var body: some View {
        VStack(spacing: 0) {
            ChatHeader(showRail: $showRail) {
                let pill = GlassPill {
                    MochiAvatar(key: agent.avatar, size: 30, round: true)
                    Text(agent.name).font(.system(size: 15, weight: .medium)).lineLimit(1)
                    if agent.helper == true { Text(agent.jobTitle).font(.system(size: 13)).foregroundStyle(Desk.dim).lineLimit(1) }
                    if let session { SessionStatus(session: session) }
                }
                // A helper is Mochi's for one piece of work and is put away afterwards: there is nothing to set up.
                if agent.helper == true { pill } else {
                    Button(action: edit) { pill }.buttonStyle(.press).help(t("Edit", "Bearbeiten"))
                }
            } trailing: {
                if agent.helper != true { ShowMeButton(agent: agents.agent(agent.id) ?? agent) }
                WhiteboardButton(project: URL(fileURLWithPath: agent.project))
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        if showPanel && panelTab == .activity { showPanel = false } else { panelTab = .activity; showPanel = true }
                    }
                } label: {
                    Image(systemName: "cpu").font(.system(size: 14)).foregroundStyle(showPanel ? Desk.text : Desk.dim)
                        .frame(width: 36, height: 36).background(Desk.glass, in: Circle())
                        .overlay { Circle().strokeBorder(Desk.glassStroke) }.contentShape(Circle())
                }.buttonStyle(.press).help(t("Under the hood: what \(agent.name) is doing, its routines and load", "Unter der Haube: was \(agent.name) gerade tut, Routinen und Auslastung"))
                .accessibilityLabel(t("Under the hood", "Unter der Haube"))
            }
            do {
                TranscriptList(agentName: agent.name, peers: peers, loadEarlier: { Task { await refresh(more: true) } }, session: session) {
                    if session == nil, transcript.bubbles.isEmpty, !transcript.loading { EmptyChat(agent: agent) { draft = $0 } }

                    // Until the client has written the new message into its history, it is shown here, below the earlier chat.
                    // The start preview shows only what the user wrote here; squad chat, messenger and app cues stay out.
                    if let session, !sent(session), !RelayedMessage.isTeam(session.task), !session.task.hasPrefix(RelayedMessage.appPrefix),
                       RelayedMessage.parse(session.task) == nil {
                        if let note = RelayedMessage.handoverNote(session.task) { NoticeLine(text: note) } else { pending(session.task) }
                    }
                    // Messages typed while the session runs: on screen at once, with their state, until the history has them.
                    OutboxBubbles(agent: agent, outbox: manager.outbox) { entry in resend(entry) }
                    StandInNotice(agent: agents.agent(agent.id) ?? agent)
                    // Watchers this coordinator proposed wait here for "Start".
                    if agent.isCoordinator {
                        ForEach(manager.watcherProposals.filter { $0.coordinator == agent.id }) { WatcherCard(proposal: $0) }
                        ForEach(manager.settingProposals.filter { $0.project == agent.project }) { SettingCard(proposal: $0) }
                        if let plan = manager.planProposal, plan.project == agent.project { SendingPlanCard(proposal: plan) }
                    }
                    // "Show me": while the agent reads the recording, and the skill it wrote.
                    DemoCards(agent: agents.agent(agent.id) ?? agent)
                    OutdatedNotice(agent: agents.agent(agent.id) ?? agent, session: session)
                    // A full chat: one quiet line to sum it up, only near the limit.
                    CompactHint(agent: agents.agent(agent.id) ?? agent, usage: session?.usage.used != nil ? session!.usage : transcript.usage)
                    if let session {
                        SessionNotice(session: session, name: agent.name,
                                      restart: { manager.retryStart(session) }, openSettings: { nav.showSettings = true })
                        LiveExtras(session: session, name: agent.name, openConsole: nil)
                    }
                    // The helpers Mochi started, while they work: who does what, one click to look in.
                    if agent.isCoordinator { HelperStrip(project: URL(fileURLWithPath: agent.project, isDirectory: true)) }
                }
                // Changed settings apply only after the session restarts; here that is always visible.
                if let live = manager.liveSession(for: agent.id), live.signature != (agents.agent(agent.id) ?? agent).running.sessionSignature {
                    HStack(spacing: 10) {
                        Image(systemName: "arrow.triangle.2.circlepath").font(.system(size: 12)).foregroundStyle(Desk.dim)
                        Text(t("You changed \(agent.name). It still works with the old settings until it restarts.",
                               "Du hast \(agent.name) geändert. Bis zum Neustart arbeitet \(agent.name) noch mit den alten Einstellungen.")
                             // The program the session really runs, a stand-in included.
                             + ((agents.agent(agent.id) ?? agent).running.provider == .codex ? t(" Codex starts a new chat on restart.", " Codex beginnt beim Neustart einen neuen Chat.") : ""))
                            .font(.system(size: 12.5)).foregroundStyle(Desk.dim)
                        Spacer(minLength: 8)
                        Button(t("Restart \(agent.name)", "\(agent.name) neu starten")) { manager.restart(agents.agent(agent.id) ?? agent) }.buttonStyle(.pill)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 8).frame(maxWidth: 960)
                    .background(Desk.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.horizontal, 24)
                }
                Composer(agent: agent, draft: $draft)
            }
        }
        .background(Desk.canvas)
        .environment(\.projectFolder, URL(fileURLWithPath: agent.project, isDirectory: true))
        .environment(\.sessionFolder, session?.outboxFolder)
        .environment(\.routineAgent, agent.id)
        .environmentObject(transcript)
        .task(id: session?.id) { await follow() }
        .onAppear {
            hub.show(transcript, for: agent.id)
            if draft.isEmpty { draft = ComposerDrafts.texts[agent.id] ?? "" }
            takeForward()
        }
        .onChange(of: draft) { _, text in ComposerDrafts.texts[agent.id] = text.isEmpty ? nil : text }
        .onChange(of: nav.forwardDraft) { _, _ in takeForward() }
        .onChange(of: transcript.turns) { _, turns in if turns.last?.steps.isEmpty == false { Latency.mark("activity", agent.id) } }
        .onChange(of: transcript.lastLine) { _, line in
            guard let line, line.role != "user" else { return }
            Latency.mark("answer", agent.id)
            // An answer to "Show me" carries the skill the agent wrote; it may stand in an earlier line of the same answer.
            // DemoCenter takes a skill only for the request it answers (the hand-over, a correction the user asked for).
            if transcript.owner == agent.id, demo.pending[agent.id] != nil || demo.proposals[agent.id] != nil {
                for answer in transcript.recentAnswers() { demo.consider(answer.text, written: Timestamp.date(answer.timestamp), agent: agent.id, skills: skills) }
            }
            // The preview also reaches group colleagues: it carries the rights of the session that wrote it, or none
            // known for an older chat read without one (see SessionManager.mayReach(writtenBy:)).
            // Only this chat's own history: a line read for another agent never becomes this agent's preview.
            guard transcript.owner == agent.id, let shownHistory, transcript.path == shownHistory else { return }
            let reach = (session?.usage.historyPath == shownHistory ? session : nil).map { Agent.reach($0.access, computer: $0.computerUse) }
            agents.update(agent.id) { $0.lastLine = String(line.text.prefix(160)); $0.lastReach = reach }
        }
        .onDisappear { watch.stop(); manager.pinned.subtract(manager.sessions.filter { $0.agentID == agent.id }.map(\.id)) }
    }

    /// "Send again": the old entry goes only once the message is in the outbox again or a session started with it.
    /// If the start fails, the entry stays and its text comes back into the input field, so nothing is lost.
    private func resend(_ entry: ChatOutbox.Entry) {
        if manager.liveSession(for: agent.id) != nil {
            manager.post(entry.text, to: agent.id)
            manager.outbox.remove(entry.id)
            return
        }
        do {
            try manager.launch(agent, task: entry.text, parentChat: manager.resumableChat(for: agent))
            manager.outbox.remove(entry.id)
        } catch {
            if draft.isEmpty { draft = entry.text }
            manager.report(error) { resend(entry) }
        }
    }

    private var peers: [String: String] {
        Dictionary(agents.agents.filter { $0.project == agent.project }.map { ($0.name, $0.avatar) }, uniquingKeysWith: { a, _ in a })
    }

    /// Has the client taken the session's first message into its history yet?
    private func sent(_ session: AgentSession) -> Bool {
        guard let path = session.usage.historyPath, shownHistory == path else { return false }
        return FileManager.default.fileExists(atPath: path)
    }

    private func pending(_ task: String) -> some View {
        HStack {
            Spacer(minLength: 120)
            Text(Attachments.split(RelayedMessage.parse(task)?.body ?? task).text).font(.system(size: 15)).foregroundStyle(Desk.text).lineSpacing(4)
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(Desk.bubble, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }.frame(maxWidth: .infinity, alignment: .trailing)
    }

    /// Reads the history while this chat is open.
    private func follow() async {
        transcript.reset(owner: agent.id)
        // The session on screen is kept even when it ends; earlier sessions of this agent are released.
        manager.pinned.subtract(manager.sessions.filter { $0.agentID == agent.id }.map(\.id))
        if let session { manager.pinned.insert(session.id) }
        while !Task.isCancelled {
            await refresh()
            settleOutbox()
            // Every second while the agent works, so its steps and a just-sent message show up quickly.
            try? await Task.sleep(for: .seconds(manager.liveSession(for: agent.id)?.working == true ? 1 : 2))
        }
    }

    /// Messages of the outbox the history now shows are taken out; they appear as bubbles of the history instead.
    private func settleOutbox() {
        guard transcript.owner == agent.id else { return }
        manager.outbox.settle(agent: agent.id, running: manager.liveSession(for: agent.id) != nil) { entry, taken in
            transcript.receipt(for: entry.text, since: entry.sent, taken: taken)
        }
    }

    private func refresh(more: Bool = false) async {
        // A read scheduled for this chat after another chat took the screen does nothing.
        guard transcript.owner == agent.id else { return }
        let fresh = agents.agent(agent.id) ?? agent
        let journals = fresh.journals.filter { FileManager.default.fileExists(atPath: $0) }
        // A session that has just started has no history file yet: until it has, the agent's earlier chat stays on screen.
        let live = manager.latestSession(for: agent.id)?.usage.historyPath
        guard let current = live.flatMap({ FileManager.default.fileExists(atPath: $0) ? $0 : nil }) ?? journals.last else {
            // Nothing to show any more ("New chat" moved the conversation away): the old bubbles go as well.
            if shownHistory != nil || !transcript.bubbles.isEmpty { shownHistory = nil; transcript.reset(owner: agent.id) }
            return
        }
        shownHistory = current
        watch.watch(current) {
            Task { @MainActor in
                await refresh()
                settleOutbox()
            }
        }
        // The history belongs to the program that wrote it, even if the agent has switched provider since.
        let writer: Provider = URL(fileURLWithPath: current).lastPathComponent.hasPrefix("rollout-") ? .codex : .claude
        await transcript.load(current, provider: writer, earlier: journals.filter { $0 != current }, more: more, owner: agent.id)
    }
}

/// Earlier chat without an agent (read only).
struct ArchiveChat: View {
    let entry: ChatEntry
    @Binding var showRail: Bool
    @StateObject private var transcript = TranscriptStore()

    var body: some View {
        VStack(spacing: 0) {
            ChatHeader(showRail: $showRail) {
                GlassPill {
                    Image(systemName: "bubble.left").font(.system(size: 13)).foregroundStyle(Desk.dim).padding(.leading, 8)
                    Text(entry.title).font(.system(size: 15, weight: .medium)).lineLimit(1)
                }.frame(maxWidth: 420)
            } trailing: { EmptyView() }
            TranscriptList(agentName: entry.providerKind.title, peers: [:], loadEarlier: { Task { await load(more: true) } }) { EmptyView() }
            Text(t("This chat was held outside Mochi Squad and can only be read here.",
                   "Dieser Chat wurde außerhalb von Mochi Squad geführt und lässt sich hier nur lesen."))
                .font(.system(size: 12.5)).foregroundStyle(Desk.dim).padding(.bottom, 18)
        }
        .background(Desk.canvas)
        .environmentObject(transcript)
        .task {
            transcript.reset(owner: owner)
            await load()
        }
    }

    /// This view's claim on the shared transcript: a read for another chat is not applied here.
    @State private var owner = UUID()

    private func load(more: Bool = false) async {
        await transcript.load(entry.path, provider: entry.providerKind, more: more, owner: owner)
    }
}

/// Header: title in the middle, buttons on the right.
struct ChatHeader<Title: View, Trailing: View>: View {
    @Binding var showRail: Bool
    @ViewBuilder let title: () -> Title
    @ViewBuilder let trailing: () -> Trailing
    @State private var titleWidth: CGFloat = 0
    @State private var trailingWidth: CGFloat = 0

    var body: some View {
        HeaderLayout {
            Group {
                if !showRail {
                    Button { withAnimation(.easeInOut(duration: 0.2)) { showRail = true } } label: {
                        Image(systemName: "sidebar.left").font(.system(size: 15)).foregroundStyle(Desk.dim).frame(width: 30, height: 30).contentShape(Rectangle())
                    }.buttonStyle(.press).help(t("Show chat list", "Chatliste einblenden")).accessibilityLabel(t("Show chat list", "Chatliste einblenden"))
                } else {
                    Color.clear.frame(width: 0, height: 0)
                }
            }
            title().onGeometryChange(for: CGFloat.self) { $0.size.width } action: { titleWidth = $0 }
            HStack(spacing: 8) { trailing() }.onGeometryChange(for: CGFloat.self) { $0.size.width } action: { trailingWidth = $0 }
        }
        .padding(.horizontal, 22)
        // Padding, the chat-list button's room, the title and the buttons, with the gaps between them.
        .preference(key: ChatMinWidth.self, value: (44 + 42 + titleWidth + HeaderLayout.gap + trailingWidth).rounded(.up))
        .padding(.top, 8).padding(.bottom, 12).frame(height: 66)
    }
}

/// The chat's top line: the title in the middle while there is room, otherwise moved aside until it docks against the
/// buttons (and only then shortened), so it never lies over them. It also tells the window how narrow the chat may get
/// with the title still whole (ChatMinWidth).
struct HeaderLayout: Layout {
    static let gap: CGFloat = 12

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let widths = subviews.map { $0.sizeThatFits(.unspecified).width }
        let height = subviews.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0
        return CGSize(width: proposal.width ?? widths.reduce(0, +) + 2 * Self.gap, height: proposal.height ?? height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 3 else { return }
        let leading = subviews[0].sizeThatFits(.unspecified), trailing = subviews[2].sizeThatFits(.unspecified)
        subviews[0].place(at: CGPoint(x: bounds.minX, y: bounds.midY), anchor: .leading, proposal: .unspecified)
        subviews[2].place(at: CGPoint(x: bounds.maxX, y: bounds.midY), anchor: .trailing, proposal: .unspecified)
        let left = bounds.minX + leading.width + (leading.width > 0 ? Self.gap : 0), right = bounds.maxX - trailing.width - Self.gap
        let room = max(0, right - left)
        let width = min(subviews[1].sizeThatFits(.unspecified).width, room)
        let centre = min(max(bounds.midX, left + width / 2), right - width / 2)
        subviews[1].place(at: CGPoint(x: centre, y: bounds.midY), anchor: .center, proposal: ProposedViewSize(width: width, height: nil))
    }
}

/// How narrow the chat may get with its top line whole: its title docked against its buttons.
struct ChatMinWidth: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

private struct SessionStatus: View {
    @ObservedObject var session: AgentSession
    var body: some View {
        if session.isRunning {
            let (text, color): (String, SwiftUI.Color) = session.prompt != nil ? (t("waiting for you", "wartet auf dich"), Desk.warning)
                : session.working ? (t("typing …", "schreibt …"), Desk.success)
                : session.hitLimit ? (t("plan at its limit", "Abo am Limit"), Desk.warning) : ("online", Desk.dim)
            HStack(spacing: 5) {
                Circle().fill(color).frame(width: 6, height: 6)
                Text(text).font(.system(size: 12)).foregroundStyle(color).lineLimit(1)
            }.fixedSize()
        }
    }
}

/// The history as a list of bubbles. The bubbles are prepared in advance; here they are only drawn.
struct TranscriptList<Extras: View>: View {
    let agentName: String
    let peers: [String: String]
    var loadEarlier: (() -> Void)?
    /// The session whose chat this is: the steps of a round it is still working on show in the live block instead.
    var session: AgentSession? = nil
    @ViewBuilder let extras: () -> Extras
    @EnvironmentObject private var transcript: TranscriptStore
    @Environment(\.routineAgent) private var routineAgent
    @Environment(\.openOnBoard) private var openOnBoard
    @Environment(\.projectFolder) private var projectFolder
    @Environment(\.sessionFolder) private var sessionFolder
    /// When each bubble first showed up while this chat was open; only those spring in.
    @State private var born = [String: Date]()
    @State private var known: Set<String>?

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    if transcript.older, let reload = loadEarlier {
                        // Scrolling up to the top loads the earlier messages by itself; the button stays for keyboards.
                        Button(t("Load earlier messages", "Frühere Nachrichten laden"), action: reload).buttonStyle(.pill).frame(maxWidth: .infinity).padding(.bottom, 10)
                            .onAppear { if !transcript.bubbles.isEmpty, !transcript.loading { reload() } }
                    }
                    if let issue = transcript.issue { NoticeLine(text: issue) }
                    if transcript.loading && transcript.bubbles.isEmpty { ProgressView().controlSize(.small).frame(maxWidth: .infinity).padding(.top, 40) }
                    // The client's "too old for this model" error is shown as an update card instead (OutdatedNotice).
                    // One view per bubble: a lazy stack then only needs the count, not every row's contents.
                    ForEach(transcript.bubbles.filter { !OutdatedNotice.isClientError($0) }) { bubble in
                        BubbleRow(bubble: bubble, avatar: bubble.relayedFrom.flatMap { peers[$0] }, routineAgent: routineAgent,
                                  steps: transcript.stepsAfter[bubble.id], live: session.flatMap { session in
                                      transcript.stepsAfter[bubble.id]?.id == transcript.turns.last?.id ? session : nil })
                            .arrive(born: born[bubble.id])
                    }
                    VStack(alignment: .leading, spacing: 12) { extras() }.padding(.top, 14)
                    Color.clear.frame(height: 1).id("end")
                }.frame(maxWidth: 960, alignment: .leading).padding(.horizontal, 24).padding(.vertical, 18).frame(maxWidth: .infinity)
            }
            .defaultScrollAnchor(.bottom)
            .onAppear { known = Set(transcript.bubbles.map(\.id)) }
            .onChange(of: transcript.bubbles.map(\.id)) { _, ids in
                // A history that loads in one go stays still; a message or two arriving is a moment.
                let fresh = ids.filter { !(known?.contains($0) ?? false) }
                if (1...3).contains(fresh.count), known?.isEmpty == false {
                    let now = Date()
                    for id in fresh { born[id] = now }
                    // A file the fresh answer names goes on the whiteboard.
                    let named = transcript.bubbles.filter { fresh.contains($0.id) && $0.kind != .user }.flatMap(\.mentions)
                    BoardAutoOpen.consider(named, bases: [projectFolder, sessionFolder].compactMap { $0 }, opener: openOnBoard)
                }
                known = Set(ids)
            }
            .onChange(of: transcript.lineCount) { _, _ in
                // At once, so a new answer is in view with the first layout (a long chat used to wait 150 ms first),
                // and once more after rows that measure late (pictures, previews) have their height.
                proxy.scrollTo("end", anchor: .bottom)
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(150))
                    proxy.scrollTo("end", anchor: .bottom)
                }
            }
        }
    }
}

/// Project folder of the chat on screen, to find attached files.
private struct ProjectFolderKey: EnvironmentKey { static let defaultValue: URL? = nil }
extension EnvironmentValues {
    var projectFolder: URL? {
        get { self[ProjectFolderKey.self] }
        set { self[ProjectFolderKey.self] = newValue }
    }
}

/// Preview of an attached file: images as a fitted tile, everything else with icon and name. A click opens it.
struct AttachmentPreview: View {
    let file: URL
    /// Small square tile for the input field instead of the large view in the history.
    var compact = false

    /// Largest size in the history; the image keeps its aspect ratio.
    private static let limit = CGSize(width: 320, height: 240)

    var body: some View {
        // Images open in Preview; everything else is only revealed in Finder, never run directly.
        Button {
            if Attachments.isImage(file) { NSWorkspace.shared.open(file) } else { NSWorkspace.shared.activateFileViewerSelecting([file]) }
        } label: {
            if Attachments.isImage(file), let image = NSImage(contentsOf: file), image.size.width > 0, image.size.height > 0 {
                let size = compact ? CGSize(width: 44, height: 44) : Self.fitted(image.size)
                let shape = RoundedRectangle(cornerRadius: compact ? 9 : 14, style: .continuous)
                Image(nsImage: image).resizable().aspectRatio(contentMode: .fill)
                    .frame(width: size.width, height: size.height).clipShape(shape)
                    .overlay { shape.strokeBorder(Color.white.opacity(0.12)) }
            } else {
                HStack(spacing: 8) {
                    Image(systemName: "doc.text").font(.system(size: 14)).foregroundStyle(Desk.dim)
                    Text(file.lastPathComponent).font(.system(size: 13)).lineLimit(1).truncationMode(.middle)
                }
                .padding(.horizontal, 12).frame(height: compact ? 44 : 40).frame(maxWidth: 240)
                .background(Desk.card, in: RoundedRectangle(cornerRadius: compact ? 9 : 12, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: compact ? 9 : 12, style: .continuous).strokeBorder(Desk.edge) }
            }
        }.buttonStyle(.press).help(file.lastPathComponent)
    }

    static func fitted(_ size: CGSize) -> CGSize {
        let scale = min(1, limit.width / size.width, limit.height / size.height)
        return CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
    }
}

/// Draws the rows of a message: paragraphs, headings, and list items with their marker set off so wrapped lines stay
/// aligned. Spacing follows the reading rhythm of a document: more room above a heading and between paragraphs, less
/// between the items of one list.
struct RowsView: View {
    let rows: [TextRow]
    var font: Font = ChatType.body
    @Environment(\.projectFolder) private var project
    @Environment(\.sessionFolder) private var sessionFolder

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                Group {
                    if let table = row.table {
                        CellGrid(rows: table)
                    } else if let level = row.heading {
                        Text(row.text).font(ChatType.heading(level)).foregroundStyle(Desk.text)
                    } else if let marker = row.marker {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(marker).monospacedDigit().foregroundStyle(Desk.faint).frame(minWidth: 14, alignment: .trailing)
                            Text(row.text).frame(maxWidth: .infinity, alignment: .leading)
                        }
                    } else {
                        Text(row.text)
                    }
                }
                .padding(.top, index == 0 ? 0 : Self.gap(above: row, after: rows[index - 1]))
            }
        }
        .font(font).foregroundStyle(ChatType.ink).lineSpacing(ChatType.leading).tint(ChatType.link)
        .textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
        // Links in a message come from a model: web and mail addresses open in the browser (local servers too);
        // file links are looked up in the squad and its session folder and opened only after the usual checks.
        .environment(\.openURL, OpenURLAction { url in
            if FileLink.path(of: url) != nil {
                FileLinkAction.open(url, bases: [project, sessionFolder].compactMap { $0 })
                return .handled
            }
            return SafeLinks.allowed(url) ? .systemAction : .discarded
        })
    }

    /// Room above a row: a heading stands apart from what came before, list items sit close together.
    static func gap(above row: TextRow, after previous: TextRow) -> CGFloat {
        if row.heading != nil { return 14 }
        if previous.heading != nil { return 6 }
        if row.marker != nil, previous.marker != nil { return 6 }
        return 10
    }
}

/// Type scale of the chat: one reading size with generous leading, headings a step or two above it.
enum ChatType {
    static let body = Font.system(size: 14.5)
    static let ink = Color(white: 0.9)
    static let leading: CGFloat = 5
    static let link = Desk.accent
    static func heading(_ level: Int) -> Font {
        switch level {
        case 1: .system(size: 19, weight: .semibold)
        case 2: .system(size: 16.5, weight: .semibold)
        default: .system(size: 14.5, weight: .semibold)
        }
    }
}

/// What a click on a file link in a message does. The path is resolved like the previews (FileMentions.resolve: inside
/// the squad or session folder, outside protected places). Passive documents open with their app, everything else
/// (and a found file that may not be opened) is shown in Finder. A path that resolves to nothing does nothing.
enum FileLinkAction {
    @MainActor static func open(_ url: URL, bases: [URL]) {
        guard let path = FileLink.path(of: url), let file = FileMentions.resolve(path, bases: bases) else { NSSound.beep(); return }
        if FileMentions.mayOpen(file) { NSWorkspace.shared.open(file) } else { NSWorkspace.shared.activateFileViewerSelecting([file]) }
    }
}

/// Which links in messages may be opened with a click.
enum SafeLinks {
    static let schemes: Set = ["https", "http", "mailto"]
    static func allowed(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased(), schemes.contains(scheme) else { return false }
        return scheme == "mailto" || url.host?.isEmpty == false
    }
}

/// A bubble with what belongs to it: the day line above, "Read at" and its steps below.
private struct BubbleRow: View {
    let bubble: Bubble
    let avatar: String?
    let routineAgent: UUID?
    let steps: WorkTurn?
    /// The session still working on this bubble's round: its steps show live.
    let live: AgentSession?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let day = bubble.day { NoticeLine(text: day).padding(.top, bubble.gap == 0 ? 0 : 22).padding(.bottom, 4) }
            BubbleView(bubble: bubble, avatar: avatar).equatable()
                .messageMenu(bubble.message.isEmpty ? bubble.plain : bubble.message,
                             routineAgent: bubble.kind == .user && bubble.relayedFrom == nil ? routineAgent : nil)
                .padding(.top, bubble.gap)
            if bubble.kind == .user, bubble.relayedFrom == nil, let read = bubble.read { ReadLine(date: read, queued: bubble.queued) }
            if let steps {
                if let live { LatestSteps(session: live, turn: steps) } else { StepsSummary(turn: steps) }
            }
        }
    }
}

/// A sign-in that ran out, in plain words: one sentence, the existing sign-in in the browser one click away, and the
/// program's own note only under "Details". Used in the chat and in a routine's run log.
struct SignInTroubleCard: View {
    let provider: Provider
    let text: String
    let raw: String
    @State private var details = false
    @State private var signIn = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "person.crop.circle.badge.exclamationmark").font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Desk.warning).frame(width: 28, height: 28).background(Desk.warning.opacity(0.15), in: Circle())
                Text(text).font(.system(size: 13.5)).foregroundStyle(Desk.text).fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 14) {
                Button(t("Sign in again", "Neu anmelden")) { signIn = true }.buttonStyle(.primaryPill)
                if !raw.isEmpty {
                    Button(details ? t("Hide details", "Details ausblenden") : t("Details", "Details")) {
                        withAnimation(.easeOut(duration: 0.15)) { details.toggle() }
                    }.buttonStyle(.press).font(.system(size: 12)).foregroundStyle(Desk.faint)
                }
            }
            if details {
                Text(raw).font(.system(size: 12, design: .monospaced)).foregroundStyle(Desk.text.opacity(0.8)).lineLimit(8).textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 12).padding(.vertical, 10)
                    .background(Desk.canvas.opacity(0.6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .padding(14).frame(maxWidth: 560, alignment: .leading)
        .background(Desk.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .frame(maxWidth: .infinity, alignment: .leading)
        .sheet(isPresented: $signIn) { LoginSheet(provider: provider) { signIn = false } }
    }
}

struct BubbleView: View, Equatable {
    let bubble: Bubble
    let avatar: String?
    @Environment(\.projectFolder) private var project
    @Environment(\.sessionFolder) private var sessionFolder

    static func == (left: BubbleView, right: BubbleView) -> Bool { left.bubble == right.bubble && left.avatar == right.avatar }

    /// Agent post starts folded: the user reads Mochi's own words, and opens a helper's report only when curious.
    @State private var opened = false
    @State private var hovered = false

    var body: some View {
        if bubble.kind == .note {
            NoticeLine(text: bubble.plain)
        } else if let provider = bubble.signIn {
            SignInTroubleCard(provider: provider, text: bubble.plain, raw: bubble.message)
        } else if let post = bubble.post, let sender = bubble.relayedFrom { postLine(post, sender: sender) } else { message }
    }

    /// One quiet line: who, what kind of message, how it begins. A click opens the whole text below it.
    private func postLine(_ post: Bubble.Post, sender: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Button { withAnimation(.easeOut(duration: 0.18)) { opened.toggle() } } label: {
                HStack(spacing: 8) {
                    if let avatar { MochiAvatar(key: avatar, size: 20) } else {
                        Image(systemName: post == .task ? "arrow.turn.down.right" : "tray.and.arrow.down").font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Desk.dim).frame(width: 20, height: 20)
                    }
                    Text(post == .task ? t("Task from \(sender)", "Auftrag von \(sender)") : t("\(sender) reported", "\(sender) hat berichtet"))
                        .font(.system(size: 13, weight: .semibold)).foregroundStyle(Desk.text).fixedSize()
                    if !opened {
                        Text(Self.preview(bubble.plain)).font(.system(size: 13)).foregroundStyle(Desk.faint).lineLimit(1).truncationMode(.tail)
                    }
                    Image(systemName: "chevron.right").font(.system(size: 9.5, weight: .semibold)).foregroundStyle(Desk.dim)
                        .rotationEffect(.degrees(opened ? 90 : 0))
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 10).frame(height: 34)
                .background(hovered || opened ? Desk.hover : Color.clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .contentShape(Rectangle())
            }
            .buttonStyle(.press)
            .onHover { hovered = $0 }
            .accessibilityLabel(post == .task ? t("Task from \(sender)", "Auftrag von \(sender)") : t("Report from \(sender)", "Bericht von \(sender)"))
            .accessibilityValue(opened ? t("expanded", "aufgeklappt") : t("collapsed", "zugeklappt"))
            if opened {
                RowsView(rows: bubble.rows, font: .system(size: 14))
                    .padding(.horizontal, 14).padding(.vertical, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Desk.incoming, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.leading, 10)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: 720, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// How a folded message begins: its first line of real text, without Markdown marks.
    static func preview(_ text: String) -> String {
        let line = text.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.first { !$0.isEmpty } ?? ""
        let bare = line.replacingOccurrences(of: "**", with: "").replacingOccurrences(of: "`", with: "")
        return String(bare.drop { "#-*• ".contains($0) }.prefix(160))
    }

    private var message: some View {
        let outgoing = bubble.kind == .user
        return HStack(spacing: 0) {
            if outgoing { Spacer(minLength: 120) }
            VStack(alignment: outgoing ? .trailing : .leading, spacing: 6) {
                // Where a message from the phone came from, above all of it.
                if outgoing, let channel = bubble.source { MessengerTag(channel: channel, text: RelayedMessage.from(channel)) }
                // As in messengers, attachments are tiles of their own above the text, not inside the coloured bubble.
                if let project {
                    ForEach(bubble.attachments.compactMap { Attachments.resolve($0, in: project) }, id: \.self) { AttachmentPreview(file: $0) }
                }
                if !bubble.plain.isEmpty || bubble.attachments.isEmpty || project == nil { textBubble(outgoing: outgoing) }
                // Files the answer names, as previews under it (only those that exist and may be shown).
                if !outgoing, !bubble.mentions.isEmpty, let project {
                    FilePreviewList(mentions: bubble.mentions, bases: [project] + (sessionFolder.map { [$0] } ?? [])).padding(.top, 2)
                }
                if !outgoing, let channel = bubble.sentTo { MessengerTag(channel: channel, text: RelayedMessage.sentTo(channel)) }
            }
            // Answers read like a document, a little wider than a bubble; own messages stay bubbles.
            .frame(maxWidth: outgoing ? 560 : 680, alignment: outgoing ? .trailing : .leading)
            if !outgoing { Spacer(minLength: 40) }
        }.frame(maxWidth: .infinity, alignment: outgoing ? .trailing : .leading)
    }

    private func textBubble(outgoing: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if let sender = bubble.relayedFrom {
                HStack(spacing: 6) {
                    if let avatar { MochiAvatar(key: avatar, size: 18) }
                    Text(sender).font(.system(size: 13, weight: .semibold)).foregroundStyle(avatar.map { MochiLook(key: $0).color } ?? Desk.accent)
                    Text(bubble.relayedVia ?? "").font(.system(size: 12)).foregroundStyle(Desk.dim)
                }
            }
            RowsView(rows: bubble.rows, font: bubble.kind == .code ? .system(size: 12.5, design: .monospaced) : ChatType.body)
        }
        // An agent's words stand on the background like a page, without a bubble; code keeps a quiet card.
        .padding(.horizontal, bubble.kind == .agent ? 2 : 14).padding(.vertical, bubble.kind == .agent ? 3 : 9)
        .background(outgoing ? (bubble.relayedFrom == nil ? Desk.bubble : Desk.relayed) : (bubble.kind == .agent ? Color.clear : Desk.incoming),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

/// A small line with a messenger's sign: above a message the user wrote there, under Mochi's answer that went there.
struct MessengerTag: View {
    let channel: String
    let text: String

    var body: some View {
        HStack(spacing: 5) {
            if let kind = Self.kind(channel) { BrandMark(kind: kind, size: 14) } else {
                Image(systemName: "bubble.left").font(.system(size: 10, weight: .semibold)).foregroundStyle(Desk.faint)
            }
            Text(text).font(.system(size: 11.5)).foregroundStyle(Desk.faint)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(text)
    }

    static func kind(_ channel: String) -> BrandMark.Kind? {
        switch channel {
        case "Telegram": return .telegram
        case "WhatsApp": return .whatsapp
        case "iPhone": return .iphone
        default: return nil
        }
    }
}

/// Under an own message, small as in messengers: "Read at 18:36".
struct ReadLine: View {
    let date: Date
    /// Only queued by the client while it was busy: that is when it was queued, not when the agent read it.
    var queued = false
    var body: some View {
        let time = date.formatted(.dateTime.hour().minute().locale(L10n.language.locale))
        HStack(spacing: 4) {
            if queued {
                Image(systemName: "tray.and.arrow.down").font(.system(size: 9, weight: .semibold)).padding(.trailing, 2)
                Text(t("Queued at \(time)", "Eingereiht um \(time)"))
            } else {
                Image(systemName: "checkmark").font(.system(size: 9, weight: .semibold))
                    .overlay(alignment: .leading) { Image(systemName: "checkmark").font(.system(size: 9, weight: .semibold)).offset(x: 4) }
                    .padding(.trailing, 4)
                Text(t("Read at \(time)", "Gelesen um \(time)"))
            }
        }
        .font(.system(size: 11)).foregroundStyle(Desk.faint)
        .frame(maxWidth: .infinity, alignment: .trailing).padding(.trailing, 6).padding(.top, 4)
        .accessibilityElement(children: .combine)
    }
}

/// Below the history of a running session: the client's question or "typing …".
private struct LiveExtras: View {
    @ObservedObject var session: AgentSession
    let name: String
    let openConsole: (() -> Void)?
    @EnvironmentObject private var transcript: TranscriptStore
    var body: some View {
        if session.isRunning {
            PromptCard(session: session, name: name, openConsole: openConsole)
            if session.working, session.prompt == nil { WorkingBlock(name: name, avatar: AppState.shared.agents.agent(session.agentID)?.avatar, turn: transcript.turns.last.flatMap { $0.team || $0.id.isEmpty ? nil : $0 }) }
        }
    }
}

/// The steps of the newest round under its answer, once the agent no longer works on it (until then the live block shows them).
private struct LatestSteps: View {
    @ObservedObject var session: AgentSession
    let turn: WorkTurn
    var body: some View {
        if !(session.isRunning && session.working) { StepsSummary(turn: turn) }
    }
}

/// The client's question as a card: what the agent intends to do, and the answers as buttons.
struct PromptCard: View {
    @ObservedObject var session: AgentSession
    let name: String
    /// Opens the console where that is possible; otherwise the link is left out.
    var openConsole: (() -> Void)?
    @State private var showOriginal = false

    var body: some View {
        if let ask = session.prompt {
            let guide = PromptGuide.explain(ask, name: name)
            if Self.calm(guide) { calmCard(guide, shown: ask) } else { fullCard(guide, ask: ask) }
        }
    }

    /// Everyday steps (reading, a script in the protected work area, a look on the web) ask in one quiet line;
    /// deleting, admin rights and changes outside the squad keep the full card.
    static func calm(_ guide: PromptGuide) -> Bool {
        guard let summary = guide.summary, !summary.caution, [.reads, .runs, .online].contains(summary.effect) else { return false }
        return guide.choices.contains { $0.allow == true } && guide.choices.contains { $0.allow == false }
    }

    private func calmCard(_ guide: PromptGuide, shown: ClientPrompt) -> some View {
        let summary = guide.summary!
        let yes = guide.choices.first { $0.allow == true && $0.primary } ?? guide.choices.first { $0.allow == true }!
        let no = guide.choices.last { $0.allow == false }!
        let more = guide.choices.filter { $0.key != yes.key && $0.key != no.key }
        // Bound to the question on screen now, like the full card: a click never answers a newer question.
        let serial = session.promptSerial
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: guide.symbol).font(.system(size: 13, weight: .semibold)).foregroundStyle(Desk.accent)
                    .frame(width: 30, height: 30).background(Desk.accent.opacity(0.14), in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(summary.headline).font(.system(size: 13.5, weight: .semibold)).foregroundStyle(Desk.text)
                    if let target = summary.target, !target.isEmpty {
                        Text(target).font(.system(size: 12.5)).foregroundStyle(Desk.dim).lineLimit(1).truncationMode(.middle).textSelection(.enabled)
                    }
                }
                Spacer(minLength: 10)
                quiet(no, shown: shown, serial: serial, primary: false)
                quiet(yes, shown: shown, serial: serial, primary: true)
            }
            if !more.isEmpty || guide.original != nil {
                HStack(spacing: 14) {
                    ForEach(more, id: \.key) { choice in
                        Button { answer(choice, shown: shown, serial: serial) } label: { Text(choice.title) }
                            .buttonStyle(.press).help(note(choice, shown: shown) ?? "")
                    }
                    Spacer(minLength: 0)
                    if guide.original != nil {
                        Button { withAnimation(.easeOut(duration: 0.15)) { showOriginal.toggle() } } label: {
                            Label(showOriginal ? t("Hide details", "Details ausblenden") : t("Details", "Details"), systemImage: showOriginal ? "chevron.up" : "chevron.down")
                        }.buttonStyle(.press)
                    }
                }
                .font(.system(size: 12)).foregroundStyle(Desk.faint).padding(.leading, 42)
            }
            if showOriginal, let original = guide.original {
                Text(original).font(.system(size: 12, design: .monospaced)).foregroundStyle(Desk.text.opacity(0.8))
                    .lineSpacing(3).lineLimit(10).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12).padding(.vertical, 10)
                    .background(Desk.canvas.opacity(0.55), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 12).frame(maxWidth: 560, alignment: .leading)
        .background(Desk.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Desk.edge) }
        .onChange(of: shown) { showOriginal = false }
        .rise(0, distance: 8)
    }

    private func quiet(_ choice: PromptGuide.Choice, shown: ClientPrompt, serial: Int, primary: Bool) -> some View {
        Button { answer(choice, shown: shown, serial: serial) } label: {
            Text(primary ? t("Allow", "Erlauben") : t("No", "Nein")).font(.system(size: 13, weight: .semibold))
                .foregroundStyle(primary ? Color.white : Desk.text)
                .padding(.horizontal, 14).frame(height: 30)
                .background(primary ? Desk.accent : Desk.pillSelected.opacity(0.7), in: Capsule())
        }
        .buttonStyle(.press).help(note(choice, shown: shown) ?? choice.title)
    }

    private func answer(_ choice: PromptGuide.Choice, shown: ClientPrompt, serial: Int) {
        guard let option = shown.options.first(where: { $0.key == choice.key }) else { return }
        session.answer(option, to: shown, serial: serial)
    }

    @ViewBuilder private func fullCard(_ guide: PromptGuide, ask: ClientPrompt) -> some View {
            let tint = guide.tone == .caution ? Desk.warning : Desk.accent
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: guide.symbol).font(.system(size: 15, weight: .semibold)).foregroundStyle(tint)
                        .frame(width: 36, height: 36).background(tint.opacity(0.14), in: Circle())
                    VStack(alignment: .leading, spacing: 4) {
                        Text(guide.summary?.headline ?? guide.title).font(.system(size: 15, weight: .semibold)).foregroundStyle(Desk.text)
                        Text(guide.summary?.meaning ?? guide.text).font(.system(size: 13)).foregroundStyle(Desk.dim).lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                if let summary = guide.summary, summary.target != nil || summary.reason != nil {
                    VStack(alignment: .leading, spacing: 6) {
                        if let target = summary.target, !target.isEmpty {
                            Text(target).font(.system(size: 13.5, weight: .semibold)).foregroundStyle(Desk.text).lineLimit(2).truncationMode(.middle)
                                .textSelection(.enabled)
                        }
                        if let reason = summary.reason, !reason.isEmpty {
                            Text(t("\(name)'s reason: “\(reason)”", "Begründung von \(name): „\(reason)“"))
                                .font(.system(size: 12.5)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 12).padding(.vertical, 10)
                    .background(Desk.canvas.opacity(0.55), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                if let original = guide.original, (guide.showOriginal && guide.summary == nil) || showOriginal {
                    Text(original).font(.system(size: 12, design: .monospaced)).foregroundStyle(Desk.text.opacity(0.8))
                        .lineSpacing(3).lineLimit(10).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 12).padding(.vertical, 10)
                        .background(Desk.canvas.opacity(0.55), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                choices(guide, shown: ask, serial: session.promptSerial)
                HStack(spacing: 14) {
                    if guide.original != nil, !guide.showOriginal || guide.summary != nil {
                        Button { withAnimation(.easeOut(duration: 0.15)) { showOriginal.toggle() } } label: {
                            Label(showOriginal ? t("Hide details", "Details ausblenden") : t("Show details", "Details anzeigen"),
                                  systemImage: showOriginal ? "chevron.up" : "text.alignleft")
                        }.buttonStyle(.press)
                    }
                    if let openConsole {
                        Button(action: openConsole) { Label(t("Program output", "Programmausgabe"), systemImage: "terminal") }.buttonStyle(.press)
                    }
                }
                .font(.system(size: 12)).foregroundStyle(Desk.faint)
            }
            .padding(18).frame(maxWidth: 560, alignment: .leading)
            .background(Desk.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(guide.tone == .caution ? Desk.warning.opacity(0.35) : Desk.edge) }
            .onChange(of: ask) { showOriginal = false }
            .rise(0, distance: 10)
    }

    /// Two short answers sit side by side, the main one on the right; longer lists stack.
    @ViewBuilder private func choices(_ guide: PromptGuide, shown: ClientPrompt, serial: Int) -> some View {
        let side = guide.choices.count == 2 && guide.choices.allSatisfy { $0.detail == nil && $0.title.count <= 22 }
        if side {
            HStack(spacing: 8) {
                Spacer(minLength: 0)
                ForEach(guide.choices.sorted { !$0.primary && $1.primary }, id: \.key) { button($0, guide: guide, wide: false, shown: shown, serial: serial) }
            }
        } else {
            VStack(spacing: 6) { ForEach(guide.choices, id: \.key) { button($0, guide: guide, wide: true, shown: shown, serial: serial) } }
        }
    }

    private func button(_ choice: PromptGuide.Choice, guide: PromptGuide, wide: Bool, shown: ClientPrompt, serial: Int) -> some View {
        Button {
            // The question this card shows, not whatever is open by the time of the click.
            guard let option = shown.options.first(where: { $0.key == choice.key }) else { return }
            session.answer(option, to: shown, serial: serial)
        } label: {
            VStack(alignment: .leading, spacing: 1) {
                Text(choice.title).font(.system(size: 13.5, weight: .semibold))
                if let detail = note(choice, shown: shown) { Text(detail).font(.system(size: 11.5)).opacity(0.7).lineLimit(2) }
            }
            .multilineTextAlignment(.leading).foregroundStyle(choice.primary ? Color.white : Desk.text)
            .frame(maxWidth: wide ? .infinity : nil, alignment: .leading)
            .padding(.horizontal, 16).padding(.vertical, 9)
            .background(choice.primary ? (guide.tone == .caution ? Desk.pillSelected : Desk.accentFill) : Desk.pillSelected.opacity(choice.primary ? 1 : 0.7),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .contentShape(Rectangle())
        }.buttonStyle(.press)
    }

    /// The small line under an answer: the program's long wording in plain words where it is known.
    private func note(_ choice: PromptGuide.Choice, shown: ClientPrompt) -> String? {
        guard let label = shown.options.first(where: { $0.key == choice.key })?.label else { return choice.detail }
        return ApprovalSummary.answerNote(label, agent: name) ?? choice.detail
    }

    /// An approval is recognised by yes and no answers.
    static func isPermission(_ labels: [String]) -> Bool {
        let lower = labels.map { $0.lowercased() }
        return lower.first?.hasPrefix("yes") == true && lower.contains { $0 == "no" || $0.hasPrefix("no,") || $0.hasPrefix("no ") }
    }

    /// The clients ask in their own wording. Common answers get a short title in the interface language; the original is
    /// shown small below it. The same meanings travel to the phone (PromptWording.approvalRole).
    static func wording(_ label: String) -> (title: String, detail: String?) {
        guard let known = PromptWording.approvalRole(label) else { return (label, nil) }
        return (PromptWording.answer(known.role, t), known.showLabel ? label : nil)
    }
}

/// The first sign-in of an agent: only the browser matters. The program's terminal stays out of sight (one click
/// away for those who want it); a code the browser shows can be pasted here; the sheet closes once it is done.
private struct SignInSheet: View {
    @ObservedObject var session: AgentSession
    let name: String
    let close: () -> Void
    @State private var code = ""
    @State private var showCode = false
    @State private var showOutput = false

    var body: some View {
        let link = AgentSession.signInLink(session.screenText())
        VStack(spacing: 16) {
            MochiAvatar(key: AppState.shared.agents.agent(session.agentID)?.avatar ?? MochiLook.coordinator.key, size: 72, working: true)
            VStack(spacing: 6) {
                Text(t("Sign in in your browser", "Melde dich im Browser an")).font(.system(size: 20, weight: .bold))
                Text(t("A browser window has opened. Sign in there with your \(session.provider == .claude ? "Claude" : "ChatGPT") subscription and confirm. \(name) starts by itself afterwards.",
                       "Ein Browserfenster hat sich geöffnet. Melde dich dort mit deinem \(session.provider == .claude ? "Claude" : "ChatGPT")-Abo an und bestätige. \(name) startet danach von selbst."))
                    .font(.system(size: 13.5)).foregroundStyle(Desk.dim).multilineTextAlignment(.center).lineSpacing(2.5)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text(t("Waiting for your sign-in …", "Warte auf deine Anmeldung …")).font(.system(size: 12.5)).foregroundStyle(Desk.faint)
            }
            HStack(spacing: 10) {
                if let link {
                    Button(t("Open the browser again", "Browser erneut öffnen")) { NSWorkspace.shared.open(link) }.buttonStyle(.pill)
                }
                Button(showCode ? t("Hide code field", "Codefeld ausblenden") : t("The browser shows a code", "Der Browser zeigt einen Code")) {
                    withAnimation(.easeOut(duration: 0.15)) { showCode.toggle() }
                }.buttonStyle(.pill)
            }
            if showCode {
                HStack(spacing: 8) {
                    TextField(t("Paste the code here", "Code hier einfügen"), text: $code).textFieldStyle(.plain).font(.system(size: 13, design: .monospaced))
                        .padding(.horizontal, 12).frame(height: 36).field(10).onSubmit(sendCode)
                    Button(t("Send", "Senden"), action: sendCode).buttonStyle(.primaryPill).disabled(code.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
            if showOutput {
                SessionTerminal(session: session).frame(height: 220).clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            HStack {
                Button(showOutput ? t("Hide program output", "Programmausgabe ausblenden") : t("Show program output", "Programmausgabe zeigen")) {
                    withAnimation(.easeOut(duration: 0.15)) { showOutput.toggle() }
                }
                .buttonStyle(.press).font(.system(size: 12)).foregroundStyle(Desk.faint)
                Spacer()
                Button(t("Close", "Schließen"), action: close).buttonStyle(.pill).keyboardShortcut(.cancelAction)
            }
        }
        .padding(24).frame(width: 520).background(Desk.dialog)
        // Done in the browser: the sheet goes by itself.
        .onChange(of: session.needsLogin) { _, waiting in if !waiting { close() } }
    }

    private func sendCode() {
        session.enterSignInCode(code)
        code = ""
    }
}

/// Tells in the chat when a session cannot work: sign-in needed or failed at start. One sentence on what is
/// wrong and one button that fixes it; the program's own output only on request.
private struct SessionNotice: View {
    @ObservedObject var session: AgentSession
    let name: String
    let restart: () -> Void
    let openSettings: () -> Void
    @State private var details = false
    /// The sign-in runs in the client's terminal; it opens here, in a sheet, only while it is needed.
    @State private var signIn = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { notice }
            .onAppear { if session.needsLogin { signIn = true } }
            .onChange(of: session.needsLogin) { _, needed in signIn = needed }
            .sheet(isPresented: $signIn) { SignInSheet(session: session, name: name) { signIn = false } }
    }

    @ViewBuilder private var notice: some View {
        if session.needsLogin {
            card("person.crop.circle.badge.exclamationmark", t("\(name) is waiting for your sign-in", "\(name) wartet auf deine Anmeldung"),
                 t("Sign in with your plan in the browser window that just opened.",
                   "Melde dich im Browserfenster, das sich gerade geöffnet hat, mit deinem Abo an."),
                 button: (t("Show sign-in", "Anmeldung zeigen"), { signIn = true }), output: nil)
        } else if !session.isRunning, session.failed, session.clientError == nil, !(session.usage.historyPath.map(FileManager.default.fileExists(atPath:)) ?? false) {
            let output = session.screenText(lines: 6)
            if Self.programMissing(output) {
                card("exclamationmark.triangle.fill", t("\(name) could not start", "\(name) konnte nicht starten"),
                     t("The program \(name) runs on is not installed on this Mac yet.", "Das Programm, mit dem \(name) arbeitet, ist auf diesem Mac noch nicht installiert."),
                     button: (t("Set it up", "Einrichten"), openSettings), output: output)
            } else {
                card("exclamationmark.triangle.fill", t("\(name) could not start", "\(name) konnte nicht starten"),
                     t("Something went wrong at the start; trying again usually helps.", "Beim Start ist etwas schiefgegangen; ein neuer Versuch hilft meistens."),
                     button: (t("Try again", "Erneut versuchen"), restart), output: output)
            }
        }
    }

    /// The launcher says so in its own words when the client is missing (see launcher.run).
    static func programMissing(_ output: String) -> Bool {
        let lower = output.lowercased()
        return lower.contains("is not installed") || lower.contains("nicht installiert")
    }

    private func card(_ symbol: String, _ title: String, _ text: String, button: (String, () -> Void), output: String?) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: symbol).font(.system(size: 14, weight: .semibold)).foregroundStyle(Desk.warning)
                    .frame(width: 34, height: 34).background(Desk.warning.opacity(0.15), in: Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.system(size: 14.5, weight: .semibold))
                    Text(text).font(.system(size: 13)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                }
            }
            HStack(spacing: 14) {
                Button(button.0, action: button.1).buttonStyle(.primaryPill)
                if let output, !output.isEmpty {
                    Button(details ? t("Hide details", "Details ausblenden") : t("Details", "Details")) {
                        withAnimation(.easeOut(duration: 0.15)) { details.toggle() }
                    }.buttonStyle(.press).font(.system(size: 12)).foregroundStyle(Desk.faint)
                }
            }
            if details, let output, !output.isEmpty {
                Text(output).font(.system(size: 12, design: .monospaced)).foregroundStyle(Desk.text.opacity(0.8)).lineLimit(8).textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 12).padding(.vertical, 10)
                    .background(Desk.canvas.opacity(0.6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .padding(18).frame(maxWidth: 560, alignment: .leading)
        .background(Desk.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

/// The agent's program is too old for its model: said by the program itself (console or chat) or known from the
/// table of minimum versions. One card with the update; after it the session starts again.
private struct OutdatedNotice: View {
    let agent: Agent
    let session: AgentSession?
    @EnvironmentObject private var manager: SessionManager
    @EnvironmentObject private var agents: AgentStore
    @EnvironmentObject private var transcript: TranscriptStore
    @ObservedObject private var updater = ClientUpdater.shared

    var body: some View {
        if let session { Watched(session: session) { card(error: $0) } } else { card(error: nil) }
    }

    /// Reads the session's console error as it appears.
    private struct Watched<Content: View>: View {
        @ObservedObject var session: AgentSession
        @ViewBuilder let content: (String?) -> Content
        var body: some View { content(session.clientError) }
    }

    @ViewBuilder private func card(error: String?) -> some View {
        let running = agent.running
        // Only the newest answer counts: an error that a later answer followed is over.
        let last = transcript.bubbles.last { $0.kind == .agent }.flatMap { Self.isClientError($0) ? $0.plain : nil }
        let text = [error, last].compactMap { $0 }.joined(separator: "\n")
        if let outdated = updater.outdated(running.provider, model: running.model, errorText: text.isEmpty ? nil : text) {
            ClientUpdateCard(outdated: outdated, models: models(running, outdated: outdated), pickModel: { pick($0) },
                             restart: { manager.restart(agents.agent(agent.id) ?? agent, afterUpdate: true) })
        }
    }

    /// Models the installed version can run, other than the current one.
    private func models(_ running: Agent, outdated: OutdatedClient) -> [(id: String, label: String)] {
        guard outdated.provider == running.provider else { return [] }
        let installed = outdated.installed ?? updater.versions[running.provider]
        // Without a known version nothing can be promised; the short names are left out, they follow the newest model.
        guard let installed else { return [] }
        let supported = ClientCheck.supported(running.provider, installed: installed, account: running.account).filter { $0 != running.model }
        // Claude's short names follow the newest model, which may need a newer version again: only exact models.
        return (running.provider == .claude ? supported.filter { $0.hasPrefix("claude-") } : supported)
            .map { ($0, running.provider.label(for: $0, account: running.account)) }
    }

    private func pick(_ model: String) {
        agents.update(agent.id) { $0.model = model }
        manager.restart(agents.agent(agent.id) ?? agent)
    }

    /// Only the client's own error note counts; an answer of the model that explains or quotes such an error stays a
    /// normal, readable message and raises no card.
    static func isClientError(_ bubble: Bubble) -> Bool {
        bubble.kind == .agent && bubble.synthetic && bubble.plain.contains("newer is required")
            && ClientCheck.reported(in: bubble.plain, provider: .claude) != nil
    }
}

/// An agent at its plan's limit: the question whether it goes on with another plan, and while it does, one line
/// saying so with a way back (StandIn.swift). The question names the plan and company that would get the chat, and
/// what exactly goes there, before anything is sent.
private struct StandInNotice: View {
    let agent: Agent
    @EnvironmentObject private var manager: SessionManager
    @State private var always = false

    var body: some View {
        if let offer = manager.limitOffers[agent.id] {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "gauge.with.needle.fill").font(.system(size: 14, weight: .semibold)).foregroundStyle(Desk.warning)
                        .frame(width: 34, height: 34).background(Desk.warning.opacity(0.15), in: Circle())
                    VStack(alignment: .leading, spacing: 3) {
                        Text(t("\(offer.from) has reached its limit", "\(offer.from) ist am Limit")).font(.system(size: 14.5, weight: .semibold))
                        Text(offer.text(agent: agent.name)).font(.system(size: 13)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                    }
                }
                HStack(spacing: 10) {
                    Button(t("Go on with \(offer.to)", "Mit \(offer.to) weitermachen")) {
                        Task { await manager.useStandIn(agent.id, offer: offer, always: always) }
                    }.buttonStyle(.primaryPill)
                    Button(t("Wait", "Warten")) { manager.declineStandIn(agent.id) }.buttonStyle(.pill)
                }
                // Switching on its own never goes to another company: the box is offered only within one program.
                if offer.plan.provider == offer.source.provider {
                    Toggle(t("From now on, switch to another plan of the same program without asking (all squads)",
                             "Ab jetzt ohne Nachfrage zu einem anderen Abo desselben Programms wechseln (alle Squads)"), isOn: $always)
                        .toggleStyle(.checkbox).font(.system(size: 12.5)).foregroundStyle(Desk.dim)
                }
            }
            .padding(18).frame(maxWidth: 560, alignment: .leading)
            .background(Desk.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        } else if let standIn = agent.standIn {
            let own = manager.planName(.init(provider: agent.provider, account: manager.effectiveAccount(agent)))
            let other = manager.planName(.init(provider: standIn.provider, account: standIn.account))
            HStack(spacing: 10) {
                Image(systemName: "arrow.triangle.swap").font(.system(size: 12, weight: .semibold)).foregroundStyle(Desk.dim)
                Text(t("Working with \(other) while \(own) is at its limit", "Arbeitet mit \(other), solange \(own) am Limit ist")
                     + (standIn.until.map { " · " + t("back \(LimitStore.when($0.timeIntervalSince1970))", "zurück \(LimitStore.when($0.timeIntervalSince1970))") } ?? "")
                     + " · " + t("Routines keep using \(own).", "Routinen nutzen weiter \(own)."))
                    .font(.system(size: 12.5)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Button(t("Back now", "Jetzt zurück")) { Task { await manager.returnToOwnPlan(agent.id, asked: true) } }
                    .buttonStyle(.pill).disabled(manager.switching.contains(agent.id))
            }
            .padding(.horizontal, 14).padding(.vertical, 10).frame(maxWidth: 560, alignment: .leading)
            .background(Desk.card.opacity(0.6), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .accessibilityElement(children: .combine)
        }
    }

}

private struct EmptyChat: View {
    let agent: Agent
    let suggest: (String) -> Void
    @State private var hovered: String?

    /// For a permanent agent's empty chat; Mochi's own empty chat has its own words in `body`.
    private var examples: [(symbol: String, text: String)] {
        [("hand.wave", t("Introduce yourself briefly and tell me what you can help with.", "Stell dich kurz vor und sag mir, wobei du helfen kannst.")),
         ("folder", t("Look at the squad's folder and summarise it in five sentences.", "Sieh dir den Ordner des Squads an und fasse ihn in fünf Sätzen zusammen.")),
         ("lightbulb", t("Suggest three tasks you could take on.", "Schlag mir drei Aufgaben vor, die du übernehmen könntest."))]
    }

    var body: some View {
        if agent.isCoordinator {
            // Clean: Mochi and one sentence; the user simply writes.
            VStack(spacing: 10) {
                MochiAvatar(key: agent.avatar, size: 88, working: true)
                Text(agent.name).font(.system(size: 22, weight: .semibold)).padding(.top, 6)
                Text(t("Just write what you need. \(agent.name) does it, and gets helpers for the bigger things.",
                       "Schreib einfach, was du brauchst. \(agent.name) erledigt es und holt sich für Größeres Helfer."))
                    .font(.system(size: 14)).foregroundStyle(Desk.dim).multilineTextAlignment(.center)
            }.frame(maxWidth: 460).frame(maxWidth: .infinity).padding(.top, 80)
        } else {
            examplesView
        }
    }

    private var examplesView: some View {
        VStack(spacing: 0) {
            MochiAvatar(key: agent.avatar, size: 88)
            Text(agent.name).font(.system(size: 22, weight: .semibold)).padding(.top, 14)
            Text(agent.instructions.isEmpty ? agent.jobTitle : agent.instructions)
                .font(.system(size: 14)).foregroundStyle(Desk.dim).multilineTextAlignment(.center).lineLimit(3).padding(.top, 4)
            // Suggestions as a calm list: same width, left-aligned, one click takes the text.
            VStack(spacing: 0) {
                ForEach(Array(examples.enumerated()), id: \.element.text) { index, example in
                    if index > 0 { Rectangle().fill(Desk.rule).frame(height: 1).padding(.leading, 44) }
                    Button { suggest(example.text) } label: {
                        HStack(spacing: 12) {
                            Image(systemName: example.symbol).font(.system(size: 13)).foregroundStyle(Desk.dim).frame(width: 20)
                            Text(example.text).font(.system(size: 13.5)).foregroundStyle(Desk.text).lineLimit(1)
                            Spacer(minLength: 8)
                            Image(systemName: "arrow.up.left").font(.system(size: 11, weight: .medium)).foregroundStyle(Desk.faint)
                        }
                        .padding(.horizontal, 14).frame(height: 44)
                        .background(hovered == example.text ? Desk.pillSelected.opacity(0.5) : .clear)
                        .contentShape(Rectangle())
                    }.buttonStyle(.press).onHover { hovered = $0 ? example.text : (hovered == example.text ? nil : hovered) }
                }
            }
            .background(Desk.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Desk.edge) }
            .padding(.top, 26)
        }.frame(maxWidth: 460).frame(maxWidth: .infinity).padding(.top, 80)
    }
}

/// Input: writes to the running session or starts a new one.
private struct Composer: View {
    let agent: Agent
    @Binding var draft: String
    @EnvironmentObject private var manager: SessionManager
    @EnvironmentObject private var nav: Navigation
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var agents: AgentStore
    @State private var hint: String?
    /// Files that go along with the next message.
    @State private var files = [URL]()
    @FocusState private var focused: Bool

    private var empty: Bool { draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && files.isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let hint { Text(hint).font(.system(size: 12.5)).foregroundStyle(Desk.dim).padding(.horizontal, 20) }
            VStack(alignment: .leading, spacing: 6) {
                if !files.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(files, id: \.self) { file in
                                AttachmentPreview(file: file, compact: true)
                                    .overlay(alignment: .topTrailing) {
                                        Button { files.removeAll { $0 == file } } label: {
                                            Image(systemName: "xmark").font(.system(size: 8, weight: .bold)).foregroundStyle(.white)
                                                .frame(width: 16, height: 16).background(Color.black.opacity(0.75), in: Circle())
                                        }.buttonStyle(.press).offset(x: 5, y: -5).help(t("Remove attachment", "Anhang entfernen"))
                                    }
                            }
                        }.padding(.horizontal, 4).padding(.top, 6)
                    }
                }
                HStack(alignment: .bottom, spacing: 8) {
                    Button { files += Attachments.choose().filter { !files.contains($0) } } label: { RoundGlyph(name: "paperclip") }
                        .buttonStyle(.press).help(t("Attach images or files", "Bilder oder Dateien anhängen")).accessibilityLabel(t("Attach images or files", "Bilder oder Dateien anhängen"))
                    TextField(t("Message \(agent.name)", "Nachricht an \(agent.name)"), text: $draft, axis: .vertical)
                        .textFieldStyle(.plain).lineLimit(1...6).font(.system(size: 15)).focused($focused).onSubmit(send)
                        .padding(.vertical, 8).frame(minWidth: 110, minHeight: 34).layoutPriority(1)
                    MicControl(draft: $draft, project: agent.project,
                               conversation: WhiteboardMode.board(nav, in: URL(fileURLWithPath: agent.project)) != nil,
                               conversing: { [nav, agent] in WhiteboardMode.board(nav, in: URL(fileURLWithPath: agent.project)) != nil }, send: send,
                               answersDeskTaps: true)
                    Button(action: send) { SendGlyph() }.buttonStyle(.press)
                        .keyboardShortcut(.return, modifiers: .command).disabled(empty).accessibilityLabel(t("Send", "Senden"))
                }
            }
            .composerCapsule()
            // Files and pictures can also be dragged onto the input field: a file, or a picture without a file of its
            // own (the screenshot preview in the corner of the screen), which is kept as a file first.
            .onDrop(of: ComposerDrop.types, isTargeted: nil) { providers in
                ComposerDrop.take(providers) { found in files += found.filter { !files.contains($0) } }
                return true
            }
        }.frame(maxWidth: 960).padding(.horizontal, 24).padding(.top, 6).padding(.bottom, 24).frame(maxWidth: .infinity)
        // A file dropped onto the text itself arrives as its path: it becomes an attachment, not text.
        .onChange(of: draft) { old, new in
            let (text, found) = ComposerDrop.paths(in: new, before: old)
            guard !found.isEmpty else { return }
            files += found.filter { !files.contains($0) }
            draft = text
        }
        // A desk tap on "Show Mochi the screen": the screenshot waits here with a question, ready to send.
        .onReceive(DeskTapCenter.shared.attachRequest) { shot in
            guard !files.contains(shot) else { return }
            files.append(shot)
            if draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { draft = t("What's going on here?", "Was ist hier los?") }
            focused = true
        }
        .onAppear { if files.isEmpty { files = ComposerDrafts.files[agent.id] ?? [] } }
        .onChange(of: files) { _, picked in ComposerDrafts.files[agent.id] = picked.isEmpty ? nil : picked }
    }

    private func send() {
        guard !empty else { return }
        hint = nil
        // "I'll show you", "watch me": the start card of "Show me" instead of a message.
        // "kompakt", "fass den Chat zusammen": the chat is summed up and goes on fresh, instead of a message.
        if files.isEmpty, CompactHint.isCue(draft) {
            draft = ""
            hint = t("Summing up the chat …", "Fasse den Chat zusammen …")
            Task { hint = await manager.compact(agent) }
            return
        }
        if files.isEmpty, DemoCenter.isCue(draft), DemoCenter.shared.canStart(agent.id) { draft = ""; DemoCenter.shared.begin(agent, settings: settings, agents: agents); return }
        let text: String
        do {
            let staged = try Attachments.stage(files, in: URL(fileURLWithPath: agent.project))
            // Typed by the user: it may never pass for a header of the app (squad chat, messenger, app cue).
            // With the whiteboard open, the message names it, so the agent draws along.
            let typed = WhiteboardMode.prepare(draft.trimmingCharacters(in: .whitespacesAndNewlines), project: URL(fileURLWithPath: agent.project), nav: nav)
            text = RelayedMessage.neutral(Attachments.message(typed, files: staged))
            // From here on the copies are in the project; the text carries the references in case sending has to wait.
            if !files.isEmpty { files = []; draft = text }
        } catch { hint = error.localizedDescription; return }
        if manager.liveSession(for: agent.id) != nil {
            // Shown at once in the chat; it goes in now or, if the input is not free yet, as soon as it is.
            manager.post(text, to: agent.id)
            draft = ""
            return
        }
        do {
            try manager.launch(agent, task: text, parentChat: manager.resumableChat(for: agent))
            draft = ""
        } catch { manager.report(error) { send() } }
    }
}

/// The client's real terminal.
struct SessionTerminal: NSViewRepresentable {
    let session: AgentSession
    func makeNSView(context: Context) -> LocalProcessTerminalView {
        let view = session.terminal
        DispatchQueue.main.async { view.window?.makeFirstResponder(view) }
        return view
    }
    func updateNSView(_ nsView: LocalProcessTerminalView, context: Context) {}
}

/// Files and pictures dropped onto the message field.
enum ComposerDrop {
    static let types: [UTType] = [.fileURL, .png, .jpeg, .tiff, .heic, .image]

    /// The files in a drop; a picture that comes as data only is written to a file of its own first.
    @MainActor static func take(_ providers: [NSItemProvider], add: @escaping @MainActor ([URL]) -> Void) {
        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                _ = provider.loadObject(ofClass: URL.self) { url, _ in
                    guard let url, url.isFileURL, !url.hasDirectoryPath else { return }
                    Task { @MainActor in add([url]) }
                }
                continue
            }
            guard let type = [UTType.png, .jpeg, .heic, .tiff, .image].first(where: { provider.hasItemConformingToTypeIdentifier($0.identifier) }) else { continue }
            provider.loadDataRepresentation(forTypeIdentifier: type.identifier) { data, _ in
                guard let data, data.count <= Attachments.maxBytes else { return }
                let name = (provider.suggestedName ?? t("Picture", "Bild")) + "." + (type.preferredFilenameExtension ?? "png")
                let folder = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-drop-" + UUID().uuidString, isDirectory: true)
                guard (try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)) != nil else { return }
                let file = folder.appendingPathComponent(name.replacingOccurrences(of: "/", with: "-"))
                guard (try? data.write(to: file)) != nil else { return }
                Task { @MainActor in add([file]) }
            }
        }
    }

    /// Paths of existing files that were just put into the text (a drop onto the field): taken out of the text.
    static func paths(in text: String, before: String) -> (text: String, files: [URL]) {
        guard text.count > before.count else { return (text, []) }
        var found = [URL](), rest = text
        let pattern = #"(file://[^\s]+|(?:/(?:private/)?var/folders|/Users|/Volumes|/tmp)/[^\n]+?\.(?:png|jpe?g|heic|gif|tiff?|pdf|txt|md|csv|docx?|xlsx?|pptx?|zip|mov|mp4))"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return (text, []) }
        for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).reversed() {
            guard let range = Range(match.range, in: text) else { continue }
            let raw = String(text[range])
            // Only what is new in the field: a path the user typed or pasted earlier stays text.
            guard !before.contains(raw) else { continue }
            let url = raw.hasPrefix("file://") ? URL(string: raw) : URL(fileURLWithPath: raw)
            guard let url, url.isFileURL, FileManager.default.fileExists(atPath: url.path), !url.hasDirectoryPath else { continue }
            found.insert(url, at: 0)
            rest.removeSubrange(Range(match.range, in: rest)!)
        }
        return (rest.trimmingCharacters(in: .whitespacesAndNewlines), found)
    }
}


/// Near the end of the chat's room: one quiet line, "the chat is getting long", with a link to sum it up. No gauge,
/// no numbers; below the limit nothing shows. The clients also sum up by themselves when the room runs out, and
/// writing "kompakt" in the chat does the same (isCue).
struct CompactHint: View {
    let agent: Agent
    let usage: Usage
    @EnvironmentObject private var manager: SessionManager
    @State private var problem: String?

    static let threshold: Double = 80

    /// The whole message is one of these (any case, without punctuation).
    static func isCue(_ text: String) -> Bool {
        let plain = text.lowercased().replacingOccurrences(of: #"[^\p{L}\p{N}/ ]+"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces)
        return ["kompakt", "kompaktieren", "compact", "/compact", "chat zusammenfassen", "fass den chat zusammen",
                "fasse den chat zusammen", "chat aufräumen", "räum den chat auf", "summarize the chat", "summarise the chat",
                "sum up the chat", "tidy up"].contains(plain)
    }

    var body: some View {
        let busy = manager.compacting.contains(agent.id)
        // The one Mochi never asks to be tidied up: its chat sums itself up, and says so in one line while it does.
        // (SessionManager.compactFullChats, in a quiet moment). Only a chat that is almost at its end still offers the
        // button, in case that quiet moment never came.
        let own = agent.isCoordinator && (usage.percent ?? 0) < 96
        if busy || (usage.percent ?? 0) >= Self.threshold {
            HStack(spacing: 8) {
                if busy {
                    ProgressView().controlSize(.mini)
                    Text(agent.isCoordinator ? t("\(agent.name) is tidying up its notes; the chat goes on in a moment …", "\(agent.name) ordnet kurz seine Notizen, gleich geht es weiter …")
                                             : t("Summing up the chat …", "Fasse den Chat zusammen …"))
                } else if own {
                    Color.clear.frame(height: 1)
                } else {
                    Text(problem ?? t("The chat is getting long.", "Der Chat wird lang."))
                    Button(t("Sum it up", "Zusammenfassen")) {
                        problem = nil
                        Task { problem = await manager.compact(agent) }
                    }
                    .buttonStyle(.plain).foregroundStyle(Desk.accent)
                    .help(t("Sums the chat up in a few lines and goes on fresh; the old chat stays under “More chats”.",
                            "Fasst den Chat in ein paar Zeilen zusammen und macht frisch weiter; der alte Chat bleibt unter „Weitere Chats“."))
                }
            }
            .font(.system(size: 12.5)).foregroundStyle(Desk.dim)
            .frame(maxWidth: .infinity, alignment: .center).padding(.vertical, own && !busy ? 0 : 6)
        }
    }
}

/// Under the coordinator's chat: the helpers it started, while they work or wait for the user. The squad one watches
/// without having to manage it; a click opens a helper's own chat.
struct HelperStrip: View {
    let project: URL
    @EnvironmentObject private var manager: SessionManager
    @EnvironmentObject private var nav: Navigation

    var body: some View {
        let helpers = manager.helpersWithSessions(in: project)
        if !helpers.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(helpers, id: \.agent.id) { helper in
                    HelperLine(agent: helper.agent, session: helper.session) { nav.selection = .agent(helper.agent.id) }
                }
            }
            .frame(maxWidth: 720, alignment: .leading).frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// One helper at work: its mochi, name and role, and what it is doing right now. Shown only while it works or asks.
private struct HelperLine: View {
    let agent: Agent
    @ObservedObject var session: AgentSession
    let open: () -> Void
    @State private var doing: String?
    @State private var hovered = false
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        let asking = session.prompt != nil
        if session.isRunning, asking {
            // A helper's question is answered right here, in Mochi's chat: nobody has to go looking for it.
            PromptCard(session: session, name: agent.name, openConsole: nil)
        }
        if session.isRunning, session.working || asking {
            Button(action: open) {
                HStack(spacing: 10) {
                    MochiAvatar(key: agent.avatar, size: 24, working: session.working && !still)
                    (Text(agent.name).font(.system(size: 13, weight: .semibold)).foregroundColor(Desk.text)
                     + Text("  " + agent.jobTitle).font(.system(size: 12.5)).foregroundColor(Desk.dim)).lineLimit(1).fixedSize()
                    if asking {
                        Label(t("Waiting for your OK", "Wartet auf deine Freigabe"), systemImage: "hand.raised.fill")
                            .font(.system(size: 11.5, weight: .semibold)).foregroundStyle(Desk.onDanger)
                            .padding(.horizontal, 8).frame(height: 20).background(Desk.warning, in: Capsule()).fixedSize()
                    } else {
                        Text(doing ?? t("is working …", "arbeitet …")).font(.system(size: 12.5)).foregroundStyle(Desk.faint)
                            .lineLimit(1).truncationMode(.tail)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").font(.system(size: 9.5, weight: .semibold)).foregroundStyle(Desk.dim).opacity(hovered ? 1 : 0)
                }
                .padding(.horizontal, 10).frame(height: 36)
                .background(hovered ? Desk.hover : Color.clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .contentShape(Rectangle())
            }
            .buttonStyle(.press)
            .onHover { hovered = $0 }
            .help(t("Open \(agent.name)'s chat", "Chat von \(agent.name) öffnen"))
            .accessibilityLabel(agent.name + ", " + agent.jobTitle)
            .accessibilityValue(asking ? t("waits for your OK", "wartet auf deine Freigabe") : (doing ?? t("is working", "arbeitet")))
            // What it is doing, in plain words, read from its history every few seconds while it works.
            .task(id: session.id) {
                while !Task.isCancelled {
                    let path = session.usage.historyPath
                    let now = await Task.detached { Activity.describe(historyPath: path) }.value
                    if now != doing { doing = now }
                    try? await Task.sleep(for: .seconds(3))
                }
            }
            .transition(.opacity)
        }
    }
}
