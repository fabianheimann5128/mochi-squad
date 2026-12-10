import SwiftUI

/// Narrow bar on the far left with round buttons, the only navigation of the window. Top: Mochi (home: the one chat),
/// the skill marketplace, running tasks, open requests (only when there are some), tools (services, skills, memory,
/// watchers, helpers and chats). Bottom: plan usage, help (what's new, tour, idea, bug), and the gear for the settings.
struct IconRail: View {
    static let width: CGFloat = 76

    let project: URL
    @Binding var selection: Selection?
    @Binding var showProcesses: Bool
    /// Opens the drawer with helpers, permanent agents, earlier chats and the projects.
    let openHelpers: () -> Void
    let openSettings: () -> Void
    let openConnectors: () -> Void
    let openSkills: () -> Void
    let openMemory: () -> Void
    let openMarketplace: () -> Void
    var marketplaceOpen = false
    /// Back to Mochi's chat, out of whatever page or other chat is open.
    let home: () -> Void
    /// Mochi's chat is what the window shows right now.
    var atHome = false
    @State private var mochiHovered = false

    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var agents: AgentStore
    @EnvironmentObject private var manager: SessionManager
    @State private var showNews = false
    @State private var showRequests = false
    @State private var showTools = false
    @State private var showHelp = false
    @State private var showWatchers = false
    @State private var showApps = false
    @ObservedObject private var updates = Updates.shared
    @ObservedObject private var apps = MochiApps.shared
    @EnvironmentObject private var nav: Navigation

    private func startTour() { nav.tour = .coordinator }

    var body: some View {
        VStack(spacing: 10) {
            if let coordinator = agents.coordinator(in: project) {
                Button(action: home) {
                    // Never swapped for the breathing drawing on hover: that swap made it flicker. Only size and glow change.
                    MochiAvatar(key: coordinator.avatar, size: 44, round: true)
                        .avatarRing(atHome)
                        .scaleEffect(mochiHovered ? 1.07 : 1)
                        .shadow(color: Desk.accent.opacity(mochiHovered ? 0.4 : 0), radius: 12)
                }
                .buttonStyle(.press)
                .onHover { inside in withAnimation(.spring(response: 0.32, dampingFraction: 0.72)) { mochiHovered = inside } }
                .help(t("\(coordinator.name): back to your chat", "\(coordinator.name): zurück zu deinem Chat"))
                .accessibilityLabel(coordinator.name)
                .keyboardShortcut("1")
                .tourAnchor(.coordinator)
                .padding(.bottom, 6)
            }
            RailButton(label: t("\(Store.name): apps for \(settings.value.coordinatorName)", "\(Store.name): Apps für \(settings.value.coordinatorName)"), active: marketplaceOpen, action: openMarketplace) {
                Image(systemName: "storefront")
            }
            .tourAnchor(.skills)
            // Installed Mochi apps the user keeps in the sidebar; a right click takes one out. All of them are behind "Apps".
            ForEach(apps.pinned) { app in
                RailButton(label: app.name.text, active: nav.app == app.id,
                           action: { withAnimation(.easeOut(duration: 0.2)) { nav.app = nav.app == app.id ? nil : app.id } }) {
                    // Monochrome like the other symbols of the rail; the coloured logo stays for the store.
                    Image(systemName: app.symbol)
                }
                .contextMenu {
                    Button(t("Open", "Öffnen")) { withAnimation(.easeOut(duration: 0.2)) { nav.app = app.id } }
                    Button(t("Remove from sidebar", "Aus der Seitenleiste entfernen")) { apps.setPinned(app.id, false) }
                }
            }
            RailButton(label: t("Running tasks: what is happening right now", "Laufende Aufgaben: was gerade passiert"), active: showProcesses, action: { showProcesses = true }) {
                Image(systemName: "waveform.path.ecg")
            }
            .overlay(alignment: .topTrailing) {
                if manager.runningCount > 0 {
                    Text("\(manager.runningCount)").font(.system(size: 10, weight: .bold).monospacedDigit()).foregroundStyle(Desk.onAccentFill)
                        .contentTransition(.numericText())
                        .padding(.horizontal, 4).frame(minWidth: 16, minHeight: 16).background(Desk.accentFill, in: Capsule())
                        .offset(x: 3, y: -3).allowsHitTesting(false)
                        .transition(.scale(scale: 0.4).combined(with: .opacity))
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.65), value: manager.runningCount)

            // Only while a coordinator waits for the user's word on full access; no request gets lost behind a notice.
            if !manager.accessRequests.isEmpty {
                RailButton(label: t("Requests: full access your Mochi asked for", "Anfragen: Vollzugriff, den dein Mochi angefragt hat"),
                           active: showRequests, action: { showRequests = true }) {
                    Image(systemName: "hand.raised")
                }
                .overlay(alignment: .topTrailing) {
                    Text("\(manager.accessRequests.count)").font(.system(size: 10, weight: .bold).monospacedDigit()).foregroundStyle(.white)
                        .padding(.horizontal, 4).frame(minWidth: 16, minHeight: 16).background(Desk.warning, in: Capsule())
                        .offset(x: 3, y: -3).allowsHitTesting(false)
                }
            }
            // What is needed only later is gathered behind one button each, so a newcomer sees few choices.
            RailButton(label: t("Tools: services, memory, helpers and earlier chats", "Werkzeuge: Dienste, Gedächtnis, Helfer und frühere Chats"),
                       active: showTools, action: { showTools = true }) {
                Image(systemName: "square.grid.2x2")
            }
            .tourAnchor(.tools)
            .popover(isPresented: $showTools, arrowEdge: .trailing) {
                RailMenu(items: [
                    .init(symbol: "brain", title: "Mochi Memory",
                          text: t("What \(settings.value.coordinatorName) knows and remembers about you", "Was \(settings.value.coordinatorName) über dich weiß und sich merkt")) { showTools = false; openMemory() },
                    .init(symbol: "puzzlepiece.extension", title: t("Connected services", "Verbundene Dienste"),
                          text: t("Calendar, e-mail and more that \(settings.value.coordinatorName) may use", "Kalender, E-Mail und mehr, was \(settings.value.coordinatorName) nutzen darf")) { showTools = false; openConnectors() },
                    .init(symbol: "graduationcap", title: t("Learned skills", "Gelernte Skills"),
                          text: t("What \(settings.value.coordinatorName) knows how to do", "Was \(settings.value.coordinatorName) schon kann")) { showTools = false; openSkills() },
                    .init(symbol: "eye", title: t("Watchers", "Beobachter"),
                          text: t("What \(settings.value.coordinatorName) keeps an eye on for you", "Worauf \(settings.value.coordinatorName) für dich aufpasst")) { showTools = false; showWatchers = true },
                    .init(symbol: "person.2", title: t("Helpers and chats", "Helfer und Chats"),
                          text: t("Who works for \(settings.value.coordinatorName), earlier chats, your folders", "Wer für \(settings.value.coordinatorName) arbeitet, frühere Chats, deine Ordner")) { showTools = false; openHelpers() },
                ])
            }
            Spacer(minLength: 0)
            // A new version: a round button with a "1" above the gauge, gone again once it is installed.
            if updates.waiting {
                UpdateBadge().transition(.scale(scale: 0.4).combined(with: .opacity))
            }
            UsageGauge()
            // All apps, between the subscriptions and the help: what is installed, to keep in the sidebar or take out.
            if !apps.apps.isEmpty {
                RailButton(label: t("All apps", "Alle Apps"), active: showApps, action: { showApps = true }) {
                    Image(systemName: "square.stack.3d.up")
                }
                .popover(isPresented: $showApps, arrowEdge: .trailing) {
                    AllAppsPanel(open: { id in showApps = false; withAnimation(.easeOut(duration: 0.2)) { nav.app = id } },
                                 store: { showApps = false; openMarketplace() })
                }
            }
            RailButton(label: t("Help and feedback", "Hilfe und Feedback"), active: showHelp, action: { showHelp = true }) {
                Image(systemName: "questionmark.bubble")
            }

            .popover(isPresented: $showHelp, arrowEdge: .trailing) {
                RailMenu(items: [
                    .init(symbol: "sparkles", title: t("What's new?", "Was ist neu?"),
                          text: t("The latest changes in Mochi Squad", "Die neuesten Änderungen in Mochi Squad")) { showHelp = false; showNews = true },
                    .init(symbol: "book.closed", title: t("Documentation", "Dokumentation"),
                          text: t("Everything about Mochi Squad, step by step", "Alles über Mochi Squad, Schritt für Schritt")) { showHelp = false; nav.showGlossary = true },
                    .init(symbol: "figure.walk", title: t("Show the tour again", "Tour noch einmal zeigen"),
                          text: t("A short walk through the window", "Ein kurzer Rundgang durchs Fenster")) { showHelp = false; startTour() },
                    .init(symbol: "lightbulb", title: t("Suggest a feature", "Funktion vorschlagen"),
                          text: t("Every idea is read", "Jede Idee wird gelesen")) { showHelp = false; NSWorkspace.shared.open(Feedback.url(.idea)) },
                    .init(symbol: "ladybug", title: t("Report a bug", "Fehler melden"),
                          text: t("Opens a short form on GitHub", "Öffnet ein kurzes Formular auf GitHub")) { showHelp = false; NSWorkspace.shared.open(Feedback.url(.bug)) },
                ])
            }
            RailButton(label: t("Settings: language, subscriptions, messengers", "Einstellungen: Sprache, Abos, Messenger"), action: openSettings) {
                Image(systemName: "gearshape")
            }.tourAnchor(.settings)
        }
        // The window's close, minimise and zoom buttons sit above the first button.
        .padding(.top, 52).padding(.bottom, 14)
        .frame(width: Self.width).frame(maxHeight: .infinity).background(Desk.canvas)
        .sheet(isPresented: $showNews) { WhatsNew().dialogStyle() }
        .sheet(isPresented: $showWatchers) {
            WatchersView(suggest: { text in
                // Into the coordinator's message field, to change or send.
                guard let lead = agents.coordinator(in: project) else { return }
                selection = .agent(lead.id)
                nav.forwardDraft = ForwardDraft(agent: lead.id, text: text)
            }).dialogStyle()
        }
        .onChange(of: nav.place) { _, place in
            switch place {
            case .watchers: showWatchers = true
            case .glossary: nav.showGlossary = true
            default: return
            }
            nav.place = nil
        }
        .sheet(isPresented: $showRequests) { AccessRequestsView().dialogStyle() }
        .sheet(isPresented: $updates.showSheet) { UpdateSheet().dialogStyle() }
        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: updates.waiting)
    }
}

