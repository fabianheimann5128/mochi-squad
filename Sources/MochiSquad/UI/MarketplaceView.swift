import AppKit
import SwiftUI

/// The marketplace: skills for Mochi, checked and published by the Mochi Squad project. A page of its own in the
/// main window, like an app store: a featured skill, categories, a grid, a page per skill. One click and Mochi has
/// learned it; Mochi then says in the chat what it can do now and asks what it needs to start.
struct MarketplaceView: View {
    let close: () -> Void

    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var agents: AgentStore
    @EnvironmentObject private var library: SkillStore
    @EnvironmentObject private var manager: SessionManager
    @EnvironmentObject private var nav: Navigation
    @StateObject private var market: Marketplace
    @State private var shown: String?
    @State private var query = ""
    @State private var category: SkillListing.Category?
    @State private var arrived: SkillListing?
    @State private var problem: String?
    @State private var section = StoreSection.discover
    @State private var shownApp: String?

    enum StoreSection: String, CaseIterable, Identifiable {
        case discover, apps, skills
        var id: String { rawValue }
        var title: String {
            switch self {
            case .discover: return t("Discover", "Entdecken")
            case .apps: return t("Apps", "Apps")
            case .skills: return t("Skills", "Skills")
            }
        }
    }

    init(close: @escaping () -> Void, market: Marketplace? = nil) {
        self.close = close
        _market = StateObject(wrappedValue: market ?? Marketplace())
    }

    /// The name the user gave the coordinator: the one who learns.
    private var mochi: String { settings.value.coordinatorName }
    private func state(_ skill: SkillListing) -> LearnState {
        LearnState(learned: library.learned(skill.id), offered: skill.version, missing: Marketplace.missingFolders(skill, in: library))
    }

