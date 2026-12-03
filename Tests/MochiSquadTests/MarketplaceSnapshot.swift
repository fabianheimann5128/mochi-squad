import AppKit
import SwiftUI
import Testing
@testable import MochiSquad

/// Renders the marketplace pages to PNG for a look by eye. Runs only when MOCHI_SHOTS names a folder.
@MainActor @Suite struct MarketplaceSnapshot {
    @Test(.language(.de)) func render() throws {
        guard let out = ProcessInfo.processInfo.environment["MOCHI_SHOTS"] else { return }
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("shot-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        let agents = AgentStore(file: home.appendingPathComponent("agents.json"))
        let settings = SettingsStore(file: home.appendingPathComponent("settings.json"), system: .de)
        let team = TeamLog(folder: home)
        let nav = Navigation()
        let catalog = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("marketplace/catalog.json")
        let squads = try #require(Marketplace.load(catalog, packs: URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Resources/Marketplace")))
        let library = SkillStore(index: home.appendingPathComponent("skills.json"), library: home.appendingPathComponent("skills", isDirectory: true),
                                 mirror: home.appendingPathComponent("shared/skills", isDirectory: true), hidden: home.appendingPathComponent("hidden.json"))
        let shop = SessionManager(agents: agents, settings: settings,
                                  routines: RoutineStore(file: home.appendingPathComponent("r.json"), runFile: home.appendingPathComponent("r.jsonl")), team: team)
        func save<V: View>(_ view: V, _ name: String, _ size: CGSize) {
            let host = NSHostingView(rootView: view.environmentObject(settings).environmentObject(agents).environmentObject(team).environmentObject(nav)
                .environmentObject(library).environmentObject(shop)
                .frame(width: size.width, height: size.height).preferredColorScheme(.dark))
            host.frame = CGRect(origin: .zero, size: size)
            let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
            window.contentView = host
            window.appearance = NSAppearance(named: .darkAqua)
            host.layoutSubtreeIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(1.6))
            let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
            host.cacheDisplay(in: host.bounds, to: rep)
            try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: out).appendingPathComponent(name + ".png"))
        }
        let empty = home.appendingPathComponent("empty.json")
        try Data(#"{"version":1,"squads":[]}"#.utf8).write(to: empty)
        save(MarketplacePreview.home(empty, cache: home.appendingPathComponent("e.json")), "0-bald", CGSize(width: 1280, height: 1000))
        save(MarketplacePreview.home(catalog, cache: home.appendingPathComponent("m.json")), "1-start", CGSize(width: 1280, height: 1500))
        save(MarketplacePreview.page(squads[0]), "2-detail", CGSize(width: 1280, height: 2300))
        save(MarketplacePreview.learned(squads[0]), "3-gelernt", CGSize(width: 700, height: 560))
        save(MarketplacePreview.page(squads[0], state: .learned), "3b-detail-gelernt", CGSize(width: 1280, height: 900))
        save(MarketplacePreview.page(squads[2]), "4-detail-recherche", CGSize(width: 900, height: 2400))
        save(Glossary().background(Desk.dialog), "6-begriffe", CGSize(width: 520, height: 620))
        let memoryFolder = home.appendingPathComponent("Mochi Memory", isDirectory: true)
        for (name, text) in [("Brand Guide.txt", String(repeating: "Blau und Weiß. ", count: 2000)), ("Preise.txt", "Kaffee 3 Euro")] {
            let file = home.appendingPathComponent(name)
            try text.write(to: file, atomically: true, encoding: .utf8)
            try MemoryDocuments.add(file, memory: memoryFolder, project: nil)
        }
        let plan = home.appendingPathComponent("Plan.md")
        try "---\nmochi: x\n---\n# Videoplan Kaffee\n\nDer Preis steigt, weil die **Ernte** schwach war.\n\n## Szenen\n\n- Hook: leere Regale\n- Ernte in Brasilien\n1. Zahlen zeigen\n\n> Quelle: Agenturmeldung\n\n```\nrender --fast\n```\n".write(to: plan, atomically: true, encoding: .utf8)
        nav.board = BoardItem(file: plan)
        save(BoardSplit(nav: nav, item: BoardItem(file: plan)) { Text("Chat").frame(maxWidth: .infinity, maxHeight: .infinity).background(Desk.canvas) },
             "8-whiteboard", CGSize(width: 1100, height: 640))
        let lines = [ChatLine(id: 1, role: "user", text: "Wie ist der Stand beim Kaffee-Video?", timestamp: "2026-11-30T16:00:00.000Z"),
                     ChatLine(id: 2, role: "assistant", text: "Gute Nachrichten: Das Skript steht.\n\n## Was fertig ist\n\n- **Skript** mit Hook in den ersten sechs Sekunden\n- Drei Thumbnail-Ideen\n\nAls Nächstes schneidet Vera den Rohschnitt. Soll ich ihr Bescheid geben?", timestamp: "2026-11-30T16:00:20.000Z")]
        save(ScrollView { VStack(alignment: .leading, spacing: 14) { ForEach(Bubble.make(from: lines)) { BubbleView(bubble: $0, avatar: nil) } }.padding(24) }
                .background(Desk.canvas), "9-chat", CGSize(width: 900, height: 520))
        let report = RelayedMessage.postPrefix + "Nori (Texte): **Schritt 1 ist fertig.** Der Plan liegt in `01-plan/plan.md`.\n\n- Sieben Abschnitte\n- Nur deine Fakten"
        let helperLines = [ChatLine(id: 1, role: "user", text: "Bau mir eine Seite für mein Café.", timestamp: "2026-12-03T11:00:00.000Z"),
                           ChatLine(id: 2, role: "assistant", text: "Läuft: Nori schreibt den Seitenplan.", timestamp: "2026-12-03T11:00:20.000Z"),
                           ChatLine(id: 3, role: "user", text: report, timestamp: "2026-12-03T11:02:00.000Z"),
                           ChatLine(id: 4, role: "assistant", text: "Der Seitenplan ist fertig und passt. Als Nächstes kommt das Design.", timestamp: "2026-12-03T11:02:20.000Z")]
        save(ScrollView { VStack(alignment: .leading, spacing: 14) { ForEach(Bubble.make(from: helperLines)) { BubbleView(bubble: $0, avatar: $0.post == nil ? nil : "mochi:1.12.5.3:FF7EB6") } }.padding(24) }
                .background(Desk.canvas), "9b-chat-helfer", CGSize(width: 900, height: 360))
        var nora = Agent(name: "Nora", job: "Content Creator", project: home.path)
        nora.access = .edit
        save(AgentEditor(agent: nora, save: { _ in }, remove: {}).dialogStyle(), "10-agent", CGSize(width: 560, height: 900))
        let wagents = AgentStore(file: home.appendingPathComponent("wagents.json"))
        let lead = Agent(name: "Mochi", job: "", project: home.path, isCoordinator: true)
        wagents.save(lead)
        let wroutines = RoutineStore(file: home.appendingPathComponent("wroutines.json"), runFile: home.appendingPathComponent("wruns.jsonl"))
        let wmanager = SessionManager(agents: wagents, settings: settings, routines: wroutines, team: team)
        _ = settings.addProject(home)
        _ = wmanager.proposeWatcher(["sentence": "Ich schaue alle 2 Stunden nach dem Preis der Lampe und melde mich, sobald sie unter 200 € kostet.",
                                     "condition": "Der Preis der Lampe liegt unter 200 €", "task": "Preis lesen.", "minutes": "120", "web": "yes"],
                                    in: home, by: lead)
        if let proposal = wmanager.watcherProposals.first {
            save(WatcherCard(proposal: proposal).environmentObject(wmanager).padding(24).background(Desk.canvas), "11-watcher-card", CGSize(width: 620, height: 300))
            _ = wmanager.startWatcher(proposal.id)
        }
        var writer = Agent(name: "Nora", job: "Writer", project: home.path)
        writer.access = .read
        wagents.save(writer)
        _ = wmanager.proposeSetting(["setting": "access", "value": "edit", "agent": "Nora", "reason": "Nora muss ihre Entwürfe im Squad-Ordner speichern können."], in: home)
        if let change = wmanager.settingProposals.first {
            save(SettingCard(proposal: change).environmentObject(wmanager).padding(24).background(Desk.canvas), "14-setting-card", CGSize(width: 620, height: 240))
        }
        let tools = RailMenu(items: [
            .init(symbol: "brain", title: "Mochi Memory", text: "Was Mochi über dich weiß und sich merkt") {},
            .init(symbol: "puzzlepiece.extension", title: "Verbundene Dienste", text: "Kalender, E-Mail und mehr, was Mochi nutzen darf") {},
            .init(symbol: "graduationcap", title: "Gelernte Skills", text: "Was Mochi schon kann") {},
            .init(symbol: "eye", title: "Beobachter", text: "Worauf Mochi für dich aufpasst") {},
            .init(symbol: "person.2", title: "Helfer und Chats", text: "Wer für Mochi arbeitet, frühere Chats, deine Ordner") {}])
        let help = RailMenu(items: [
            .init(symbol: "sparkles", title: "Was ist neu?", text: "Die neuesten Änderungen in Mochi Squad") {},
            .init(symbol: "book.closed", title: "Dokumentation", text: "Alles über Mochi Squad, Schritt für Schritt") {},
            .init(symbol: "figure.walk", title: "Tour noch einmal zeigen", text: "Ein kurzer Rundgang durchs Fenster") {},
            .init(symbol: "lightbulb", title: "Funktion vorschlagen", text: "Jede Idee wird gelesen") {},
            .init(symbol: "ladybug", title: "Fehler melden", text: "Öffnet ein kurzes Formular auf GitHub") {}])
        save(HStack(alignment: .top, spacing: 20) { tools.background(Desk.dialog, in: RoundedRectangle(cornerRadius: 12)); help.background(Desk.dialog, in: RoundedRectangle(cornerRadius: 12)) }
                .padding(20).background(Desk.canvas), "15-menus", CGSize(width: 720, height: 330))
        save(IconRail(project: home, selection: .constant(.agent(lead.id)), showProcesses: .constant(false), openHelpers: {}, openSettings: {},
                      openConnectors: {}, openSkills: {}, openMemory: {}, openMarketplace: {}, home: {}, atHome: true)
                .environmentObject(settings).environmentObject(wagents).environmentObject(wmanager).environmentObject(nav)
                .environmentObject(LimitStore()), "16-rail", CGSize(width: 76, height: 760))
        let update = Updates(arguments: ["-MochiDemoUpdate"], bundle: Bundle(for: SettingsStore.self))
        save(UpdateSheet(updates: update).environmentObject(wmanager).dialogStyle(), "17-update", CGSize(width: 400, height: 470))
        let loading = Updates(arguments: ["-MochiDemoUpdate"], bundle: Bundle(for: SettingsStore.self))
        loading.showForPreview(.downloading(0.62))
        save(UpdateSheet(updates: loading).environmentObject(wmanager).dialogStyle(), "17b-update-loading", CGSize(width: 400, height: 300))
        save(VStack(spacing: 14) { UpdateBadge(updates: update); UsageGauge() }.padding(18).background(Desk.canvas)
                .environmentObject(settings).environmentObject(LimitStore()), "18-update-badge", CGSize(width: 76, height: 140))
        var mail = Routine(agent: lead)
        mail.active = false
        mail.watch = Routine.Watch(condition: "Ein Kunde schreibt eine Mail an info@", minutes: 30)
        wroutines.save(mail, agent: lead)
        save(WatchersView().environmentObject(wroutines).environmentObject(wagents).dialogStyle(), "12-watchers", CGSize(width: 600, height: 520))
        BrandIcons.folder = catalog.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources/BrandIcons", isDirectory: true)
        let names = [("cloudflare-email-service", ""), ("cf-cli", "Cloudflare's official cf CLI"), ("hostinger-api", ""), ("github", ""),
                     ("gmail", ""), ("Google Calendar", ""), ("notion", ""), ("supabase", ""), ("stripe", ""), ("youtube", ""),
                     ("hyperframes", "Make videos with HTML"), ("apple-design", "")]
        save(VStack(alignment: .leading, spacing: 8) {
            ForEach(names, id: \.0) { name, text in
                HStack(spacing: 12) {
                    if let brand = BrandIcons.match(name, description: text) { BrandBadge(icon: brand) }
                    else { Image(systemName: "graduationcap.fill").font(.system(size: 13)).foregroundStyle(Desk.success).frame(width: 32, height: 32).background(Desk.success.opacity(0.15), in: RoundedRectangle(cornerRadius: 9)) }
                    Text(name).font(.system(size: 14, weight: .semibold)).foregroundStyle(Desk.text)
                    Spacer()
                }.padding(.horizontal, 12).frame(height: 48).background(Desk.card.opacity(0.55), in: RoundedRectangle(cornerRadius: 12))
            }
        }.padding(20).background(Desk.dialog), "13-logos", CGSize(width: 420, height: 700))
        let memory = MemoryStore(folder: memoryFolder)
        save(MemoryView(previewVault: URL(fileURLWithPath: "/tmp/Notizen")).environmentObject(memory).background(Desk.dialog),
             "7-memory", CGSize(width: 820, height: 760))
    }
}