/// Round button of the icon rail.
/// A small menu beside the rail: each entry with its icon, a title and one line saying what it is for.
struct RailMenu: View {
    struct Item: Identifiable {
        let symbol: String
        let title: String
        let text: String
        let action: () -> Void
        var id: String { title }
    }
    let items: [Item]
    @State private var hovered: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(items) { item in
                Button(action: item.action) {
                    HStack(spacing: 12) {
                        Image(systemName: item.symbol).font(.system(size: 14, weight: .medium)).foregroundStyle(Desk.accent)
                            .frame(width: 32, height: 32).background(Desk.accent.opacity(0.13), in: Circle())
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.title).font(.system(size: 13.5, weight: .semibold)).foregroundStyle(Desk.text)
                            Text(item.text).font(.system(size: 12)).foregroundStyle(Desk.faint).fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 10).padding(.vertical, 8)
                    .background(hovered == item.id ? Desk.hover : .clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.press)
                .onHover { inside in hovered = inside ? item.id : (hovered == item.id ? nil : hovered) }
                .animation(.easeOut(duration: 0.12), value: hovered)
            }
        }
        .padding(8).frame(width: 320).preferredColorScheme(.dark)
    }
}

private struct RailButton<Glyph: View>: View {
    let label: String
    var active = false
    let action: () -> Void
    @ViewBuilder let glyph: () -> Glyph
    @State private var hovered = false

    var body: some View {
        Button(action: action) {
            glyph().font(.system(size: 15, weight: .medium)).foregroundStyle(active ? Desk.text : Desk.dim)
                .frame(width: 40, height: 40)
                .background(Color(white: 0.96).opacity(active ? 0.14 : hovered ? 0.09 : 0.05), in: Circle())
                .overlay { Circle().strokeBorder(Color(white: 0.96).opacity(active ? 0.18 : 0.06)) }
                .contentShape(Circle())
        }
        .buttonStyle(.press).help(label).accessibilityLabel(label).onHover { hovered = $0 }
        .animation(.easeOut(duration: 0.15), value: hovered)
        .animation(.spring(response: 0.3, dampingFraction: 0.75), value: active)
    }
}

private extension View {
    /// Ring around the avatar of the open chat.
    func avatarRing(_ chosen: Bool) -> some View {
        padding(3).overlay { Circle().strokeBorder(chosen ? Desk.accent : .clear, lineWidth: 2).scaleEffect(chosen ? 1 : 1.15) }
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: chosen)
    }
}

