import SwiftUI

/// The squad chat of a project: the user brings in agents with @name (or a whole group with @group), and they answer
/// for everyone to see. Groups have no chat of their own.
struct TeamChat: View {
    let project: URL
    @Binding var showRail: Bool
    @Environment(\.openOnBoard) private var openOnBoard
    @EnvironmentObject private var agents: AgentStore
    @EnvironmentObject private var team: TeamLog
    @EnvironmentObject private var manager: SessionManager
    @EnvironmentObject private var nav: Navigation
    @ObservedObject private var pulse = Pulse.shared
    @State private var draft = ""
    @FocusState private var focused: Bool

    /// The coordinator comes first: it answers when nobody is addressed.
    private var members: [Agent] { agents.agents(in: project).sorted { $0.isCoordinator && !$1.isCoordinator } }
    private var typing: [String] { manager.teamTyping[project.path] ?? [] }

    var body: some View {
        VStack(spacing: 0) {
            ChatHeader(showRail: $showRail) {
                GlassPill {
                    GroupAvatar(keys: members.prefix(3).map(\.avatar), size: 30, round: true)
                    Text(t("Squad \(project.lastPathComponent)", "Squad \(project.lastPathComponent)")).font(.system(size: 15, weight: .medium)).lineLimit(1)
                    if !typing.isEmpty {
                        Text(typingText(typing))
                            .font(.system(size: 12)).foregroundStyle(Desk.success).lineLimit(1)
                    }
                }
            } trailing: { WhiteboardButton(project: project) }
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        if team.hasEarlier {
                            Button(t("Load earlier messages", "Frühere Nachrichten laden")) { team.loadEarlier() }
                                .buttonStyle(.pill).frame(maxWidth: .infinity).padding(.bottom, 10)
                        }
                        if team.lines.isEmpty { intro }
                        ForEach(Array(team.lines.enumerated()), id: \.element.id) { index, line in
                            let head = index == 0 || team.lines[index - 1].from != line.from || team.lines[index - 1].kind != line.kind
                            TeamLineView(line: line, agent: author(of: line), names: members.map(\.name), head: head, project: project)
                                .equatable()
                                .messageMenu(line.text, routineAgent: line.kind == .user ? routineAgent(for: line.text)?.id : nil,
                                             routineNote: line.kind == .user ? routineNote(for: line.text) : nil)
                                .padding(.top, head ? 14 : 4)
                                .arrive(born: line.date)
                        }
                        ForEach(manager.teamPrompts(project: project)) { session in
                            PromptCard(session: session, name: agents.agent(session.agentID)?.name ?? "Agent").padding(.top, 12)
                        }
                        ForEach(manager.watcherProposals.filter { $0.project == project.path }) { WatcherCard(proposal: $0).padding(.top, 12) }
                        ForEach(manager.settingProposals.filter { $0.project == project.path }) { SettingCard(proposal: $0).padding(.top, 12) }
                        if let plan = manager.planProposal, plan.project == project.path { SendingPlanCard(proposal: plan).padding(.top, 12) }
                        ForEach(pulse.ideas.filter { $0.project == project.path }) { idea in
                            IdeaCard(idea: idea, coordinator: members.first(where: \.isCoordinator)?.name ?? "Mochi").padding(.top, 12).rise(0, distance: 10)
                        }
                        if !typing.isEmpty { TypingBubble(name: typing[0]).padding(.top, 10).rise(0, distance: 6) }
                        Color.clear.frame(height: 1).id("end")
                    }.frame(maxWidth: 960, alignment: .leading).padding(.horizontal, 24).padding(.vertical, 18).frame(maxWidth: .infinity)
                }
                .defaultScrollAnchor(.bottom)
                // A new last line, not earlier ones loaded at the top (those keep the reader where they are).
                .onChange(of: team.lines.last?.id) { _, _ in
                    // A file a fresh agent message names goes on the whiteboard.
                    if let last = team.lines.last, last.kind == .agent, Date().timeIntervalSince(last.date) < 15 {
                        BoardAutoOpen.consider(FileMentions.candidates(in: last.text), bases: [project], opener: openOnBoard)
                    }
                    proxy.scrollTo("end", anchor: .bottom)
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(150))
                        proxy.scrollTo("end", anchor: .bottom)
                    }
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(members) { chip("@" + $0.name, avatar: $0.avatar, job: $0.jobTitle) }
                        // "@Facebook" brings in the whole group.
                        // Only groups whose name calls nobody else (an older group named like an agent or "all" calls nobody).
                        ForEach(agents.groups(in: project).filter { group in !AgentStore.unusable(group) && !members.contains { AgentStore.clash($0.name, group) } },
                                id: \.self) { chip("@" + $0, avatar: nil, job: t("Group", "Gruppe")) }
                        if members.count > 1 { chip(t("@all", "@alle"), avatar: nil, job: nil) }
                    }.padding(.horizontal, 4)
                }
                HStack(alignment: .bottom, spacing: 10) {
                    RoundGlyph(name: "at").accessibilityHidden(true)
                    TextField(t("Message the squad, @name brings in an agent", "Nachricht an den Squad, @Name holt einen Agenten dazu"), text: $draft, axis: .vertical)
                        .textFieldStyle(.plain).lineLimit(1...6).font(.system(size: 15)).focused($focused).onSubmit(send)
                        .padding(.vertical, 8).frame(minWidth: 110, minHeight: 34).layoutPriority(1)
                    MicControl(draft: $draft, project: project.path, conversation: WhiteboardMode.board(nav, in: project) != nil,
                               conversing: { [nav, project] in WhiteboardMode.board(nav, in: project) != nil }, send: send)
                    Button(action: send) { SendGlyph() }.buttonStyle(.press).keyboardShortcut(.return, modifiers: .command)
                        .accessibilityLabel(t("Send", "Senden"))
                        .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || members.isEmpty)
                }.composerCapsule()
            }.frame(maxWidth: 960).padding(.horizontal, 24).padding(.top, 6).padding(.bottom, 24).frame(maxWidth: .infinity)
        }.background(Desk.canvas)
        .environment(\.projectFolder, project)
        // What the user typed and did not send stays with its squad while they look at other chats.
        .onAppear { if draft.isEmpty { draft = ComposerDrafts.squads[project.path] ?? "" } }
        .onChange(of: draft) { _, text in ComposerDrafts.squads[project.path] = text.isEmpty ? nil : text }
        .onChange(of: project) { _, folder in draft = ComposerDrafts.squads[folder.path] ?? "" }
    }

    /// Who would do this task again: the one agent it names, otherwise the coordinator (who answers when nobody is
    /// named, and who hands out a task for several).
    private func routineAgent(for text: String) -> Agent? {
        let named = members.filter { !$0.isCoordinator && Mention.contains(text, $0.name) }
        return named.count == 1 && !addressesMany(text) ? named[0] : members.first
    }

    /// A task for a group or for everyone: a routine runs with one agent, so the form says who that is.
    private func routineNote(for text: String) -> String? {
        let named = members.filter { !$0.isCoordinator && Mention.contains(text, $0.name) }
        guard named.count > 1 || addressesMany(text), let lead = members.first else { return nil }
        let names = named.map(\.name).joined(separator: ", ")
        return t("This message went to \(names.isEmpty ? "several agents" : names). A routine runs with one agent: this one is for \(lead.name), who hands the work out. For another agent, save the task from that agent's chat.",
                 "Diese Nachricht ging an \(names.isEmpty ? "mehrere Agenten" : names). Eine Routine läuft mit einem Agenten: diese ist für \(lead.name), der die Arbeit verteilt. Für einen anderen Agenten speicherst du den Auftrag aus dessen Chat.")
    }

    /// "@all" or a group's name.
    private func addressesMany(_ text: String) -> Bool {
        let groups = Set(members.compactMap(\.group))
        return (Mention.everyone + groups).contains { Mention.contains(text, $0) }
    }

    /// The agent that wrote a line: by its id, or by name for lines from before ids were stored.
    private func author(of line: TeamLine) -> Agent? {
        if let id = line.agent { return members.first { $0.id == id } }
        return members.first { $0.name == line.from }
    }

    @ViewBuilder private var intro: some View {
        if members.isEmpty {
            // A new squad gets its coordinator in a moment; until then there is nobody to write to.
            VStack(spacing: 12) {
                ProgressView().controlSize(.small)
                Text(t("Your Mochi is joining this squad", "Dein Mochi kommt gleich in diesen Squad")).font(.system(size: 17, weight: .semibold))
                Text(t("This squad has no agent yet. You can write already; sending works as soon as your Mochi is here.",
                       "Dieser Squad hat noch keinen Agenten. Du kannst schon schreiben; senden geht, sobald dein Mochi da ist."))
                    .font(.system(size: 14)).foregroundStyle(Desk.dim).multilineTextAlignment(.center)
            }.frame(maxWidth: 460).frame(maxWidth: .infinity).padding(.top, 110)
        } else {
            greeting
        }
    }

    private var greeting: some View {
        VStack(spacing: 12) {
            HStack(spacing: -8) { ForEach(members.prefix(4)) { MochiAvatar(key: $0.avatar, size: 44) } }
            Text(t("Just start typing", "Schreib einfach los")).font(.system(size: 17, weight: .semibold))
            Text(t("Without a mention, \(members.first?.name ?? "your Mochi") answers. With @name you bring in a specific agent, with @all the whole squad. Everyone knows the conversation and can bring in colleagues.",
                   "Ohne Anrede antwortet \(members.first?.name ?? "dein Mochi"). Mit @Name holst du einen bestimmten Agenten dazu, mit @alle den ganzen Squad. Jeder kennt den Verlauf und kann selbst Kollegen einbeziehen."))
                .font(.system(size: 14)).foregroundStyle(Desk.dim).multilineTextAlignment(.center)
        }.frame(maxWidth: 460).frame(maxWidth: .infinity).padding(.top, 110)
    }

    private func chip(_ mention: String, avatar: String?, job: String?) -> some View {
        Button {
            if !Mention.contains(draft, String(mention.dropFirst())) { draft = mention + " " + draft }
            focused = true
        } label: {
            HStack(spacing: 6) {
                if let avatar { MochiAvatar(key: avatar, size: 18, round: true) }
                Text(mention).font(.system(size: 13, weight: .medium))
                if let job { Text(job).font(.system(size: 12)).foregroundStyle(Desk.faint) }
            }.padding(.leading, avatar == nil ? 12 : 6).padding(.trailing, 12).frame(height: 30)
                .background(Desk.card, in: Capsule()).overlay { Capsule().strokeBorder(Desk.edge) }.contentShape(Capsule())
        }.buttonStyle(.press)
    }

    private func send() {
        guard !members.isEmpty else { return }
        // The squad chat keeps what the user wrote; the agents also get the whiteboard line while a board is open.
        manager.sendToTeam(draft, project: project, cue: WhiteboardMode.cue(for: draft, project: project, nav: nav))
        draft = ""
    }
}