    private var detail: SkillListing? { shown.flatMap { id in market.skills.first { $0.id == id } } }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            Rectangle().fill(Desk.rule).frame(height: 1)
            ZStack {
                if let detail {
                    SkillPage(skill: detail, mochi: mochi, state: state(detail), checked: market.isChecked(detail), learn: { learn(detail) })
                        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
                } else if let app = shownApp.flatMap({ id in MochiAppListing.all.first { $0.id == id } }) {
                    AppPage(app: app, installed: apps.isInstalled(app.id), install: { install(app) }, open: { openApp(app) })
                        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
                } else {
                    home.transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Desk.canvas)
        .overlay {
            if let arrived {
                ArrivalView(skill: arrived, mochi: mochi, coordinator: agents.coordinator(in: project)?.avatar ?? MochiLook.coordinator.key,
                            open: close, stay: { withAnimation(.easeOut(duration: 0.2)) { self.arrived = nil } })
                .transition(.opacity)
            }
        }
        .alert(AppPaths.appName, isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })) {
            Button("OK") { problem = nil }
        } message: { Text(problem ?? "") }
        .task {
            // Test copies only: open an entry's page at launch (MOCHI_OPEN=marketplace/<id>).
            let parts = (TestHook.open ?? "").split(separator: "/").map(String.init)
            if parts.count > 1, parts[0] == "marketplace" {
                if MochiAppListing.all.contains(where: { $0.id == parts[1] }) { shownApp = parts[1] } else { shown = parts[1] }
            }
            await market.refresh()
        }
    }

    /// The folder whose Mochi is told about a new skill: the open one.
    private var project: URL { nav.project ?? settings.projects.first ?? URL(fileURLWithPath: NSHomeDirectory()) }

    // MARK: Top bar

    private var topBar: some View {
        PageHeader(symbol: "storefront.fill", title: Store.name,
                   back: detail != nil || shownApp != nil ? { withAnimation(.easeOut(duration: 0.22)) { shown = nil; shownApp = nil } } : nil,
                   backHelp: t("Back to the store", "Zurück zum Store"),
                   close: close, closeHelp: t("Close the store", "Store schließen")) {
            if detail == nil, shownApp == nil { sections.padding(.leading, 14) }
        } trailing: {
            if detail == nil, shownApp == nil {
                PageSearchField(prompt: t("Search apps and skills", "Apps und Skills suchen"), text: $query)
            }
        }
    }

    // MARK: Home

    private var filtered: [SkillListing] {
        let words = query.trimmingCharacters(in: .whitespaces).lowercased()
        return market.skills.filter { skill in
            (category == nil || skill.kind == category)
                && (words.isEmpty || ([skill.name.text, skill.tagline.text] + skill.members.flatMap { [$0.name, $0.job.text] })
                    .contains { $0.lowercased().contains(words) })
        }
    }

    private var home: some View {
        Group {
            if market.skills.isEmpty { ComingSoon(mochi: mochi) } else { shop }
        }
    }

    private var sections: some View {
        HStack(spacing: 4) {
            ForEach(StoreSection.allCases) { item in
                Button { withAnimation(.easeOut(duration: 0.18)) { section = item; category = nil } } label: {
                    Text(item.title).font(.system(size: 13, weight: section == item ? .semibold : .medium))
                        .foregroundStyle(section == item ? Desk.text : Desk.dim)
                        .padding(.horizontal, 14).frame(height: 30)
                        .background(section == item ? Desk.pillSelected : .clear, in: Capsule())
                        .contentShape(Capsule())
                }.buttonStyle(.press)
            }
        }
        .padding(3).background(Desk.hover, in: Capsule()).overlay { Capsule().strokeBorder(Desk.edge) }
    }

    private var searching: Bool { !query.trimmingCharacters(in: .whitespaces).isEmpty }

    private var filteredApps: [MochiAppListing] {
        let words = query.trimmingCharacters(in: .whitespaces).lowercased()
        return MochiAppListing.all.filter { words.isEmpty || [$0.name.text, $0.tagline.text].contains { $0.lowercased().contains(words) } }
    }

    private var shop: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 34) {
                if section == .discover, !searching, let app = MochiAppListing.all.first {
                    StoreHero(eyebrow: t("New in the \(Store.name)", "Neu im \(Store.name)"), symbol: app.symbol, colors: app.colors,
                              name: app.name.text, tagline: app.tagline.text, button: appButton(app), more: { openPage(app) }) {
                        ApplicationsSketch()
                    }
                    .rise(0, distance: 16)
                }
                if section != .skills, !filteredApps.isEmpty {
                    shelf(t("Apps", "Apps"), note: t("With a page of their own in \(mochi)", "Mit eigener Seite in \(mochi)")) {
                        grid { ForEach(filteredApps) { app in appRow(app) } }
                    }
                    .rise(0.05)
                }
                if section != .apps {
                    shelf(t("Skills", "Skills"), note: t("What \(mochi) learns in one click", "Was \(mochi) mit einem Klick lernt")) {
                        if section == .skills { categories }
                        if filtered.isEmpty { empty } else {
                            grid { ForEach(filtered) { skill in skillRow(skill) } }
                                .animation(.spring(response: 0.4, dampingFraction: 0.85), value: filtered.map(\.id))
                        }
                    }
                    .rise(0.1)
                }
                trustNote.rise(0.2)
            }
            .padding(.horizontal, 32).padding(.top, 26).padding(.bottom, 40)
            .frame(maxWidth: 1180).frame(maxWidth: .infinity)
        }
    }

    private func shelf<Content: View>(_ title: String, note: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(title).font(.system(size: 20, weight: .semibold))
                Text(note).font(.system(size: 13)).foregroundStyle(Desk.faint)
                Spacer()
            }
            content()
        }
    }

    private func grid<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], alignment: .leading, spacing: 14, content: content)
    }

    private func appButton(_ app: MochiAppListing) -> StoreButton {
        apps.isInstalled(app.id) ? StoreButton(title: t("Open", "Öffnen"), prominent: false) { openApp(app) }
                                 : StoreButton(title: t("Get", "Laden")) { install(app) }
    }

    private func appRow(_ app: MochiAppListing) -> some View {
        StoreRow(symbol: app.symbol, colors: app.colors, name: app.name.text, kind: t("App · Office", "App · Büro"),
                 tagline: app.tagline.text, button: appButton(app), open: { openPage(app) })
    }

    private func skillRow(_ skill: SkillListing) -> some View {
        let s = state(skill)
        let button = StoreButton(title: s == .learned ? t("Learned", "Gelernt") : s == .update ? t("Update", "Aktualisieren") : t("Learn", "Lernen"),
                                 prominent: s == .new, done: s == .learned) { learn(skill) }
        return StoreRow(symbol: skill.symbol, colors: skill.palette, name: skill.name.text,
                        kind: t("Skill", "Skill") + (skill.kind.map { " · " + $0.title } ?? ""),
                        tagline: skill.tagline.text, button: button, open: { open(skill) })
    }

    private func openPage(_ app: MochiAppListing) {
        withAnimation(.easeOut(duration: 0.25)) { shownApp = app.id }
    }

    // MARK: Apps

    @ObservedObject private var apps = MochiApps.shared

    private func install(_ app: MochiAppListing) {
        guard apps.install(app, skills: library) else {
            problem = t("The app could not be installed. Check that there is room on your Mac and try again.",
                        "Die App ließ sich nicht installieren. Prüf, ob auf deinem Mac noch Platz ist, und versuch es noch einmal.")
            return
        }
        AppState.shared.followSendingPlan(JobApplicationStore.shared.plan)
        AppState.shared.followPriceChecks()
        openApp(app)
    }

    private func openApp(_ app: MochiAppListing) {
        shownApp = nil
        close()
        withAnimation(.easeOut(duration: 0.2)) { nav.app = app.id }
    }

    private var categories: some View {
        let present = SkillListing.Category.allCases.filter { kind in market.skills.contains { $0.kind == kind } }
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(t("All", "Alle"), symbol: "square.grid.2x2", on: category == nil) { category = nil }
                ForEach(present, id: \.self) { kind in
                    chip(kind.title, symbol: kind.symbol, on: category == kind) { category = category == kind ? nil : kind }
                }
            }
        }
    }

    private func chip(_ title: String, symbol: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button { withAnimation(.easeOut(duration: 0.15)) { action() } } label: {
            Label(title, systemImage: symbol).font(.system(size: 13, weight: on ? .semibold : .medium))
                .foregroundStyle(on ? Desk.onPrimary : Desk.text)
                .padding(.horizontal, 14).frame(height: 34)
                .background(on ? Desk.primary : Desk.card, in: Capsule())
                .overlay { if !on { Capsule().strokeBorder(Desk.edge) } }
        }.buttonStyle(.press)
    }

    private var empty: some View {
        VStack(spacing: 10) {
            MochiAvatar(key: MochiLook.coordinator.key, size: 56)
            Text(t("No skill fits that search.", "Kein Skill passt zu dieser Suche."))
                .font(.system(size: 13)).foregroundStyle(Desk.dim)
        }.frame(maxWidth: .infinity).padding(.vertical, 50)
    }

    private var trustNote: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "checkmark.seal.fill").font(.system(size: 16)).foregroundStyle(Desk.accent)
            VStack(alignment: .leading, spacing: 3) {
                Text(t("Skills marked “Checked” come with the app", "Skills mit „Geprüft“ kommen mit der App"))
                    .font(.system(size: 13, weight: .semibold))
                Text(t("We write these skills and test them before they ship with \(AppPaths.appName). Newer ones from the internet show no seal until the next app update, and a learned skill changes only when you click “Update”. A skill is a text \(mochi) reads, nothing that runs by itself: helpers work with limited rights, and nothing is published or bought without your OK.",
                       "Wir schreiben diese Skills und testen sie, bevor sie mit \(AppPaths.appName) ausgeliefert werden. Neuere aus dem Internet tragen kein Siegel bis zum nächsten App-Update, und ein gelernter Skill ändert sich nur, wenn du auf „Aktualisieren“ klickst. Ein Skill ist ein Text, den \(mochi) liest, nichts, das von selbst läuft: Helfer arbeiten mit begrenzten Rechten, und ohne dein OK wird nichts veröffentlicht oder gekauft."))
                    .explanation(12.5)
            }
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading).field(16)
    }

    private func open(_ skill: SkillListing) {
        withAnimation(.easeOut(duration: 0.25)) { shown = skill.id }
    }

    // MARK: Learning

    /// One click: the skill goes into the library, and Mochi is told so that it can say what it can do now and ask
    /// what it needs. No folder to choose and nothing to set up.
    private func learn(_ skill: SkillListing) {
        switch Marketplace.learn(skill, store: library) {
        case .failure(let error):
            problem = error.message
        case .success(let saved):
            if let lead = agents.coordinator(in: project) {
                nav.selection = .agent(lead.id)
                manager.learned(saved, listing: skill, file: library.file(of: saved), by: lead)
            }
            withAnimation(.easeOut(duration: 0.25)) { arrived = skill }
        }
    }
}