/// A small rocket for "What's new?" (the system symbols have none).
struct RocketGlyph: View {
    var body: some View {
        Canvas { context, size in
            let s = min(size.width, size.height) / 24
            context.translateBy(x: size.width / 2, y: size.height / 2)
            context.rotate(by: .degrees(45))
            context.scaleBy(x: s, y: s)
            var body = Path()
            body.move(to: CGPoint(x: 0, y: -11))
            body.addCurve(to: CGPoint(x: 4.2, y: 4), control1: CGPoint(x: 4.6, y: -6.5), control2: CGPoint(x: 4.6, y: -0.5))
            body.addLine(to: CGPoint(x: -4.2, y: 4))
            body.addCurve(to: CGPoint(x: 0, y: -11), control1: CGPoint(x: -4.6, y: -0.5), control2: CGPoint(x: -4.6, y: -6.5))
            var fins = Path()
            fins.move(to: CGPoint(x: -4.2, y: -0.5)); fins.addLine(to: CGPoint(x: -8, y: 6)); fins.addLine(to: CGPoint(x: -4.2, y: 4.4))
            fins.move(to: CGPoint(x: 4.2, y: -0.5)); fins.addLine(to: CGPoint(x: 8, y: 6)); fins.addLine(to: CGPoint(x: 4.2, y: 4.4))
            var flame = Path()
            flame.move(to: CGPoint(x: -2, y: 6.5)); flame.addQuadCurve(to: CGPoint(x: 2, y: 6.5), control: CGPoint(x: 0, y: 13))
            let line = StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round)
            context.stroke(body, with: .foreground, style: line)
            context.stroke(fins, with: .foreground, style: line)
            context.stroke(flame, with: .foreground, style: line)
            context.stroke(Path(ellipseIn: CGRect(x: -1.6, y: -5.2, width: 3.2, height: 3.2)), with: .foreground, lineWidth: 1.5)
        }.accessibilityHidden(true)
    }
}

/// The drawer behind Tools ▸ Helpers and chats: the folder, the squad chat, Mochi, its helpers and the permanent agents,
/// earlier chats. Nobody needs it to get work done; it is where one looks in on a helper or goes back to an old chat.
struct Sidebar: View {
    let project: URL
    @Binding var selection: Selection?
    @Binding var showProcesses: Bool
    let chooseProject: (URL) -> Void
    let addProject: () -> Void
    let removeProject: (URL) -> Void
    let newAgent: () -> Void
    let editAgent: (Agent) -> Void
    let hide: () -> Void

    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var agents: AgentStore
    @EnvironmentObject private var team: TeamLog
    @EnvironmentObject private var chats: ChatIndex
    @EnvironmentObject private var manager: SessionManager
    @State private var search = ""
    @State private var showArchive = false
    @State private var hovered: UUID?
    @State private var confirmRemoval = false
    @EnvironmentObject private var routines: RoutineStore
    @EnvironmentObject private var nav: Navigation
    /// Groups folded shut in the list.
    @State private var folded = Set<String>()
    /// The list shows the archive instead of the squad.
    @State private var archiveOpen = false
    /// New chat, archive and delete wait for a yes in a sheet that says what happens.
    @State private var asking: AgentAction?
    /// Naming a new group for this agent, or renaming this group.
    @State private var groupFor: Agent?
    @State private var renaming: String?
    @State private var groupName = ""

    @ObservedObject private var pulse = Pulse.shared