private struct TeamLineView: View, Equatable {
    let line: TeamLine
    let agent: Agent?
    let names: [String]
    let head: Bool
    let project: URL

    static func == (a: TeamLineView, b: TeamLineView) -> Bool {
        a.line == b.line && a.head == b.head && a.agent?.avatar == b.agent?.avatar && a.names == b.names
    }

    var body: some View {
        switch line.kind {
        case .notice:
            NoticeLine(text: line.text)
        case .user, .agent:
            let mine = line.kind == .user
            VStack(alignment: mine ? .trailing : .leading, spacing: 6) {
                if !mine && head {
                    HStack(spacing: 6) {
                        MochiAvatar(key: agent?.avatar ?? line.from, size: 20)
                        Text(line.from).font(.system(size: 14, weight: .semibold)).foregroundStyle(agent.map { MochiLook(key: $0.avatar).color } ?? Desk.accent)
                        if let job = agent?.jobTitle { Text(job).font(.system(size: 12)).foregroundStyle(Desk.faint) }
                    }
                }
                if mine, let via = line.via {
                    Label(via, systemImage: "iphone").font(.system(size: 11.5)).foregroundStyle(Desk.faint)
                }
                HStack(spacing: 0) {
                    if mine { Spacer(minLength: 120) }
                    RowsView(rows: rows)
                        // Agents' words stand on the background like a page; own messages stay bubbles.
                        .padding(.horizontal, mine ? 16 : 2).padding(.vertical, mine ? 10 : 2)
                        .background(mine ? Desk.bubble : Color.clear, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .frame(maxWidth: mine ? 620 : 720, alignment: mine ? .trailing : .leading)
                    if !mine { Spacer(minLength: 40) }
                }
                if !mine, case let mentions = FileMentions.candidates(in: line.text), !mentions.isEmpty {
                    FilePreviewList(mentions: mentions, bases: [project]).frame(maxWidth: 620, alignment: .leading)
                }
            }.frame(maxWidth: .infinity, alignment: mine ? .trailing : .leading)
        }
    }

    /// The answer's Markdown as rows, mentions highlighted.
    private var rows: [TextRow] {
        let called = (names + Mention.everyone).filter { Mention.contains(line.text, $0) }
        let base = line.kind == .user ? [TextRow(id: 0, marker: nil, text: AttributedString(line.text))] : TextRow.rows(line.text)
        return base.map { row in
            var row = row
            for name in called {
                var cursor = row.text.startIndex
                while let range = row.text[cursor...].range(of: "@" + name, options: .caseInsensitive) {
                    // On the blue bubble of the user bold type marks the mention, elsewhere the accent colour.
                    if line.kind == .user { row.text[range].font = .system(size: 15, weight: .semibold) } else { row.text[range].foregroundColor = Desk.accent }
                    cursor = range.upperBound
                }
            }
            return row
        }
    }
}