/// Where a listing stands for this user: not learned yet, learned, or learned in an older version.
enum LearnState: Equatable {
    case new, learned, update

    /// `missing`: a learned skill whose own skill folders are not all in the library (learned in an app that did not
    /// ship them) is offered again, so learning it brings them.
    init(learned: Int?, offered: Int, missing: Bool = false) {
        guard let learned else { self = .new; return }
        self = learned < offered || missing ? .update : .learned
    }

    func label(_ mochi: String) -> String {
        switch self {
        case .new: return t("Teach \(mochi)", "\(mochi) beibringen")
        case .learned: return t("Learned", "Gelernt")
        case .update: return t("Update", "Aktualisieren")
        }
    }
    var symbol: String { self == .learned ? "checkmark" : self == .update ? "arrow.triangle.2.circlepath" : "graduationcap.fill" }
}

// MARK: - Artwork

/// The skill's colours as a soft, glowing surface: two tones, light from the top left, a faint grid.
private struct SkillArt: View {
    let skill: SkillListing
    var body: some View {
        let (a, b) = skill.palette
        ZStack {
            LinearGradient(colors: [Mochi.color(a, factor: 0.55), Mochi.color(b, factor: 0.42)], startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient(colors: [Mochi.color(a).opacity(0.75), .clear], center: UnitPoint(x: 0.18, y: 0.05), startRadius: 0, endRadius: 360)
            RadialGradient(colors: [Mochi.color(b).opacity(0.6), .clear], center: UnitPoint(x: 0.95, y: 1), startRadius: 0, endRadius: 320)
            Canvas { ctx, size in
                let step: CGFloat = 26
                var lines = Path()
                stride(from: 0, through: size.width, by: step).forEach { x in lines.move(to: CGPoint(x: x, y: 0)); lines.addLine(to: CGPoint(x: x, y: size.height)) }
                stride(from: 0, through: size.height, by: step).forEach { y in lines.move(to: CGPoint(x: 0, y: y)); lines.addLine(to: CGPoint(x: size.width, y: y)) }
                ctx.stroke(lines, with: .color(.white.opacity(0.045)), lineWidth: 1)
            }
            LinearGradient(colors: [.clear, .black.opacity(0.35)], startPoint: .center, endPoint: .bottom)
        }
    }
}

/// The skill's mochis standing side by side on the artwork. `lively` lets them breathe, blink and bob a little.
private struct MochiTroupe: View {
    let keys: [String]
    let size: CGFloat
    var lively = false
    @Environment(\.accessibilityReduceMotion) private var still

    @State private var clock = MotionClock()