    private var members: [Agent] { agents.agents(in: project) }
    /// The squad chat with @mentions is for people who keep permanent agents. Helpers come and go with Mochi's work,
    /// so they alone do not bring it up; an idea waiting there does, because that chat is where it is answered on the Mac.
    static func showsSquadChat(_ members: [Agent], ideaWaiting: Bool) -> Bool {
        ideaWaiting || members.contains { !$0.isCoordinator && $0.helper != true }
    }
    private func matches(_ text: String) -> Bool { search.isEmpty || text.localizedCaseInsensitiveContains(search) }
    /// Chats that belong to no agent (for example held directly in the terminal).
    private var archive: [ChatEntry] {
        // Archived agents keep their chats: they are not "more chats" of nobody.
        let known = Set(agents.all(in: project).flatMap(\.journals))
        return chats.entries.filter { !known.contains($0.path) && matches($0.title) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 2) {
                projectMenu
                Spacer(minLength: 6)
                tool("plus", t("New permanent agent", "Neuer fester Agent"), action: newAgent)
                tool("xmark", t("Close", "Schließen"), action: hide)
            }.padding(.leading, 16).padding(.trailing, 10).frame(height: 52)
            ScrollView {
                if archiveOpen { archiveList } else {
                LazyVStack(alignment: .leading, spacing: 2) {
                    if Self.showsSquadChat(members, ideaWaiting: pulse.ideas.contains { $0.project == project.path }),
                       matches(t("Squad chat", "Squad-Chat")) {
                        Button { selection = .team; showProcesses = false } label: {
                            row(name: t("Squad chat", "Squad-Chat"), job: nil, time: team.lines.last?.date, preview: teamPreview,
                                chosen: selection == .team && !showProcesses, hoverID: nil) {
                                GroupAvatar(keys: members.prefix(3).map(\.avatar), size: 38)
                            }
                        }.buttonStyle(.press)
                    }
                    ForEach(members.filter { $0.group == nil && matches($0.name + " " + $0.jobTitle) }) { agent in agentButton(agent) }
                    ForEach(agents.groups(in: project), id: \.self) { group in
                        let inside = members.filter { $0.group == group && matches($0.name + " " + $0.jobTitle + " " + group) }
                        if !inside.isEmpty {
                            groupHeader(group, count: inside.count)
                            if !folded.contains(group) || !search.isEmpty {
                                ForEach(inside) { agent in agentButton(agent).padding(.leading, 10) }
                            }
                        }
                    }
                    // Agents put away: one quiet line at the end, only when there are any (the header has no archive button).
                    let stored = agents.archived(in: project).count
                    if stored > 0 {
                        Button { withAnimation(.easeOut(duration: 0.18)) { archiveOpen = true } } label: {
                            HStack(spacing: 6) {
                                Text(t("Archive (\(stored))", "Archiv (\(stored))")).font(.system(size: 12.5, weight: .medium))
                                Image(systemName: "chevron.right").font(.system(size: 9.5, weight: .semibold))
                            }.foregroundStyle(Desk.dim).contentShape(Rectangle())
                        }.buttonStyle(.press).padding(.horizontal, 10).padding(.top, 16).padding(.bottom, 2)
                    }
                    if !archive.isEmpty {
                        Button { showArchive.toggle() } label: {
                            HStack(spacing: 6) {
                                Text(t("More chats", "Weitere Chats")).font(.system(size: 12.5, weight: .medium))
                                Image(systemName: showArchive ? "chevron.down" : "chevron.right").font(.system(size: 9.5, weight: .semibold))
                            }.foregroundStyle(Desk.dim).contentShape(Rectangle())
                        }.buttonStyle(.press).padding(.horizontal, 10).padding(.top, 16).padding(.bottom, 6)
                        if showArchive || !search.isEmpty {
                            ForEach(archive.prefix(60)) { entry in
                                Button { selection = .archive(entry); showProcesses = false } label: {
                                    HStack(spacing: 8) {
                                        Image(systemName: "bubble.left").frame(width: 16).foregroundStyle(Desk.dim)
                                        Text(entry.title).lineLimit(2).multilineTextAlignment(.leading)
                                        Spacer(minLength: 0)
                                    }.font(.system(size: 13)).padding(.horizontal, 10).frame(minHeight: 40)
                                        .background { if selection == .archive(entry) { RoundedRectangle(cornerRadius: 10).fill(Desk.selected) } }
                                        .contentShape(Rectangle())
                                }.buttonStyle(.press)
                            }
                        }
                    }
                }.padding(.horizontal, 10).padding(.bottom, 14)
                }
            }
        }.frame(maxHeight: .infinity, alignment: .top).background(Desk.canvas)
        .sheet(item: $asking) { action in AgentActionSheet(action: action, perform: { perform(action) }).dialogStyle() }
        .alert(groupFor != nil ? t("New group", "Neue Gruppe") : t("Rename group", "Gruppe umbenennen"),
               isPresented: Binding(get: { groupFor != nil || renaming != nil }, set: { if !$0 { groupFor = nil; renaming = nil } })) {
            TextField(t("For example Facebook", "Zum Beispiel Facebook"), text: $groupName)
            Button(t("Cancel", "Abbrechen"), role: .cancel) { groupFor = nil; renaming = nil }
            Button(groupAction) {
                if let agent = groupFor { agents.setGroup(agent.id, groupName) }
                else if let old = renaming { agents.renameGroup(old, to: groupName, in: project, merge: true) }
                groupFor = nil; renaming = nil
            }.disabled(groupProblem != nil)
        } message: {
            Text([groupProblem, groupFor.map { t("\($0.name) goes into it. Members of a group know what the others worked on last, also when one of them may do more than another.",
                                                  "\($0.name) kommt hinein. Mitglieder einer Gruppe wissen, woran die anderen zuletzt gearbeitet haben, auch wenn einer mehr darf als ein anderer.") }]
                .compactMap { $0 }.joined(separator: "\n\n"))
        }
    }

    // MARK: Group names

    /// Agents, groups and "@all" share one namespace in the squad chat (AgentStore.checkGroup).
    private var groupCheck: AgentStore.GroupCheck { agents.checkGroup(groupName, in: project, renaming: renaming) }

    /// The button says what happens: create, join an existing group, rename, or merge two groups.
    private var groupAction: String {
        if case .existing(let other) = groupCheck {
            return groupFor != nil ? t("Join “\(other)”", "„\(other)“ beitreten") : t("Merge with “\(other)”", "Mit „\(other)“ zusammenführen")
        }
        return groupFor != nil ? t("Create", "Anlegen") : t("Rename", "Umbenennen")
    }

    /// Why the typed name cannot be used, or nil.
    private var groupProblem: String? {
        switch groupCheck {
        case .ok: return nil
        case .empty: return t("Type a name for the group.", "Gib der Gruppe einen Namen.")
        case .unusable: return t("Pick another name: without @ and not a word like “all”, which calls the whole squad.",
                                 "Wähle einen anderen Namen: ohne @ und kein Wort wie „alle“, das den ganzen Squad ruft.")
        case .agentName(let name): return t("“\(name)” is an agent's name: @\(name) must call only that agent. Pick another name for the group.",
                                            "„\(name)“ ist der Name eines Agenten: @\(name) soll nur diesen Agenten rufen. Wähle einen anderen Gruppennamen.")
        case .existing(let other):
            // Joining a group under another spelling of its name is fine; a name that only starts like it is not.
            let same = AgentStore.groupName(groupName).map { $0.compare(other, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame } == true
            if groupFor != nil { return same ? nil : t("Too close to the group “\(other)”: @ could not tell them apart.", "Zu nah an der Gruppe „\(other)“: @ könnte sie nicht unterscheiden.") }
            // Renaming onto another group is allowed as a merge, which the button says in so many words.
            return nil
        }
    }

    // MARK: Agents, groups and the archive

    private func agentButton(_ agent: Agent) -> some View {
        Button { selection = .agent(agent.id); showProcesses = false } label: {
            AgentRow(agent: agent, session: manager.liveSession(for: agent.id),
                     chosen: selection == .agent(agent.id) && !showProcesses, hovered: hovered == agent.id)
        }.buttonStyle(.press)
            .modifier(TourMark(step: agent.isCoordinator ? .coordinator : nil))
            .onHover { inside in hovered = inside ? agent.id : (hovered == agent.id ? nil : hovered) }
            .contextMenu { agentMenu(agent) }
    }

    /// Right click on an agent: what is done with it most often first, archiving last.
    @ViewBuilder private func agentMenu(_ agent: Agent) -> some View {
        if agent.helper == true { helperMenu(agent) } else { permanentMenu(agent) }
    }

    /// A helper is Mochi's: it can be stopped or archived, nothing more.
    @ViewBuilder private func helperMenu(_ agent: Agent) -> some View {
        if let live = manager.liveSession(for: agent.id), live.working {
            Button(t("Stop", "Anhalten")) { manager.helperStoppedByUser(agent.id); manager.close(live) }
        }
        Button(t("Archive …", "Archivieren …")) { asking = .archive(agent) }
    }

    @ViewBuilder private func permanentMenu(_ agent: Agent) -> some View {
        Button(t("New chat …", "Neuer Chat …")) { asking = .fresh(agent) }
        Button(t("Edit …", "Bearbeiten …")) { editAgent(agent) }
        Button(t("Schedule as routine …", "Als Routine einplanen …")) { nav.routineDraft = RoutineDraft(agent: agent.id, task: "") }
        if !agent.isCoordinator {
            Divider()
            Menu(t("Group", "Gruppe")) {
                Button(t("New group …", "Neue Gruppe …")) { groupName = ""; groupFor = agent }
                let groups = agents.groups(in: project)
                if !groups.isEmpty { Divider() }
                ForEach(groups, id: \.self) { group in
                    Button { agents.setGroup(agent.id, group) } label: {
                        if agent.group == group { Label(group, systemImage: "checkmark") } else { Text(group) }
                    }
                }
                if agent.group != nil {
                    Divider()
                    Button(t("Take out of the group", "Aus der Gruppe nehmen")) { agents.setGroup(agent.id, nil) }
                }
            }
            let others = members.filter { $0.id != agent.id && !$0.isCoordinator }
            Menu(manager.sharing.contains(agent.id) ? t("Passing knowledge on …", "Wissen wird weitergegeben …") : t("Pass knowledge to", "Wissen weitergeben an")) {
                ForEach(others) { other in
                    // Who may not take it (more rights than this agent) is shown, but greyed out, with the reason.
                    let problem = manager.shareProblem(from: agent, to: other)
                    Button(problem == nil ? other.name : t("\(other.name) (may do more)", "\(other.name) (darf mehr)")) {
                        Task { if let problem = await manager.shareKnowledge(from: agent, to: other) { manager.notice = problem } }
                    }.disabled(problem != nil).help(problem ?? "")
                }
            }.disabled(others.isEmpty || manager.latestConversation(of: agent) == nil || manager.sharing.contains(agent.id))
        }
        if let live = manager.liveSession(for: agent.id), live.working {
            Button(t("Stop", "Anhalten")) { manager.close(live) }
        }
        if !agent.isCoordinator {
            Divider()
            Button(t("Archive …", "Archivieren …")) { asking = .archive(agent) }
        }
    }

    /// A group: a heading that folds its members away. In the squad chat "@group" addresses all of them.
    private func groupHeader(_ group: String, count: Int) -> some View {
        // While searching, every group stays open so no match hides; the heading then does not pretend to fold.
        let open = !folded.contains(group) || !search.isEmpty
        return Button { if folded.remove(group) == nil { folded.insert(group) } } label: {
            HStack(spacing: 6) {
                Text(group + " · \(count)").font(.system(size: 12.5, weight: .medium)).lineLimit(1)
                Image(systemName: open ? "chevron.down" : "chevron.right").font(.system(size: 9.5, weight: .semibold)).accessibilityHidden(true)
                Spacer(minLength: 0)
            }.foregroundStyle(Desk.dim).contentShape(Rectangle())
        }.buttonStyle(.press).disabled(!search.isEmpty).padding(.horizontal, 10).padding(.top, 14).padding(.bottom, 4)
        .accessibilityLabel(t("Group \(group), \(count) members", "Gruppe \(group), \(count) Mitglieder"))
        .accessibilityValue(open ? t("expanded", "aufgeklappt") : t("collapsed", "zugeklappt"))
        .help(search.isEmpty ? "" : t("Groups stay open while you search.", "Beim Suchen bleiben Gruppen offen."))
        .contextMenu {
            Button(t("Rename group …", "Gruppe umbenennen …")) { groupName = group; renaming = group }
            Button(t("Dissolve group", "Gruppe auflösen")) { agents.renameGroup(group, to: nil, in: project) }
        }
    }

    /// The archive in place of the list: archived agents, or a word on how to get one there.
    private var archiveList: some View {
        let all = agents.archived(in: project)
        let stored = all.filter { matches($0.name + " " + $0.jobTitle) }
        return LazyVStack(alignment: .leading, spacing: 2) {
            Button { withAnimation(.easeOut(duration: 0.18)) { archiveOpen = false } } label: {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.left").font(.system(size: 10, weight: .semibold))
                    Text(t("Archive", "Archiv")).font(.system(size: 12.5, weight: .medium))
                }.foregroundStyle(Desk.dim).contentShape(Rectangle())
            }.buttonStyle(.press).padding(.horizontal, 10).padding(.top, 6).padding(.bottom, 4)
            if stored.isEmpty, !all.isEmpty {
                // A search without a hit is not an empty archive.
                Text(t("No archived agent matches “\(search)”.", "Kein archivierter Agent passt zu „\(search)“."))
                    .font(.system(size: 12.5)).foregroundStyle(Desk.dim).padding(.horizontal, 10).fixedSize(horizontal: false, vertical: true)
            } else if stored.isEmpty {
                Text(t("Nothing archived. Right-click an agent and choose “Archive” to put it here without deleting it.",
                       "Noch nichts archiviert. Rechtsklick auf einen Agenten › „Archivieren“ legt ihn hier ab, ohne ihn zu löschen."))
                    .font(.system(size: 12.5)).foregroundStyle(Desk.dim).padding(.horizontal, 10).fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(stored) { agent in archivedRow(agent) }
                Text(t("Click an agent to bring it back or delete it.", "Klick auf einen Agenten, um ihn zurückzuholen oder zu löschen."))
                    .font(.system(size: 12)).foregroundStyle(Desk.faint).padding(.horizontal, 10).padding(.top, 8)
            }
        }.padding(.horizontal, 10).padding(.bottom, 14)
    }

    /// An archived agent: a click or a right click offers to bring it back or to delete.
    private func archivedRow(_ agent: Agent) -> some View {
        Menu { archivedMenu(agent) } label: {
            HStack(spacing: 10) {
                MochiAvatar(key: agent.avatar, size: 26).saturation(0).opacity(0.7)
                Text(agent.name).font(.system(size: 13)).foregroundStyle(Desk.dim).lineLimit(1)
                Spacer(minLength: 0)
            }.padding(.horizontal, 10).frame(height: 36).contentShape(Rectangle())
        }
        .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden)
        .contextMenu { archivedMenu(agent) }
    }

    @ViewBuilder private func archivedMenu(_ agent: Agent) -> some View {
        Button(t("Bring back", "Zurückholen")) { agents.setArchived(agent.id, false) }
        Divider()
        Button(t("Delete chats …", "Chats löschen …")) { asking = .trash(agent) }
            .disabled(agent.journals.isEmpty && (agent.archivedJournals ?? []).isEmpty && (agent.routineJournals ?? []).isEmpty)
        Button(t("Delete agent …", "Agent löschen …"), role: .destructive) { asking = .delete(agent) }
    }

    private func perform(_ action: AgentAction) {
        switch action {
        case .fresh(let agent):
            if let problem = manager.freshChat(agent) { manager.notice = problem }
            selection = .agent(agent.id); showProcesses = false
        case .archive(let agent):
            if agent.helper == true { manager.helperStoppedByUser(agent.id) }
            manager.archive(agent)
            if selection == .agent(agent.id) { selection = agents.coordinator(in: project).map { .agent($0.id) } }
        case .trash(let agent):
            let result = manager.trashChats(of: agent)
            // Said when not everything went: what another agent still lists stays, and what could not be moved can be tried again.
            var parts = [String]()
            if result.failed > 0 {
                parts.append(t("\(result.failed) of \(agent.name)'s chats could not be moved to the Trash, for example because a drive is not connected. They stay listed; try again later.",
                               "\(result.failed) Chats von \(agent.name) ließen sich nicht in den Papierkorb legen, zum Beispiel weil eine Festplatte fehlt. Sie bleiben aufgeführt; versuch es später noch einmal."))
            }
            if result.kept > 0 {
                parts.append(t("\(result.kept) chats also belong to another agent and stay where they are.",
                               "\(result.kept) Chats gehören auch zu einem anderen Agenten und bleiben, wo sie sind."))
            }
            if !parts.isEmpty { manager.notice = parts.joined(separator: " ") }
        case .delete(let agent):
            remove(agent)
        }
    }

    private func remove(_ agent: Agent) {
        guard agents.remove(agent) else { manager.notice = AgentStore.removeFailed(agent.name); return }
        if let live = manager.liveSession(for: agent.id) { manager.close(live) }
        routines.removeRoutines(of: [agent.id])
    }

    private var teamPreview: String {
        if let typing = manager.teamTyping[project.path], !typing.isEmpty { return typingText(typing) }
        guard let last = team.lines.last else { return t("Bring in agents with @name", "Agenten per @Name dazuholen") }
        return (last.kind == .agent ? last.from + ": " : "") + last.text.replacingOccurrences(of: "\n", with: " ")
    }

    /// Project name with the list of projects, and the actions for the open project behind the same menu.
    private var projectMenu: some View {
        Menu {
            ForEach(settings.projects, id: \.path) { folder in
                Button { chooseProject(folder) } label: {
                    if folder == project { Label(folder.lastPathComponent, systemImage: "checkmark") } else { Text(folder.lastPathComponent) }
                }
            }
            Divider()
            Button(t("Add squad …", "Squad hinzufügen …"), action: addProject)
            Button(t("Show in Finder", "Im Finder zeigen")) { NSWorkspace.shared.open(project) }
            if settings.projects.count > 1 {
                Button(t("Remove squad from Mochi Squad …", "Squad aus Mochi Squad entfernen …"), role: .destructive) { confirmRemoval = true }
            }
        } label: {
            HStack(spacing: 5) {
                Text(project.lastPathComponent).font(.system(size: 13.5, weight: .semibold)).lineLimit(1)
                Image(systemName: "chevron.down").font(.system(size: 9, weight: .semibold)).foregroundStyle(Desk.dim)
            }.foregroundStyle(Desk.text).contentShape(Rectangle())
        }
        .menuStyle(.button).buttonStyle(.press).menuIndicator(.hidden).fixedSize().accessibilityLabel(t("Squad", "Squad"))
        .confirmationDialog(t("Remove “\(project.lastPathComponent)” from Mochi Squad?", "„\(project.lastPathComponent)“ aus Mochi Squad entfernen?"),
                            isPresented: $confirmRemoval) {
            Button(t("Remove squad", "Squad entfernen"), role: .destructive) { removeProject(project) }
            Button(t("Cancel", "Abbrechen"), role: .cancel) {}
        } message: {
            Text(t("The agents of this squad and their routines are removed. The folder and the chat histories stay.",
                   "Die Agenten dieses Squads und ihre Routinen werden entfernt. Der Ordner und die Verläufe bleiben erhalten."))
        }
    }

    private func tool(_ icon: String, _ label: String, active: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 15)).foregroundStyle(active ? Desk.text : Color(white: 0.78))
                .frame(width: 30, height: 30)
                .background { if active { RoundedRectangle(cornerRadius: 8).fill(Desk.selected) } }
                .contentShape(Rectangle())
        }.buttonStyle(.press).help(label).accessibilityLabel(label)
    }
}

