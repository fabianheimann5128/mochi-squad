import AppKit
import SwiftUI

enum Selection: Hashable { case agent(UUID), team, archive(ChatEntry) }
enum PanelTab: String, CaseIterable, Identifiable {
    case activity, library
    var id: String { rawValue }
    var title: String {
        switch self {
        case .activity: return t("Activity", "Aktivität")
        case .library: return t("Library", "Bibliothek")
        }
    }
}

/// Where the user is in the window. Kept outside the views so that it survives when the window is rebuilt,
/// as happens when the language changes.
@MainActor final class Navigation: ObservableObject {
    @Published var project: URL?
    @Published var selection: Selection?
    @Published var showSettings = false
    /// The glossary and the documentation, a page of its own.
    @Published var showGlossary = false
    /// A task from a chat on its way into the routines panel.
    @Published var routineDraft: RoutineDraft?
    /// A message forwarded from another chat, on its way into an agent's input field.
    @Published var forwardDraft: ForwardDraft?
    /// The guided tour, while it runs.
    @Published var tour: TourStep?
    /// The file on the whiteboard beside the chat, and the board's share of the room (the user drags the border).
    @Published var board: BoardItem?
    @Published var boardShare: CGFloat = 0.5
    /// The board file a board screen is drawing right now (set when it appears).
    @Published var shownBoard: URL?
    /// A sheet of the rail the coordinator asked to open (watchers, glossary).
    @Published var place: AppPlace?
    /// A Mochi app shown as a page of its own (its id), like the memory and the skills.
    @Published var app: String?
}

/// Main window: the icon rail on the left and one chat, Mochi's. Beside it, on demand: the whiteboard or the right
/// column. Helpers, earlier chats and the other folders wait in a drawer (Tools ▸ Helpers and chats).
struct Workspace: View {
    @EnvironmentObject private var settings: SettingsStore
    @ObservedObject private var demo = DemoCenter.shared
    @EnvironmentObject private var agents: AgentStore
    @EnvironmentObject private var routines: RoutineStore
    @EnvironmentObject private var team: TeamLog
    @EnvironmentObject private var chats: ChatIndex
    @EnvironmentObject private var manager: SessionManager

    @EnvironmentObject private var nav: Navigation
    @State private var showProcesses = false
    /// The drawer with helpers, permanent agents, earlier chats and the projects: beside the rail, over the chat.
    @State private var showHelpers = false
    @State private var showPanel = false
    @State private var panelTab = PanelTab.activity
    @State private var editing: Agent?
    /// The right column on windows too narrow to show it beside the chat: opened on demand, over the chat.
    @State private var narrowPanel = false
    @State private var showConnectors = false
    @State private var showSkills = false
    @State private var showMemory = false
    @State private var showMarketplace = false
    @EnvironmentObject private var memory: MemoryStore
    /// A page of its own fills the room of the chat list, the chat and the panel: the marketplace or the memory.
    private var onPage: Bool { showMarketplace || showMemory || nav.showSettings || nav.showGlossary || nav.app != nil }
    /// The tour's first card is shown: set once the coordinator is in sight (or after a short wait), so a tour
    /// started over a full page never points at a coordinator that is hidden behind it.
    @State private var tourShown = false
    /// Mochi's first greeting failed; it waits for the user's "Try again" (or the next launch).
    @State private var greetPaused = false
    /// The window's width, so that "Save as routine" opens exactly one of the two panel forms.
    @State private var width: CGFloat = 0

    /// From this width on the right column fits beside the chat.
    private static let panelFrom: CGFloat = 1100

    /// The chosen project. If the last folder vanishes, RootView switches to setup; until then the placeholder serves.
    private var current: URL { nav.project.flatMap { p in settings.projects.first { $0 == p } } ?? settings.projects.first ?? Self.placeholder }
    private static let placeholder = URL(fileURLWithPath: "/var/empty", isDirectory: true)
    /// An archived agent is never "selected": no chat, no panel, nothing that could start it.
    private var selectedAgent: Agent? {
        if case .agent(let id) = nav.selection { return agents.agent(id).flatMap { $0.archived == true ? nil : $0 } }
        return nil
    }