    var body: some View {
        let looks = keys.map { MochiLook(key: $0) }
        // One view the whole time: the timeline only pauses, so starting and stopping never swaps the drawing.
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !clock.running || still)) { moment in
            row(looks, local: clock.local(moment.date), amp: still ? 0 : clock.amp(moment.date))
        }
        .accessibilityHidden(true)
        .onAppear { clock.set(lively) }
        .onChange(of: lively) { _, now in clock.set(now) }
        .task(id: lively) {
            // After the motion has faded out, the timeline stops for good.
            guard !lively else { return }
            try? await Task.sleep(for: .seconds(MotionClock.fade + 0.05))
            if !lively { clock.running = false }
        }
    }

    private func row(_ looks: [MochiLook], local: Double, amp: Double) -> some View {
        HStack(alignment: .bottom, spacing: -size * 0.12) {
            ForEach(Array(looks.enumerated()), id: \.offset) { index, look in
                // Each mochi starts from rest (all curves are 0 at local = 0) and gets its own rhythm.
                let phase = local * (1 + Double(index) * 0.07)
                let hop = amp * sin(phase * 2.1 - Double(index) * 0.5).clamped(0) * size * 0.05
                let blinkPhase = (phase + 1.5 + Double(index) * 0.8).truncatingRemainder(dividingBy: 4.2)
                VStack(spacing: -size * 0.06) {
                    MochiCanvas(look: look, breathe: amp * (1 - cos(phase * 2.6)) / 2,
                                blink: amp > 0.5 && blinkPhase < 0.16 ? sin(blinkPhase / 0.16 * .pi) : 0, showsPlate: false)
                        .frame(width: size, height: size).offset(y: -hop)
                    Ellipse().fill(.black.opacity(0.45 - hop / size * 2)).frame(width: size * 0.7, height: size * 0.09).blur(radius: size * 0.04)
                }
                .zIndex(Double(index == looks.count / 2 ? 10 : looks.count - abs(index - looks.count / 2)))
                .scaleEffect(index == looks.count / 2 ? 1.08 : 1, anchor: .bottom)
            }
        }
    }
}

extension MochiTroupe {
    init(skill: SkillListing, size: CGFloat, lively: Bool = false) {
        self.init(keys: skill.members.map { skill.avatar(of: $0) }, size: size, lively: lively)
    }
}

/// One mochi without its tile that breathes and blinks while `lively` (e.g. under the pointer), still otherwise.
private struct LivelyMochi: View {
    let look: MochiLook
    let lively: Bool
    @Environment(\.accessibilityReduceMotion) private var still

    @State private var clock = MotionClock()

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !clock.running || still)) { moment in
            let local = clock.local(moment.date), amp = still ? 0 : clock.amp(moment.date)
            let blinkPhase = (local + 1.2).truncatingRemainder(dividingBy: 3.2)
            MochiCanvas(look: look, breathe: amp * (1 - cos(local * 2 * .pi / 1.6)) / 2,
                        blink: amp > 0.5 && blinkPhase < 0.16 ? sin(blinkPhase / 0.16 * .pi) : 0, showsPlate: false)
        }
        .onAppear { clock.set(lively) }
        .onChange(of: lively) { _, now in clock.set(now) }
        .task(id: lively) {
            guard !lively else { return }
            try? await Task.sleep(for: .seconds(MotionClock.fade + 0.05))
            if !lively { clock.running = false }
        }
    }
}

/// Eases a mochi's idle motion in when it starts and out when it stops, so it never jumps between poses.
private struct MotionClock {
    static let fade = 0.45
    var start: Date?
    var end: Date?
    var running = false

    mutating func set(_ lively: Bool) {
        if lively {
            // Still fading out: carry on from where it is instead of starting over.
            if !running || start == nil { start = .now }
            end = nil
            running = true
        } else if running, end == nil {
            end = .now
        }
    }

    func local(_ date: Date) -> Double { start.map { max(0, date.timeIntervalSince($0)) } ?? 0 }

    func amp(_ date: Date) -> Double {
        guard running, let start else { return 0 }
        func ease(_ x: Double) -> Double { let c = min(1, max(0, x)); return c * c * (3 - 2 * c) }
        let up = ease(date.timeIntervalSince(start) / Self.fade)
        guard let end else { return up }
        return up * ease(1 - date.timeIntervalSince(end) / Self.fade)
    }
}

private extension Double {
    func clamped(_ low: Double) -> Double { Swift.max(low, self) }
}

private struct CheckedSeal: View {
    var body: some View {
        Label(t("Checked", "Geprüft"), systemImage: "checkmark.seal.fill").font(.system(size: 11, weight: .semibold))
            .foregroundStyle(Desk.accent).padding(.horizontal, 8).frame(height: 20).background(Desk.accent.opacity(0.14), in: Capsule())
            .help(t("Put together and checked by the Mochi Squad team", "Vom Mochi-Squad-Team zusammengestellt und geprüft"))
    }
}

/// On a tile of a skill Mochi has: "Learned", or that a newer version is there.
private struct LearnedSeal: View {
    let update: Bool
    var body: some View {
        Label(update ? t("Update available", "Update verfügbar") : t("Learned", "Gelernt"), systemImage: update ? "arrow.triangle.2.circlepath" : "checkmark")
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(update ? Desk.warning : Desk.success).padding(.horizontal, 8).frame(height: 20)
            .background((update ? Desk.warning : Desk.success).opacity(0.14), in: Capsule())
    }
}

// MARK: - Home pieces

/// While the catalog is empty: what is coming, with Mochi and two helpers waiting.
private struct ComingSoon: View {
    let mochi: String