/// "Mira is typing …" for one or several names.
func typingText(_ names: [String]) -> String {
    names.joined(separator: ", ") + (names.count == 1 ? t(" is typing …", " schreibt …") : t(" are typing …", " schreiben …"))
}

/// Row of the chat list: avatar, name, job, time and preview.
@MainActor func row<Leading: View>(name: String, job: String?, time: Date?, preview: String, chosen: Bool, hoverID: Bool?,
                                   attention: Bool = false, @ViewBuilder leading: () -> Leading) -> some View {
    HStack(spacing: 12) {
        leading().frame(width: 38, height: 38)
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                // A job that only repeats the name is left out; a long one is cut, the time never wraps.
                let role = job.flatMap { $0.caseInsensitiveCompare(name) == .orderedSame ? nil : $0 }
                (Text(name).font(.system(size: 13, weight: .medium)).foregroundColor(Desk.text)
                 + Text(role.map { "  " + $0 } ?? "").font(.system(size: 12)).foregroundColor(Desk.faint))
                    .lineLimit(1).truncationMode(.tail).layoutPriority(1)
                Spacer(minLength: 4)
                if let time {
                    Text(shortStamp(time)).font(.system(size: 12).monospacedDigit()).foregroundStyle(Desk.faint)
                        .lineLimit(1).fixedSize().layoutPriority(2)
                }
            }
            if attention {
                // A question waits: said in a clear capsule, not in the grey preview line.
                Label(t("Waiting for your OK", "Wartet auf deine Freigabe"), systemImage: "hand.raised.fill")
                    .font(.system(size: 11.5, weight: .semibold)).foregroundStyle(Desk.onDanger)
                    .padding(.horizontal, 8).frame(height: 20).background(Desk.warning, in: Capsule())
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Text(preview).font(.system(size: 13)).foregroundStyle(Desk.dim).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }.padding(.horizontal, 10).padding(.vertical, 10)
        .background(attention ? Desk.warning.opacity(chosen ? 0.18 : 0.10) : (chosen ? Desk.selected : (hoverID == true ? Desk.selected.opacity(0.6) : .clear)),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay { if attention { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Desk.warning.opacity(0.45)) } }
        // Highlights fade instead of switching hard.
        .animation(.easeOut(duration: 0.12), value: hoverID)
        .animation(.easeOut(duration: 0.18), value: chosen)
        .contentShape(Rectangle())
}