    /// The drawer's width.
    static let drawerWidth: CGFloat = 320

    /// Leaves every page and shows Mochi's chat: the rail's Mochi is "home".
    private func home() {
        withAnimation(.easeOut(duration: 0.2)) {
            showMemory = false; showMarketplace = false; nav.showSettings = false; nav.showGlossary = false; showProcesses = false
            showHelpers = false; nav.app = nil
        }
        if let lead = agents.coordinator(in: current) { nav.selection = .agent(lead.id) }
    }

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            Color.clear.frame(width: 0, height: 0)
                .onAppear { self.width = width }
                .onChange(of: width) { _, now in self.width = now }
            HStack(spacing: 0) {
                IconRail(project: current, selection: $nav.selection, showProcesses: $showProcesses,
                         openHelpers: { withAnimation(Self.drawerSpring) { showHelpers = true } }, openSettings: { nav.showSettings = true }, openConnectors: { showConnectors = true },
                         openSkills: { showSkills = true }, openMemory: { showProcesses = false; showMarketplace = false; withAnimation(.easeOut(duration: 0.2)) { showMemory = true } },
                         openMarketplace: {
                             // Leaves "running tasks" so that its button leads back out of the marketplace.
                             withAnimation(.easeOut(duration: 0.2)) {
                                 if !showMarketplace { showProcesses = false; showMemory = false }
                                 showMarketplace.toggle()
                             }
                         },
                         marketplaceOpen: showMarketplace,
                         home: home,
                         atHome: !onPage && !showProcesses && selectedAgent?.isCoordinator == true)
                if nav.showSettings {
                    // Settings: a page of their own, like the memory and the marketplace.
                    Rectangle().fill(Desk.rule).frame(width: 1)
                    SettingsView(close: { withAnimation(.easeOut(duration: 0.2)) { nav.showSettings = false } })
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .transition(.opacity)
                }
                if nav.showGlossary, !nav.showSettings {
                    // The glossary and the documentation: a page of its own, like the settings.
                    Rectangle().fill(Desk.rule).frame(width: 1)
                    Glossary(close: { withAnimation(.easeOut(duration: 0.2)) { nav.showGlossary = false } })
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .transition(.opacity)
                }
                if showMemory, !showMarketplace, !nav.showSettings, !nav.showGlossary {
                    // Memory: its own page, like the marketplace.
                    Rectangle().fill(Desk.rule).frame(width: 1)
                    MemoryPage(folder: memory.folder, close: { withAnimation(.easeOut(duration: 0.2)) { showMemory = false } })
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .transition(.opacity)
                }
                if nav.app == JobApplicationStore.appID, !showMarketplace, !showMemory, !nav.showSettings, !nav.showGlossary {
                    // A Mochi app: a page of its own.
                    Rectangle().fill(Desk.rule).frame(width: 1)
                    ApplicationsView(close: { withAnimation(.easeOut(duration: 0.2)) { nav.app = nil } }, ask: { text in
                        guard let lead = agents.coordinator(in: current) else { return }
                        withAnimation(.easeOut(duration: 0.2)) { nav.app = nil }
                        nav.selection = .agent(lead.id)
                        nav.forwardDraft = ForwardDraft(agent: lead.id, text: text)
                    })
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .transition(.opacity)
                }
                if nav.app == FinanceStore.appID, !showMarketplace, !showMemory, !nav.showSettings, !nav.showGlossary {
                    Rectangle().fill(Desk.rule).frame(width: 1)
                    FinanceView(close: { withAnimation(.easeOut(duration: 0.2)) { nav.app = nil } }, ask: { text in
                        guard let lead = agents.coordinator(in: current) else { return }
                        withAnimation(.easeOut(duration: 0.2)) { nav.app = nil }
                        nav.selection = .agent(lead.id)
                        nav.forwardDraft = ForwardDraft(agent: lead.id, text: text)
                    })
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .transition(.opacity)
                }
                if nav.app == ShoppingStore.appID, !showMarketplace, !showMemory, !nav.showSettings, !nav.showGlossary {
                    Rectangle().fill(Desk.rule).frame(width: 1)
                    ShoppingView(close: { withAnimation(.easeOut(duration: 0.2)) { nav.app = nil } }, ask: { text, send in
                        guard let lead = agents.coordinator(in: current) else { return }
                        withAnimation(.easeOut(duration: 0.2)) { nav.app = nil }
                        nav.selection = .agent(lead.id)
                        if send { askMochi(text, lead: lead) } else { nav.forwardDraft = ForwardDraft(agent: lead.id, text: text) }
                    })
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .transition(.opacity)
                }
                if showMarketplace, !nav.showSettings, !nav.showGlossary {
                    // The marketplace is a page of its own: it takes the room of the chat list, the chat and the panel.
                    Rectangle().fill(Desk.rule).frame(width: 1)
                    AppStoreView(close: { withAnimation(.easeOut(duration: 0.2)) { showMarketplace = false } })
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .transition(.opacity)
                }
                if !onPage {
                    Group {
                        Rectangle().fill(Desk.rule).frame(width: 1)
                        if let item = nav.board, !showProcesses, nav.selection != nil {
                            BoardSplit(nav: nav, item: item) {
                                content(wide: false).frame(maxHeight: .infinity)
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else {
                            content(wide: width >= Self.panelFrom).frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }
                }
                if !onPage, nav.board == nil, showPanel, !showProcesses, let agent = selectedAgent, width >= Self.panelFrom {
                    Rectangle().fill(Desk.rule).frame(width: 1)
                    AgentPanel(agent: agent, tab: $panelTab, openProcesses: { showProcesses = true },
                               openConnectors: { showConnectors = true },
                               close: { withAnimation(.easeInOut(duration: 0.2)) { showPanel = false } })
                        .frame(width: Desk.panelWidth(width))
                }
            }
        }
        .background(Desk.canvas)
        .overlay(alignment: .leading) { drawer }
        .background(ThinScrollers().frame(width: 0, height: 0))
        .environment(\.openOnBoard, BoardOpener { item, automatic in
            // A file an agent just named opens by itself only on windows wide enough for chat and board side by side.
            if automatic, width < BoardLayout.minChat + BoardLayout.minBoard + IconRail.width + 70 { return }
            withAnimation(.easeInOut(duration: 0.25)) { nav.board = item }
        })
        .overlayPreferenceValue(TourAnchors.self) { anchors in
            if let step = nav.tour, step.canShow(shown: tourShown, anchored: anchors[step] != nil, pageOpen: onPage || showProcesses) {
                TourOverlay(step: step, anchors: anchors, next: { advanceTour(from: step) }, skip: { endTour(start: false) })
                    .onAppear { tourShown = true }
            }
        }
        // However the tour starts (first launch, Help, Settings ▸ General, the coordinator's show_in_app): first the
        // coordinator's chat, every page and sheet closed, so the part the first card talks about is in sight.
        .onChange(of: nav.tour) { before, now in
            if now == nil { tourShown = false; return }
            guard before == nil else { return }
            prepareTour()
        }
        // An agent in another chat waits for the user's OK: said at the top of the window, one click away.
        .overlay(alignment: .top) { WaitingBanner(selection: $nav.selection, showProcesses: $showProcesses, chatCovered: onPage || showHelpers).padding(.top, 10) }
        // "Show me": its start card and its preview belong to the window, whichever chat is shown at that moment.
        .sheet(isPresented: Binding(get: { if case .ready = demo.phase { return true }; return false }, set: { if !$0 { demo.dismissStart() } })) {
            if case .ready(let id) = demo.phase, let agent = agents.agent(id) { DemoStartSheet(center: demo, agent: agent) }
        }
        .onAppear {
            // Once after setup: the tour, then Mochi asks what the user is working on.
            if settings.value.onboarded, !UserDefaults.standard.bool(forKey: TourStep.doneKey), nav.tour == nil { nav.tour = .coordinator }
        }
        // Only on windows too narrow for the column beside the chat: never both at once.
        .sheet(isPresented: Binding(get: { narrowPanel && selectedAgent != nil && width < Self.panelFrom }, set: { narrowPanel = $0 })) {
            if let agent = selectedAgent {
                AgentPanel(agent: agent, tab: $panelTab, openProcesses: { narrowPanel = false; showProcesses = true },
                           openConnectors: { narrowPanel = false; showConnectors = true }, close: { narrowPanel = false })
                    .frame(width: 400, height: 560).dialogStyle()
            }
        }
        // Anything else picked on the rail leads out of the marketplace.
        .onChange(of: showProcesses) { _, now in if now { showMarketplace = false; showMemory = false } }
        .modifier(PageKeeping(showMemory: $showMemory, showMarketplace: $showMarketplace, showProcesses: $showProcesses))
        .task {
            // Test copies only: open a page at launch (MOCHI_OPEN=marketplace | <app id>[/tab[/company]]), for screenshots.
            guard let open = TestHook.open else { return }
            if let file = TestHook.importFile {
                _ = await JobApplicationStore.shared.importSpreadsheet(URL(fileURLWithPath: file))
            }
            try? await Task.sleep(for: .seconds(1))
            if open.hasPrefix("marketplace") { showMarketplace = true } else if open.hasPrefix("settings") { nav.showSettings = true } else { nav.app = String(open.split(separator: "/").first ?? "") }
        }
        .task(id: current) { await open(current) }
        // The coordinator opened a place of the app while explaining it.
        .onChange(of: manager.requestedBoard) { _, request in
            guard let request else { return }
            manager.requestedBoard = nil
            showProcesses = false
            showMarketplace = false
            WhiteboardMode.show(request, nav: nav, chat: agents.coordinator(in: request.project)?.id)
            Task { @MainActor in
                // The board screen says when it is drawn; up to two seconds for the window to get there.
                var waited = 0
                while nav.shownBoard != request.file, waited < 40 { try? await Task.sleep(for: .milliseconds(50)); waited += 1 }
                let chatSquad: URL? = switch nav.selection {
                case .agent(let id): agents.agent(id).map { URL(fileURLWithPath: $0.project, isDirectory: true) }
                case .team: current
                default: nil
                }
                let window = NSApp.windows.contains { $0.canBecomeMain && $0.isVisible && !$0.isMiniaturized }
                let outcome = BoardOutcome.of(request, project: current, chatSquad: chatSquad,
                                              shown: nav.board?.file == request.file ? nav.shownBoard : nil,
                                              visible: window && !NSApp.isHidden, active: NSApp.isActive)
                manager.boardShown(request, outcome)
            }
        }
        .onChange(of: manager.requestedPlace) { _, place in
            guard let place else { return }
            manager.requestedPlace = nil
            switch place {
            case .settings: nav.showSettings = true
            case .skills: showSkills = true
            case .memory: showProcesses = false; showMarketplace = false; withAnimation(.easeOut(duration: 0.2)) { showMemory = true }
            case .services: showConnectors = true
            case .marketplace: showProcesses = false; withAnimation(.easeOut(duration: 0.2)) { showMarketplace = true }
            case .runningTasks: showProcesses = true
            case .tour: nav.tour = .coordinator
            case .watchers, .glossary: nav.place = place
            }
        }
        // Another squad: its files are not this board's (a board opened together with the squad stays).
        .onChange(of: current) { _, now in
            if let item = nav.board, !Attachments.inside(item.file, now) { nav.board = nil }
        }
        .animation(.easeInOut(duration: 0.25), value: nav.board)
        .task {
            while !Task.isCancelled {
                routines.readRuns()
                attachRoutineRuns()
                // As days pass, the next week's wakes move on.
                MacWake.update(routines.routines)
                // Keeps "More chats" current as well, for example after an agent was removed.
                if current != Self.placeholder { await chats.refresh(current) }
                try? await Task.sleep(for: .seconds(20))
            }
        }
        // A chat chosen in the drawer, or a page opened from the rail: the drawer has done its job.
        .onChange(of: nav.selection) { _, _ in if showHelpers { withAnimation(Self.drawerSpring) { showHelpers = false } } }
        .onChange(of: onPage) { _, now in if now { showHelpers = false } }
        .onChange(of: agents.agents) { _, list in
            routines.sync(with: list)
            // The chat of an agent that went into the archive (from wherever) gives way to the coordinator's.
            if case .agent(let id) = nav.selection, list.first(where: { $0.id == id })?.archived == true {
                nav.selection = agents.coordinator(in: current).map { .agent($0.id) }
            }
            greetIfDue()
        }
        .onChange(of: nav.routineDraft) { _, draft in
            // "Save as routine" in a chat: that agent's chat with its routines panel, the task already filled in.
            guard let draft, agents.agent(draft.agent) != nil else { return }
            nav.selection = .agent(draft.agent); showProcesses = false
            panelTab = .activity
            if width >= Self.panelFrom { showPanel = true } else { narrowPanel = true }
        }
        .sheet(item: $editing) { agent in
            let store: (Agent) -> Void = { saved in
                agents.save(saved)
                manager.settle(saved)
                // An editor that stayed open while the agent was archived saves its settings, but opens no chat.
                if agents.agent(saved.id)?.archived != true { nav.selection = .agent(saved.id); showProcesses = false }
            }
            if agents.agent(agent.id) == nil, !agent.name.isEmpty {
                // The agent was deleted while its editor was open: nothing to edit, and saving must not bring it back.
                Color.clear.frame(width: 1, height: 1).onAppear { editing = nil }
            } else if agents.agent(agent.id) == nil {
                AgentWizard(agent: agent, save: { saved in
                    store(saved)
                    // The little welcome: the new agent introduces itself in the team chat.
                    manager.introduce(saved)
                }).dialogStyle()
            } else {
                AgentEditor(agent: agent, save: store) {
                    guard agents.remove(agent) else { manager.notice = AgentStore.removeFailed(agent.name); return }
                    if let live = manager.liveSession(for: agent.id) { manager.close(live) }
                    routines.removeRoutines(of: [agent.id])
                    nav.selection = agents.coordinator(in: current).map { .agent($0.id) }
                }.dialogStyle()
            }
        }
        .sheet(isPresented: $showConnectors) { ConnectorsView(project: current).dialogStyle() }
        .sheet(isPresented: $showSkills) { SkillsView().dialogStyle() }
        // Inline, not a pop-up: a card over the top of the window that leaves everything else usable.
        .overlay(alignment: .top) {
            if let text = manager.notice {
                NoticeBanner(text: text, details: manager.noticeDetails, fix: manager.noticeFix, close: { manager.notice = nil }) { fix in
                    manager.notice = nil
                    switch fix {
                    case .retry(let again), .confirm(_, let again): again()
                    case .processes: showProcesses = true
                    case .settings: nav.showSettings = true
                    }
                }
                .id(text)
                .padding(.top, 14).padding(.horizontal, 24)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.18), value: manager.notice)
    }

    /// The drawer slides in beside the rail; a click beside it, a chosen chat or Escape closes it.
    static let drawerSpring = Animation.spring(response: 0.36, dampingFraction: 1.0)

    @ViewBuilder private var drawer: some View {
        if showHelpers {
            ZStack(alignment: .leading) {
                Color.black.opacity(0.28).contentShape(Rectangle())
                    .onTapGesture { withAnimation(Self.drawerSpring) { showHelpers = false } }
                    .accessibilityHidden(true)
                // A click on the chat that is open already closes the drawer too.
                Sidebar(project: current, selection: Binding(get: { nav.selection }, set: { nav.selection = $0; showHelpers = false }), showProcesses: $showProcesses,
                        chooseProject: choose, addProject: addProject, removeProject: removeProject, newAgent: newAgent,
                        editAgent: { editing = $0 },
                        hide: { withAnimation(Self.drawerSpring) { showHelpers = false } })
                    .frame(width: Self.drawerWidth)
                    .overlay(alignment: .trailing) { Rectangle().fill(Desk.rule).frame(width: 1) }
                    .shadow(color: .black.opacity(0.35), radius: 24, x: 8)
                    .onExitCommand { withAnimation(Self.drawerSpring) { showHelpers = false } }
            }
            .padding(.leading, IconRail.width)
            .transition(.opacity)
        }
    }

    @ViewBuilder private func content(wide: Bool) -> some View {
        // No chat list any more, so no button in the chat's header to bring one back.
        let rail = Binding.constant(true)
        // Beside the chat on a wide window, as a sheet over it on a narrow one.
        let panel = Binding(get: { wide ? showPanel : narrowPanel }, set: { if wide { showPanel = $0 } else { narrowPanel = $0 } })
        if showProcesses {
            ProcessesView(project: current, back: { showProcesses = false }) { session in
                // A row that outlived its agent's archiving or removal leads nowhere.
                guard let agent = agents.agent(session.agentID), agent.archived != true else {
                    manager.notice = SessionError.archived.localizedDescription
                    return
                }
                // A Mochi of another squad: that squad opens first.
                if session.project != current, settings.projects.contains(session.project) { nav.project = session.project }
                nav.selection = .agent(agent.id); showProcesses = false
            }
        } else {
            switch nav.selection {
            case .agent(let id):
                if let agent = agents.agent(id), agent.archived != true {
                    AgentChat(agent: agent, showRail: rail, showPanel: panel, panelTab: $panelTab, edit: { editing = agent })
                        .id(id)
                }
            case .team:
                TeamChat(project: current, showRail: rail)
            case .archive(let entry):
                ArchiveChat(entry: entry, showRail: rail).id(entry.id)
            case nil:
                Color.clear
            }
        }
    }

    // MARK: Tour

    /// Leaves every page and sheet and opens the coordinator's chat, the first thing the tour points at. If the
    /// coordinator does not show up (no coordinator in this squad), the tour starts anyway after a short wait.
    private func prepareTour() {
        tourShown = false
        withAnimation(.easeOut(duration: 0.2)) {
            showMemory = false; showMarketplace = false; nav.showSettings = false; nav.showGlossary = false; showProcesses = false
        }
        showConnectors = false; showSkills = false; narrowPanel = false; nav.place = nil
        if let lead = agents.coordinator(in: current) { nav.selection = .agent(lead.id) }
        showHelpers = false
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(TourStep.anchorWait))
            if nav.tour != nil { tourShown = true }
        }
    }

    private func advanceTour(from step: TourStep) {
        if let following = TourStep(rawValue: step.rawValue + 1) {
            withAnimation(.easeInOut(duration: 0.2)) { nav.tour = following }
        } else {
            endTour(start: true)
        }
    }

    /// Ends the tour. At its last step Mochi's chat opens and Mochi asks what the user is working on.
    private func endTour(start: Bool) {
        UserDefaults.standard.set(true, forKey: TourStep.doneKey)
        withAnimation(.easeInOut(duration: 0.2)) { nav.tour = nil }
        guard start else { return }
        if let coordinator = agents.coordinator(in: current) { nav.selection = .agent(coordinator.id); showProcesses = false }
        guard !UserDefaults.standard.bool(forKey: TourStep.welcomeKey) else { return }
        UserDefaults.standard.set(true, forKey: TourStep.welcomePendingKey)
        greetIfDue()
    }

    /// Mochi's first greeting, once: as soon as the coordinator of the squad exists.
    private func greetIfDue(retry: Bool = false) {
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: TourStep.welcomePendingKey), !defaults.bool(forKey: TourStep.welcomeKey),
              !greetPaused || retry, let coordinator = agents.coordinator(in: current) else { return }
        // Marked as sent only once Mochi really has it: not when it merely waits for a busy Mochi, and not if it is
        // dropped with the session. Until then, and after a failure, there is no new attempt with every change of an
        // agent; the notice offers to try again, and the next launch greets again while it is still due.
        greetPaused = true
        manager.welcome(coordinator, again: { greetIfDue(retry: true) }) { arrived in
            guard arrived else { return }
            defaults.set(true, forKey: TourStep.welcomeKey)
            defaults.set(false, forKey: TourStep.welcomePendingKey)
        }
    }

    private func newAgent() { editing = Agent(name: "", job: "", project: current.path) }

    /// Runs of routines belong in the chat of their agent.
    private func attachRoutineRuns() {
        // A quiet routine that found nothing new leaves no trace in the chat.
        for run in routines.runs where run.silent != true {
            guard let journal = run.journal, AgentSession.isJournal(journal), FileManager.default.fileExists(atPath: journal),
                  let id = run.agent.flatMap(UUID.init), agents.agent(id) != nil else { continue }
            agents.attach(routineJournal: journal, to: id, lastLine: (run.output ?? "").split(separator: "\n").last.map(String.init),
                          finished: Timestamp.date(run.end ?? run.start) ?? Date())
        }
    }

    /// Sends a sentence to Mochi as if the user had typed it into the chat (an app's search field), shown at once.
    private func askMochi(_ text: String, lead: Agent) {
        let typed = RelayedMessage.neutral(text)
        if manager.liveSession(for: lead.id) != nil { manager.post(typed, to: lead.id); return }
        do { try manager.launch(lead, task: typed, parentChat: manager.resumableChat(for: lead)) }
        catch { nav.forwardDraft = ForwardDraft(agent: lead.id, text: text) }
    }

    private func open(_ folder: URL) async {
        guard folder != Self.placeholder else { return }
        // Asking the clients takes a moment, so it happens only when a coordinator really has to be created.
        if agents.coordinator(in: folder) == nil {
            agents.ensureCoordinator(in: folder, name: settings.value.coordinatorName, provider: await Self.coordinatorProvider())
        }
        team.open(folder.path)
        if selectedAgent?.project != folder.path { nav.selection = agents.coordinator(in: folder).map { .agent($0.id) } }
        await chats.refresh(folder)
    }

    /// A new coordinator runs with a program the user is signed in to: Claude Code first, then Codex. If neither is
    /// signed in yet, with the one that is installed (Claude Code first).
    static func coordinatorProvider() async -> Provider {
        guard let status = await ClientStatus.load() else { return .claude }
        return coordinatorProvider(status)
    }

    static func coordinatorProvider(_ status: ClientStatus) -> Provider {
        coordinatorProvider(claude: (status.claude.installed, status.claude.loggedIn), codex: (status.codex.installed, status.codex.loggedIn))
    }

    static func coordinatorProvider(claude: (installed: Bool, loggedIn: Bool), codex: (installed: Bool, loggedIn: Bool)) -> Provider {
        if claude.installed && claude.loggedIn { return .claude }
        if codex.installed && codex.loggedIn { return .codex }
        return !claude.installed && codex.installed ? .codex : .claude
    }

    private func choose(_ folder: URL) {
        nav.project = folder
        showProcesses = false
    }

    private func addProject() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = t("Add squad", "Squad hinzufügen")
        guard panel.runModal() == .OK, let folder = panel.url?.standardizedFileURL.resolvingSymlinksInPath() else { return }
        guard settings.addProject(folder) else { manager.notice = SettingsStore.refusedProject; return }
        choose(folder)
    }

    private func removeProject(_ folder: URL) {
        guard settings.projects.count > 1 else { return }
        manager.sessions.filter { $0.project == folder }.forEach { manager.close($0) }
        routines.removeRoutines(of: agents.all(in: folder).map(\.id))
        agents.removeProject(folder)
        settings.removeProject(folder)
        nav.project = settings.projects.first
    }
}