    /// Mochi in the middle, two helpers beside it.
    private static let crew = ["mochi:3.8.1.2:4C8DFF", MochiLook.coordinator.key, "mochi:1.12.5.3:FF7EB6"]
    private static let colors = SkillListing(id: "soon", version: 1, symbol: "sparkles",
                                             name: .init(en: "", de: ""), tagline: .init(en: "", de: ""), description: .init(en: "", de: ""),
                                             members: [], colors: ["2A6BFF", "9B5CFF"])

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                ZStack(alignment: .bottom) {
                    SkillArt(skill: Self.colors)
                    MochiTroupe(keys: Self.crew, size: 132, lively: true).padding(.bottom, 26)
                }
                .frame(height: 280)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(.white.opacity(0.12)) }
                .shadow(color: .black.opacity(0.35), radius: 24, y: 12)
                .rise(0, distance: 18)

                VStack(spacing: 12) {
                    Text(t("Coming soon", "Bald da")).font(.system(size: 11.5, weight: .bold)).textCase(.uppercase).tracking(1)
                        .foregroundStyle(Desk.accent).padding(.horizontal, 10).frame(height: 24).background(Desk.accent.opacity(0.14), in: Capsule())
                    Text(t("Skills for \(mochi)", "Skills für \(mochi)")).font(.system(size: 34, weight: .bold))
                    Text(t("Soon you'll find skills here, each for one kind of work and checked by us. One click, and \(mochi) knows how to do it.",
                           "Bald findest du hier Skills, jeder für eine Art von Arbeit und von uns geprüft. Ein Klick, und \(mochi) weiß, wie es geht."))
                        .font(.system(size: 15)).foregroundStyle(Desk.dim).multilineTextAlignment(.center).lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true).frame(maxWidth: 480)
                }
                .padding(.top, 34)
                .rise(0.1)

                HStack(spacing: 12) {
                    point("graduationcap.fill", t("One skill per job", "Ein Skill je Aufgabe"))
                    point("checkmark.seal.fill", t("Checked by us", "Von uns geprüft"))
                    point("bolt.fill", t("Learned in one click", "Mit einem Klick gelernt"))
                }
                .padding(.top, 26)
                .rise(0.18)

                Text(t("Until then, just tell \(mochi) what you need.", "Bis dahin sagst du \(mochi) einfach, was du brauchst."))
                    .font(.system(size: 13.5)).foregroundStyle(Desk.dim)
                    .padding(.top, 44)
                    .rise(0.26)
            }
            .padding(.horizontal, 32).padding(.top, 30).padding(.bottom, 48)
            .frame(maxWidth: 820).frame(maxWidth: .infinity)
        }
    }

    private func point(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol).font(.system(size: 12, weight: .semibold)).foregroundStyle(Desk.accent)
            Text(text).font(.system(size: 12.5, weight: .medium)).foregroundStyle(Desk.text)
        }
        .padding(.horizontal, 14).frame(height: 36).field(18)
        .hoverLift()
    }
}

/// The button that teaches Mochi a skill, in the three places it stands. Once learned it says so and does nothing.
private struct LearnButton: View {
    let mochi: String
    let state: LearnState
    var onArt = false
    var large = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(state.label(mochi), systemImage: state.symbol).font(.system(size: large ? 14 : 13.5, weight: .semibold))
                .foregroundStyle(state == .learned ? (onArt ? Color.white : Desk.success) : Desk.onPrimary)
                .padding(.horizontal, large ? 22 : 18).frame(height: large ? 42 : 38)
                .background(state == .learned ? AnyShapeStyle((onArt ? Color.white : Desk.success).opacity(0.16)) : AnyShapeStyle(onArt ? Color.white : Desk.primary), in: Capsule())
        }
        .buttonStyle(.press).disabled(state == .learned)
        .accessibilityIdentifier("learn-skill")
    }
}

// MARK: - A skill's page