func shortStamp(_ date: Date) -> String {
    let calendar = Calendar.current, locale = L10n.language.locale
    if calendar.isDateInToday(date) { return date.formatted(.dateTime.hour().minute().locale(locale)) }
    if calendar.isDateInYesterday(date) { return t("Yesterday", "Gestern") }
    if let days = calendar.dateComponents([.day], from: date, to: Date()).day, days < 7 { return date.formatted(.dateTime.weekday(.abbreviated).locale(locale)) }
    return date.formatted(.dateTime.day().month(.twoDigits).locale(locale))
}

/// Agent row; observes the running session so that status and animation stay current.
private struct AgentRow: View {
    let agent: Agent
    let session: AgentSession?
    let chosen: Bool
    let hovered: Bool

    var body: some View {
        if let session { Live(agent: agent, session: session, chosen: chosen, hovered: hovered) }
        else { content(working: false, running: false, waiting: false) }
    }

    private struct Live: View {
        let agent: Agent
        @ObservedObject var session: AgentSession
        let chosen: Bool
        let hovered: Bool
        var body: some View {
            AgentRow(agent: agent, session: nil, chosen: chosen, hovered: hovered)
                .content(working: session.working, running: session.isRunning, waiting: session.prompt != nil)
        }
    }

    fileprivate func content(working: Bool, running: Bool, waiting: Bool) -> some View {
        let preview: String = {
            if waiting { return t("✋ needs your answer", "✋ braucht deine Antwort") }
            if working { return t("typing …", "schreibt …") }
            // Attached files appear in the preview as a short note, not as a list of paths.
            let parts = Attachments.split(agent.lastLine ?? agent.lastTask)
            let count = parts.files.count
            let files = count == 1 ? t("attachment", "Anhang") : t("\(count) attachments", "\(count) Anhänge")
            let text = parts.files.isEmpty ? parts.text : (parts.text.isEmpty ? "" : parts.text + " ") + "📎 " + files
            if text.isEmpty {
                return agent.isCoordinator ? t("Does it for you, and gets helpers when needed", "Erledigt es für dich und holt sich bei Bedarf Helfer") : t("No messages yet", "Noch kein Verlauf")
            }
            if let cue = RelayedMessage.cueLabel(text, agent: agent.name) { return cue }
            if let note = RelayedMessage.handoverNote(text) { return note }
            if let note = RelayedMessage.routineNote(text, at: nil) { return note }
            // The user's own message from a messenger reads like one typed here.
            if let remote = RelayedMessage.parseMessenger(text) { return remote.body.replacingOccurrences(of: "\n", with: " ") }
            if let relay = RelayedMessage.parse(text) { return relay.sender + ": " + relay.body }
            return text.replacingOccurrences(of: "\n", with: " ")
        }()
        return row(name: agent.name, job: agent.jobTitle, time: agent.updated, preview: preview, chosen: chosen, hoverID: hovered, attention: waiting) {
            MochiAvatar(key: agent.avatar, size: 38, working: working)
                .overlay(alignment: .bottomTrailing) {
                    if running {
                        Circle().fill(Desk.working).frame(width: 9, height: 9)
                            .overlay { Circle().strokeBorder(Desk.canvas, lineWidth: 2) }.accessibilityLabel(t("Active", "Aktiv"))
                    }
                }
        }
    }
}