/// The pages of their own and the memory vault, kept in order: one page at a time, a chosen chat leaves them, and the
/// vault keeps its layout and its guard.
private struct PageKeeping: ViewModifier {
    @Binding var showMemory: Bool
    @Binding var showMarketplace: Bool
    @Binding var showProcesses: Bool
    @EnvironmentObject private var nav: Navigation
    @EnvironmentObject private var memory: MemoryStore
    @EnvironmentObject private var settings: SettingsStore

    func body(content: Content) -> some View {
        content
            // The memory vault's layout: its folders and an overview note per squad (and old squad notes moved in).
            .task(id: settings.projects) { memory.arrange(projects: settings.projects) }
            .onChange(of: memory.folder) { _, _ in memory.arrange(projects: settings.projects) }
            // Agents write the vault directly: versions are kept and secrets taken out, whether the page is open or not.
            .task(id: memory.folder) { MemoryKeeper.shared.watch(memory.folder) }
            // Choosing a chat leaves a page.
            .onChange(of: nav.selection) { _, _ in
                if showMemory || nav.showSettings || showMarketplace || nav.showGlossary || nav.app != nil {
                    withAnimation(.easeOut(duration: 0.2)) { showMemory = false; nav.showSettings = false; showMarketplace = false; nav.showGlossary = false; nav.app = nil }
                }
            }
            // One page at a time.
            .onChange(of: nav.showSettings) { _, now in if now { showMemory = false; showMarketplace = false; showProcesses = false; nav.showGlossary = false; nav.app = nil } }
            .onChange(of: nav.showGlossary) { _, now in if now { showMemory = false; showMarketplace = false; showProcesses = false; nav.showSettings = false } }
            .onChange(of: showMemory) { _, now in if now { nav.showSettings = false; nav.showGlossary = false; nav.app = nil } }
            .onChange(of: showMarketplace) { _, now in if now { nav.showSettings = false; nav.showGlossary = false; nav.app = nil } }
            .onChange(of: nav.app) { _, now in if now != nil { showMemory = false; showMarketplace = false; showProcesses = false; nav.showSettings = false; nav.showGlossary = false } }
            .onChange(of: showProcesses) { _, now in if now { nav.showGlossary = false; nav.showSettings = false } }
    }
}