private struct SkillPage: View {
    let skill: SkillListing
    let mochi: String
    let state: LearnState
    /// The listing is exactly the one shipped inside the app (Marketplace.isChecked): only then the "Checked" seal.
    var checked = true
    let learn: () -> Void
    @State private var width: CGFloat = 1000

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 34) {
                hero.rise(0, distance: 16)
                // Beside each other where there is room (like an app page), one below the other on a narrow window.
                if width >= 900 {
                    HStack(alignment: .top, spacing: 32) {
                        main.frame(maxWidth: .infinity, alignment: .leading)
                        facts.frame(width: 290).rise(0.2)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 32) { main; facts.rise(0.2) }
                }
            }
            .background { GeometryReader { geometry in
                Color.clear.onAppear { width = geometry.size.width }.onChange(of: geometry.size.width) { _, now in width = now }
            } }
            .padding(.horizontal, 32).padding(.top, 24).padding(.bottom, 48)
            .frame(maxWidth: 1180).frame(maxWidth: .infinity)
        }
    }

    // Banner with the team, then name, seal and the big button, as on an app's page.
    private var hero: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(alignment: .center, spacing: 18) {
                StoreIcon(symbol: skill.symbol, colors: skill.palette, size: 76)
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 10) {
                        Text(skill.name.text).font(.system(size: 28, weight: .bold))
                        if checked { CheckedSeal() }
                    }
                    Text(skill.tagline.text).font(.system(size: 14)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                    Text(t("by Mochi Squad", "von Mochi Squad")).font(.system(size: 12, weight: .medium)).foregroundStyle(Desk.faint)
                }
                Spacer(minLength: 16)
                VStack(alignment: .trailing, spacing: 6) {
                    LearnButton(mochi: mochi, state: state, large: true, action: learn).keyboardShortcut(.defaultAction)
                    Text(state == .learned ? t("\(mochi) knows this. Just ask for it.", "\(mochi) kann das schon. Frag einfach danach.")
                                           : t("Free · learned in one click", "Kostenlos · mit einem Klick gelernt"))
                        .font(.system(size: 11.5, weight: .medium)).foregroundStyle(Desk.faint)
                }
            }
        }
    }

    private var main: some View {
        VStack(alignment: .leading, spacing: 40) {
            outcome
            section(t("How \(mochi) does it", "So macht \(mochi) das"), note: t("\(mochi) leads and talks to you. For each step it starts a helper, checks the result and passes it on.",
                                                                                 "\(mochi) führt und spricht mit dir. Für jeden Schritt startet er einen Helfer, prüft das Ergebnis und gibt es weiter.")) {
                // One step per row, in order: who does it, what it does, what it hands on.
                VStack(spacing: 0) {
                    ForEach(Array(skill.members.enumerated()), id: \.offset) { index, member in
                        HStack(alignment: .top, spacing: 16) {
                            VStack(spacing: 0) {
                                Text("\(index + 1)").font(.system(size: 12, weight: .bold).monospacedDigit()).foregroundStyle(Desk.onAccentFill)
                                    .frame(width: 26, height: 26)
                                    .background(Mochi.color(index % 2 == 0 ? skill.palette.0 : skill.palette.1, factor: 0.95), in: Circle())
                                if index < skill.members.count - 1 { Rectangle().fill(Desk.edge).frame(width: 1).frame(maxHeight: .infinity) }
                            }
                            VStack(alignment: .leading, spacing: 5) {
                                Text(member.job.text).font(.system(size: 14.5, weight: .semibold)).fixedSize(horizontal: false, vertical: true)
                                Text((member.pitch ?? member.job).text).font(.system(size: 13)).foregroundStyle(Desk.dim).lineSpacing(2)
                                    .fixedSize(horizontal: false, vertical: true)
                                if let handoff = member.handoff {
                                    Label(handoff.text, systemImage: "arrow.turn.down.right").font(.system(size: 11.5, weight: .medium))
                                        .foregroundStyle(Desk.faint).padding(.top, 2)
                                }
                            }
                            .padding(.bottom, 20)
                            Spacer(minLength: 0)
                        }
                        .rise(0.3 + Double(index) * 0.05, distance: 10)
                    }
                }
                .padding(20)
                .background(Desk.selected, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Desk.edge) }
            }
        }
    }

    private func section<Content: View>(_ title: String, note: String? = nil, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.system(size: 18, weight: .semibold))
                if let note { Text(note).explanation(13) }
            }
            content()
        }
    }

    /// The dream outcome: the result in one big sentence, then what exactly the user ends up with.
    private var outcome: some View {
        let (a, b) = skill.palette
        return VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 10) {
                Text(t("What you get", "Was du bekommst")).font(.system(size: 12, weight: .bold)).textCase(.uppercase).tracking(0.8)
                    .foregroundStyle(Mochi.color(a, factor: 1.15))
                Text((skill.promise ?? skill.tagline).text).font(.system(size: 30, weight: .bold)).lineSpacing(2)
                    .foregroundStyle(LinearGradient(colors: [Desk.text, Mochi.color(b, factor: 1.35)], startPoint: .leading, endPoint: .trailing))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .rise(0.08)
            if let outcomes = skill.outcomes, !outcomes.isEmpty {
                HStack(alignment: .top, spacing: 14) {
                    ForEach(Array(outcomes.enumerated()), id: \.offset) { index, item in
                        let tint = Mochi.color(index % 2 == 0 ? a : b, factor: 1.15)
                        VStack(alignment: .leading, spacing: 10) {
                            Image(systemName: item.symbol).font(.system(size: 17, weight: .semibold)).foregroundStyle(tint)
                                .frame(width: 42, height: 42).background(tint.opacity(0.15), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            Text(item.title.text).font(.system(size: 14.5, weight: .semibold)).fixedSize(horizontal: false, vertical: true)
                            Text(item.text.text).font(.system(size: 12.5)).foregroundStyle(Desk.dim).lineSpacing(2.5)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(16).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).field(18)
                        .hoverLift().rise(0.14 + Double(index) * 0.06, distance: 14)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var facts: some View {
        VStack(alignment: .leading, spacing: 18) {
            factBox(t("What the helpers may do", "Was die Helfer dürfen")) {
                fact("folder.fill", t("Work only inside your project's folder", "Arbeiten nur im Ordner deines Projekts"))
                fact("hand.raised.fill", t("Ask before anything goes online or costs money", "Fragen, bevor etwas online geht oder Geld kostet"))
                fact("lock.fill", t("The same rights as \(mochi): full access only if you gave it to \(mochi)", "Dieselben Rechte wie \(mochi): Vollzugriff nur, wenn du ihn \(mochi) gegeben hast"))
            }
            if let needs = skill.needs, !needs.isEmpty {
                factBox(t("What you need", "Was du brauchst")) {
                    ForEach(Array(needs.enumerated()), id: \.offset) { _, need in fact("checkmark.circle.fill", need.text) }
                }
            }
            factBox(t("Details", "Details")) {
                row(t("Category", "Kategorie"), skill.kind?.title ?? "–")
                row(t("Steps", "Schritte"), "\(skill.members.count)")
                row(t("Runs on", "Läuft mit"), t("your own plan", "deinem eigenen Abo"))
                row(t("Price", "Preis"), t("Free", "Kostenlos"))
                row(t("Version", "Version"), "\(skill.version)")
                row(t("Publisher", "Herausgeber"), "Mochi Squad")
            }
        }
    }

    private func factBox<Content: View>(_ title: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 11) {
            Text(title).font(.system(size: 12, weight: .semibold)).textCase(.uppercase).tracking(0.6).foregroundStyle(Desk.faint)
            content()
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading).field(16)
    }

    private func fact(_ symbol: String, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 9) {
            Image(systemName: symbol).font(.system(size: 11.5)).foregroundStyle(Desk.accent).frame(width: 16)
            Text(text).font(.system(size: 12.5)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
        }
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).font(.system(size: 12.5)).foregroundStyle(Desk.faint)
            Spacer(minLength: 10)
            Text(value).font(.system(size: 12.5, weight: .medium)).foregroundStyle(Desk.text).multilineTextAlignment(.trailing)
        }
    }
}

/// A step as a character card: the helper's mochi on its own colour, the step's number and role, one sentence and
/// what it hands on. The full brief stays one click away.
private struct MemberCard: View {
    let skill: SkillListing
    let member: SkillListing.Member
    let step: Int
    @State private var showsBrief = false
    @State private var hovered = false

    var body: some View {
        let look = MochiLook(key: skill.avatar(of: member))
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .bottom) {
                LinearGradient(colors: [look.color.opacity(0.32), look.color.opacity(0.08)], startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [look.color.opacity(0.35), .clear], center: UnitPoint(x: 0.5, y: 0.75), startRadius: 0, endRadius: 90)
                LivelyMochi(look: look, lively: hovered).frame(width: 92, height: 92).offset(y: hovered ? -4 : 0)
            }
            .frame(height: 118).clipped()
            .overlay(alignment: .topTrailing) {
                Button { showsBrief = true } label: {
                    Image(systemName: "text.alignleft").font(.system(size: 10.5, weight: .semibold)).foregroundStyle(.white.opacity(0.85))
                        .frame(width: 26, height: 26).background(.black.opacity(0.3), in: Circle())
                }
                .buttonStyle(.press).padding(8).opacity(hovered || showsBrief ? 1 : 0.55)
                .help(t("What the helper is told", "Was der Helfer gesagt bekommt"))
                .accessibilityLabel(t("What the helper is told", "Was der Helfer gesagt bekommt"))
                .popover(isPresented: $showsBrief, arrowEdge: .bottom) { brief(look) }
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(t("Step \(step)", "Schritt \(step)")).font(.system(size: 11.5, weight: .semibold)).foregroundStyle(look.color).lineLimit(1)
                Text(member.job.text).font(.system(size: 15, weight: .bold)).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                if let pitch = member.pitch {
                    Text(pitch.text).font(.system(size: 12.5)).foregroundStyle(Desk.dim).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 2)
                }
                Spacer(minLength: 6)
                if let handoff = member.handoff {
                    Label(handoff.text, systemImage: "shippingbox.fill").font(.system(size: 11, weight: .medium)).foregroundStyle(Desk.faint)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(14).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .background(Desk.card)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.white.opacity(hovered ? 0.18 : 0.08)) }
        .shadow(color: .black.opacity(hovered ? 0.3 : 0), radius: hovered ? 14 : 0, y: hovered ? 8 : 0)
        .animation(.easeOut(duration: 0.18), value: hovered)
        .onHover { hovered = $0 }
    }

    private func brief(_ look: MochiLook) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                MochiAvatar(key: look.key, size: 36)
                VStack(alignment: .leading, spacing: 1) {
                    Text(member.job.text).font(.system(size: 13.5, weight: .semibold))
                    Text(member.access == "read" ? t("Reads only, changes no files", "Liest nur, ändert keine Dateien")
                                                 : t("Works inside your project's folder", "Arbeitet im Ordner deines Projekts"))
                        .font(.system(size: 11.5)).foregroundStyle(Desk.faint)
                }
            }
            Text(member.instructions.text).font(.system(size: 12.5)).foregroundStyle(Desk.dim).lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
            Text(t("You can read and change the whole skill under Tools ▸ Learned skills.", "Den ganzen Skill kannst du unter Werkzeuge ▸ Gelernte Skills lesen und ändern."))
                .font(.system(size: 11)).foregroundStyle(Desk.faint)
        }
        .padding(16).frame(width: 340).preferredColorScheme(.dark)
    }
}