/// What a right click asks before it happens.
enum AgentAction: Identifiable {
    case fresh(Agent), archive(Agent), trash(Agent), delete(Agent)
    var agent: Agent { switch self { case .fresh(let a), .archive(let a), .trash(let a), .delete(let a): return a } }
    var id: String {
        switch self {
        case .fresh: return "fresh" + agent.id.uuidString
        case .archive: return "archive" + agent.id.uuidString
        case .trash: return "trash" + agent.id.uuidString
        case .delete: return "delete" + agent.id.uuidString
        }
    }
}

/// The sheet before a new chat, archiving or deleting: the agent, one line on what happens, three points on what it
/// means, and the two buttons. A red mark where something leaves the squad, a red button where it cannot be undone.
private struct AgentActionSheet: View {
    let action: AgentAction
    let perform: () -> Void
    @Environment(\.dismiss) private var dismiss

    private struct Point: Identifiable { let icon, title, text: String; var id: String { title } }

    private var name: String { action.agent.name }
    private var warns: Bool { if case .fresh = action { return false } else { return true } }
    private var final: Bool { switch action { case .trash, .delete: return true; default: return false } }

    private var title: String {
        switch action {
        case .fresh: return t("New chat with \(name)", "Neuer Chat mit \(name)")
        case .archive: return t("Archive \(name)?", "\(name) archivieren?")
        case .trash: return t("Delete \(name)'s chats?", "Chats von \(name) löschen?")
        case .delete: return t("Delete \(name) for good?", "\(name) endgültig löschen?")
        }
    }

    private var subtitle: String {
        switch action {
        case .fresh: return t("A fresh start, without the old conversation.", "Ein frischer Start, ohne das alte Gespräch.")
        case .archive: return t("\(name) goes to the archive; nothing is deleted.", "\(name) kommt ins Archiv, gelöscht wird nichts.")
        case .trash: return t("The chat histories go to the Trash.", "Die Verläufe kommen in den Papierkorb.")
        case .delete: return t("This cannot be undone.", "Das lässt sich nicht rückgängig machen.")
        }
    }