/// A notice of the app (SessionManager.notice) as a card in the window instead of a pop-up: the sentence, the one
/// button that fixes it, and the system's own words only behind "Details".
struct NoticeBanner: View {
    let text: String
    let details: String?
    let fix: SessionManager.Fix?
    let close: () -> Void
    let act: (SessionManager.Fix) -> Void
    @State private var opened = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "info.circle.fill").font(.system(size: 15, weight: .semibold)).foregroundStyle(Desk.accent)
                    .padding(.top, 1)
                Text(text).font(.system(size: 13.5)).foregroundStyle(Desk.text).fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button(action: close) {
                    Image(systemName: "xmark").font(.system(size: 10.5, weight: .bold)).foregroundStyle(Desk.dim)
                        .frame(width: 22, height: 22).contentShape(Rectangle())
                }
                .buttonStyle(.press).help(t("Close", "Schließen")).accessibilityLabel(t("Close", "Schließen"))
            }
            if fix != nil || details != nil {
                HStack(spacing: 14) {
                    if let fix {
                        Button(fix.title) { act(fix) }.buttonStyle(.primaryPill)
                        if case .confirm = fix { Button(t("Cancel", "Abbrechen"), action: close).buttonStyle(.press).font(.system(size: 12.5)) }
                    }
                    if details != nil {
                        Button(opened ? t("Hide details", "Details ausblenden") : t("Details", "Details")) {
                            withAnimation(.easeOut(duration: 0.15)) { opened.toggle() }
                        }.buttonStyle(.press).font(.system(size: 12)).foregroundStyle(Desk.faint)
                    }
                }.padding(.leading, 27)
            }
            if opened, let details {
                Text(details).font(.system(size: 12, design: .monospaced)).foregroundStyle(Desk.text.opacity(0.8)).textSelection(.enabled)
                    .lineLimit(8).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 12).padding(.vertical, 10)
                    .background(Desk.canvas.opacity(0.6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .padding(16).frame(maxWidth: 560, alignment: .leading)
        .background(Desk.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Desk.edge) }
        .shadow(color: .black.opacity(0.35), radius: 18, y: 6)
        .onExitCommand(perform: close)
        .accessibilityElement(children: .contain)
    }
}