// MARK: - Learned

/// The little moment after learning: the helpers of the skill hop in beside Mochi, then the chat opens, where Mochi
/// says what it can do now.
private struct ArrivalView: View {
    let skill: SkillListing
    let mochi: String
    /// The user's own Mochi (its look), in front of the helpers.
    let coordinator: String
    let open: () -> Void
    let stay: () -> Void
    @State private var landed = 0
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        let members = Array(skill.members.prefix(5))
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea().onTapGesture(perform: stay)
            VStack(spacing: 22) {
                ZStack(alignment: .bottom) {
                    SkillArt(skill: skill)
                    HStack(alignment: .bottom, spacing: 2) {
                        ForEach(Array(members.enumerated()), id: \.offset) { index, member in
                            if index == members.count / 2 {
                                MochiAvatar(key: coordinator, size: 96, working: !still).padding(.horizontal, 6)
                            }
                            MochiAvatar(key: skill.avatar(of: member), size: 58)
                                .opacity(index < landed ? 1 : 0)
                                .offset(y: index < landed ? 0 : -60)
                                .scaleEffect(index < landed ? 1 : 0.6, anchor: .bottom)
                        }
                    }
                    .padding(.bottom, 18)
                }
                .frame(height: 190)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                VStack(spacing: 8) {
                    Text(t("\(mochi) learned “\(skill.name.text)”", "\(mochi) hat „\(skill.name.text)“ gelernt")).font(.system(size: 22, weight: .bold))
                        .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                    Text(t("\(mochi) is telling you in the chat what it can do now and what it needs from you to start.",
                           "\(mochi) schreibt dir gerade im Chat, was er jetzt kann und was er von dir braucht, um loszulegen."))
                        .font(.system(size: 13.5)).foregroundStyle(Desk.dim).multilineTextAlignment(.center).lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                HStack(spacing: 10) {
                    Button(t("More skills", "Weitere Skills"), action: stay).buttonStyle(.pill)
                    Button(t("To the chat", "Zum Chat"), action: open).buttonStyle(.primaryPill).keyboardShortcut(.defaultAction)
                }
            }
            .padding(22).frame(width: 520)
            .background(Desk.dialog, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(Desk.edge) }
            .shadow(color: .black.opacity(0.5), radius: 40, y: 20)
        }
        .task {
            for index in members.indices {
                if still { landed = members.count; break }
                try? await Task.sleep(for: .milliseconds(index == 0 ? 250 : 170))
                withAnimation(.spring(response: 0.42, dampingFraction: 0.55)) { landed = index + 1 }
            }
        }
    }
}