    private var points: [Point] {
        switch action {
        case .fresh: return [
            Point(icon: "bolt.fill", title: t("Faster and cheaper", "Schneller und sparsamer"),
                  text: t("Long chats slow \(name) down and use more of your plan.", "Lange Chats machen \(name) langsamer und verbrauchen mehr vom Abo.")),
            Point(icon: "person.crop.circle.badge.checkmark", title: t("Everything else stays", "Alles andere bleibt"),
                  text: t("Name, role, rights, routines and memory.", "Name, Rolle, Rechte, Routinen und Gedächtnis.")),
            Point(icon: "tray.full", title: t("Nothing is lost", "Nichts geht verloren"),
                  text: t("The old chat stays under “More chats” in the list.", "Der alte Chat bleibt in der Liste unter „Weitere Chats“."))]
        case .archive: return [
            Point(icon: "pause.circle.fill", title: t("Takes a break", "Macht Pause"),
                  text: t("It stops working and its routines pause.", "Er hört auf zu arbeiten, seine Routinen pausieren.")),
            Point(icon: "bubble.left.and.exclamationmark.bubble.right", title: t("Out of reach", "Nicht mehr erreichbar"),
                  text: t("Not in the squad chat or its group, and Mochi gives it no tasks.", "Nicht im Squad-Chat oder seiner Gruppe, und Mochi gibt ihm keine Aufträge.")),
            Point(icon: "archivebox", title: t("Back at any time", "Jederzeit zurück"),
                  text: t("With the archive symbol at the top of the list, chats and settings included.", "Über das Archiv-Symbol oben in der Liste, mit Chats und Einstellungen."))]
        case .trash: return [
            Point(icon: "trash", title: t("Chats go to the Trash", "Chats in den Papierkorb"),
                  text: t("The chat histories of \(name), those of its routine runs included. The routines' run log stays, and so does a chat another agent still lists.",
                          "Die Verläufe von \(name), auch die seiner Routine-Läufe. Das Ablaufprotokoll der Routinen bleibt, ebenso ein Chat, den noch ein anderer Agent führt.")),
            Point(icon: "arrow.uturn.backward", title: t("Still in the Trash", "Noch im Papierkorb"),
                  text: t("Until you empty it, you can get them back from there.", "Bis du ihn leerst, kannst du sie von dort zurückholen.")),
            Point(icon: "person.fill", title: t("\(name) stays", "\(name) bleibt"),
                  text: t("In the archive, with name, role and settings.", "Im Archiv, mit Name, Rolle und Einstellungen."))]
        case .delete: return [
            Point(icon: "person.fill.xmark", title: t("Agent and routines are removed", "Agent und Routinen werden entfernt"),
                  text: t("\(name) cannot be brought back afterwards.", "\(name) lässt sich danach nicht zurückholen.")),
            Point(icon: "tray.full", title: t("Chats stay readable", "Chats bleiben lesbar"),
                  text: t("Under “More chats”, unless you delete them first.", "Unter „Weitere Chats“, außer du löschst sie vorher.")),
            Point(icon: "brain", title: t("Memory stays", "Gedächtnis bleibt"),
                  text: t("What \(name) saved in Mochi Memory remains.", "Was \(name) in Mochi Memory gespeichert hat, bleibt."))]
        }
    }

    private var actionTitle: String {
        switch action {
        case .fresh: return t("Start new chat", "Neu beginnen")
        case .archive: return t("Archive", "Archivieren")
        case .trash: return t("Move to the Trash", "In den Papierkorb")
        case .delete: return t("Delete for good", "Endgültig löschen")
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 14) {
                MochiAvatar(key: action.agent.avatar, size: 48).accessibilityHidden(true)
                    .overlay(alignment: .bottomTrailing) {
                        if warns {
                            Image(systemName: "exclamationmark").font(.system(size: 11, weight: .heavy)).foregroundStyle(Desk.onDanger)
                                .frame(width: 20, height: 20).background(Desk.danger, in: Circle())
                                .overlay { Circle().strokeBorder(Desk.dialog, lineWidth: 2.5) }
                                .offset(x: 5, y: 5).accessibilityHidden(true)
                        }
                    }
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.system(size: 17, weight: .semibold))
                    Text(subtitle).font(.system(size: 13)).foregroundStyle(final ? Desk.danger : Desk.dim)
                }
            }
            VStack(alignment: .leading, spacing: 14) {
                ForEach(points) { point in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: point.icon).font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(final ? Desk.danger : Desk.accent).frame(width: 20).accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(point.title).font(.system(size: 13.5, weight: .semibold))
                            Text(point.text).font(.system(size: 12.5)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(Desk.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            HStack(spacing: 10) {
                Spacer()
                Button(t("Cancel", "Abbrechen")) { dismiss() }.buttonStyle(.pill).keyboardShortcut(.cancelAction)
                if final {
                    Button(actionTitle) { dismiss(); perform() }.buttonStyle(.dangerPill)
                } else {
                    Button(actionTitle) { dismiss(); perform() }.buttonStyle(.primaryPill).keyboardShortcut(.defaultAction)
                }
            }
        }
        .padding(24).frame(width: 420)
    }
}


/// "All apps": every installed app in a small grid. A right click pins an app to the sidebar or takes it out.
struct AllAppsPanel: View {
    let open: (String) -> Void
    let store: () -> Void
    @ObservedObject private var apps = MochiApps.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(t("Your apps", "Deine Apps")).font(.system(size: 13, weight: .semibold))
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(84), spacing: 10), count: 3), spacing: 14) {
                ForEach(apps.apps) { app in
                    Button { open(app.id) } label: {
                        VStack(spacing: 7) {
                            StoreIcon(symbol: app.symbol, colors: app.colors, size: 52, image: app.icon)
                                .overlay(alignment: .topTrailing) {
                                    if apps.isPinned(app.id) {
                                        Image(systemName: "pin.fill").font(.system(size: 8, weight: .bold)).foregroundStyle(Desk.onPrimary)
                                            .frame(width: 16, height: 16).background(Desk.primary, in: Circle()).offset(x: 5, y: -5)
                                    }
                                }
                            Text(app.name.text).font(.system(size: 11.5, weight: .medium)).lineLimit(1)
                        }
                        .frame(width: 84)
                    }
                    .buttonStyle(.press)
                    .contextMenu {
                        Button(t("Open", "Öffnen")) { open(app.id) }
                        if apps.isPinned(app.id) {
                            Button(t("Remove from sidebar", "Aus der Seitenleiste entfernen")) { apps.setPinned(app.id, false) }
                        } else {
                            Button(t("Keep in sidebar", "In der Seitenleiste behalten")) { apps.setPinned(app.id, true) }
                        }
                    }
                }
                Button(action: store) {
                    VStack(spacing: 7) {
                        Image(systemName: "plus").font(.system(size: 18, weight: .semibold)).foregroundStyle(Desk.dim)
                            .frame(width: 52, height: 52)
                            .background(Desk.hover, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Desk.edge, style: StrokeStyle(lineWidth: 1, dash: [3, 3])) }
                        Text(t("More apps", "Weitere Apps")).font(.system(size: 11.5, weight: .medium)).foregroundStyle(Desk.dim).lineLimit(1)
                    }
                    .frame(width: 84)
                }
                .buttonStyle(.press)
            }
            Text(t("Right-click an app to keep it in the sidebar or take it out.", "Rechtsklick auf eine App: in der Seitenleiste behalten oder herausnehmen."))
                .font(.system(size: 11)).foregroundStyle(Desk.faint).frame(width: 272, alignment: .leading)
        }
        .padding(18)
    }
}