/// Single pages of the marketplace, for rendering them in tests (in every build configuration, so the tests also
/// compile against the optimised release build).
@MainActor enum MarketplacePreview {
    static func home(_ catalog: URL, cache: URL) -> some View {
        MarketplaceView(close: {}, market: Marketplace(cache: cache, bundled: catalog))
    }
    static func page(_ skill: SkillListing, state: LearnState = .new) -> some View {
        SkillPage(skill: skill, mochi: "Mochi", state: state, learn: {}).background(Desk.canvas)
    }
    static func learned(_ skill: SkillListing) -> some View {
        ArrivalView(skill: skill, mochi: "Mochi", coordinator: MochiLook.coordinator.key, open: {}, stay: {})
    }
}


/// An app's own page in the store: what it does, what it brings, what it may do.
private struct AppPage: View {
    let app: MochiAppListing
    let installed: Bool
    let install: () -> Void
    let open: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 34) {
                StoreHero(eyebrow: t("App", "App"), symbol: app.symbol, colors: app.colors, name: app.name.text, tagline: app.tagline.text,
                          button: installed ? StoreButton(title: t("Open", "Öffnen"), prominent: false, action: open)
                                            : StoreButton(title: t("Get", "Laden"), action: install)) { ApplicationsSketch() }
                    .rise(0, distance: 16)
                HStack(alignment: .top, spacing: 32) {
                    VStack(alignment: .leading, spacing: 22) {
                        Text(app.description.text).font(.system(size: 15)).foregroundStyle(Desk.dim).lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 14, alignment: .top), GridItem(.flexible(), spacing: 14, alignment: .top)], spacing: 14) {
                            ForEach(app.features, id: \.symbol) { feature in
                                VStack(alignment: .leading, spacing: 9) {
                                    Image(systemName: feature.symbol).font(.system(size: 16, weight: .semibold)).foregroundStyle(Mochi.color(app.colors.0, factor: 1.2))
                                        .frame(width: 38, height: 38).background(Mochi.color(app.colors.0).opacity(0.14), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                    Text(feature.title.text).font(.system(size: 14.5, weight: .semibold))
                                    Text(feature.text.text).font(.system(size: 12.5)).foregroundStyle(Desk.dim).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
                                }
                                .padding(16).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                                .background(Desk.selected, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay { RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Desk.edge) }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .rise(0.08)
                    VStack(alignment: .leading, spacing: 11) {
                        Text(t("Details", "Details")).font(.system(size: 12, weight: .semibold)).textCase(.uppercase).tracking(0.6).foregroundStyle(Desk.faint)
                        detail(t("Your data", "Deine Daten"), t("stored on this Mac", "gespeichert auf diesem Mac"))
                        detail(t("Runs on", "Läuft mit"), t("your Claude or ChatGPT plan", "deinem Claude- oder ChatGPT-Abo"))
                        if let sends = app.sends { detail(t("Sends", "Sendet"), sends.text) }
                        detail(t("Price", "Preis"), t("Free", "Kostenlos"))
                        detail(t("Publisher", "Herausgeber"), "Mochi Squad")
                    }
                    .padding(16).frame(width: 290, alignment: .leading)
                    .background(Desk.selected, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay { RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Desk.edge) }
                    .rise(0.14)
                }
            }
            .padding(.horizontal, 32).padding(.top, 24).padding(.bottom, 48)
            .frame(maxWidth: 1180).frame(maxWidth: .infinity)
        }
    }

    private func detail(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).font(.system(size: 12.5)).foregroundStyle(Desk.faint)
            Spacer(minLength: 10)
            Text(value).font(.system(size: 12.5, weight: .medium)).multilineTextAlignment(.trailing)
        }
    }
}
