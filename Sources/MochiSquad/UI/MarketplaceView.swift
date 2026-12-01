import AppKit
import SwiftUI

/// The marketplace: ready-made squads, checked and published by the Mochi Squad project. A page of its own in the
/// main window, like an app store: a featured squad, categories, a grid, a page per squad. One click puts a whole
/// team into a folder; every agent stays editable afterwards.
struct MarketplaceView: View {
    let close: () -> Void
    /// Opens the wizard for a new agent (offered while the marketplace has no squads yet).
    var newAgent: (() -> Void)?

    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var agents: AgentStore
    @EnvironmentObject private var team: TeamLog
    @EnvironmentObject private var nav: Navigation
    @StateObject private var market: Marketplace
    @State private var shown: String?
    @State private var query = ""
    @State private var category: SquadListing.Category?
    @State private var adding: SquadListing?
    @State private var arrived: Arrival?

    struct Arrival: Identifiable {
        let squad: SquadListing
        let done: Marketplace.Installed
        var id: String { squad.id }
    }

    init(close: @escaping () -> Void, newAgent: (() -> Void)? = nil, market: Marketplace? = nil) {
        self.close = close
        self.newAgent = newAgent
        _market = StateObject(wrappedValue: market ?? Marketplace())
    }

    private var detail: SquadListing? { shown.flatMap { id in market.squads.first { $0.id == id } } }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            Rectangle().fill(Desk.rule).frame(height: 1)
            ZStack {
                if let detail {
                    SquadPage(squad: detail, add: { adding = detail })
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
                ArrivalView(arrival: arrived, open: {
                    nav.project = arrived.done.folder
                    close()
                }, stay: { withAnimation(.easeOut(duration: 0.2)) { self.arrived = nil } })
                .transition(.opacity)
            }
        }
        .sheet(item: $adding) { squad in
            AddSquadSheet(squad: squad, cancel: { adding = nil }) { folder in
                install(squad, into: folder)
            }
            .dialogStyle()
        }
        .task { await market.refresh() }
    }

    // MARK: Top bar

    private var topBar: some View {
        HStack(spacing: 12) {
            if detail != nil {
                Button { withAnimation(.easeOut(duration: 0.22)) { shown = nil } } label: {
                    Image(systemName: "chevron.left").font(.system(size: 13, weight: .semibold)).frame(width: 30, height: 30)
                        .background(Desk.hover, in: Circle()).overlay { Circle().strokeBorder(Desk.edge) }
                }.buttonStyle(.press).help(t("Back to all squads", "Zurück zu allen Squads"))
            }
            Image(systemName: "storefront.fill").font(.system(size: 14, weight: .semibold)).foregroundStyle(Desk.accent)
            Text("Marketplace").font(.system(size: 15, weight: .semibold))
            Spacer(minLength: 16)
            if detail == nil, !market.squads.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").font(.system(size: 12, weight: .medium)).foregroundStyle(Desk.faint)
                    TextField(t("Search squads", "Squads suchen"), text: $query).textFieldStyle(.plain).font(.system(size: 13))
                    if !query.isEmpty {
                        Button { query = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Desk.faint) }.buttonStyle(.press)
                    }
                }
                .padding(.horizontal, 12).frame(width: 260, height: 32)
                .background(Desk.card, in: Capsule()).overlay { Capsule().strokeBorder(Desk.edge) }
            }
            Button(action: close) {
                Image(systemName: "xmark").font(.system(size: 12, weight: .semibold)).frame(width: 30, height: 30)
                    .background(Desk.hover, in: Circle()).overlay { Circle().strokeBorder(Desk.edge) }
            }
            .buttonStyle(.press).keyboardShortcut(.cancelAction).help(t("Close the marketplace", "Marketplace schließen"))
        }
        .padding(.horizontal, 24).frame(height: 56)
    }

    // MARK: Home

    private var filtered: [SquadListing] {
        let words = query.trimmingCharacters(in: .whitespaces).lowercased()
        return market.squads.filter { squad in
            (category == nil || squad.kind == category)
                && (words.isEmpty || ([squad.name.text, squad.tagline.text] + squad.members.flatMap { [$0.name, $0.job.text] })
                    .contains { $0.lowercased().contains(words) })
        }
    }

    private var home: some View {
        Group {
            if market.squads.isEmpty { ComingSoon(newAgent: newAgent.map { action in { close(); action() } }) } else { shop }
        }
    }

    private var shop: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                if query.isEmpty, category == nil, let star = market.squads.first(where: { $0.featured == true }) ?? market.squads.first {
                    FeaturedBanner(squad: star, open: { open(star) }, add: { adding = star }).rise(0, distance: 18)
                }
                categories.rise(0.08)
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(category?.title ?? t("All squads", "Alle Squads")).font(.system(size: 19, weight: .semibold))
                        Text("\(filtered.count)").font(.system(size: 13, weight: .medium).monospacedDigit()).foregroundStyle(Desk.faint)
                        Spacer()
                    }
                    if filtered.isEmpty {
                        empty
                    } else {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 270, maximum: 420), spacing: 18)], alignment: .leading, spacing: 18) {
                            ForEach(Array(filtered.enumerated()), id: \.element.id) { index, squad in
                                SquadTile(squad: squad) { open(squad) }
                                    .transition(.opacity.combined(with: .scale(scale: 0.97)))
                            }
                        }
                        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: filtered.map(\.id))
                        // Once for the whole grid: a lazy grid rebuilds its tiles while scrolling, which would replay it.
                        .rise(0.14, distance: 16)
                    }
                }
                trustNote.rise(0.3)
            }
            .padding(.horizontal, 32).padding(.top, 26).padding(.bottom, 40)
            .frame(maxWidth: 1180).frame(maxWidth: .infinity)
        }
    }

    private var categories: some View {
        let present = SquadListing.Category.allCases.filter { kind in market.squads.contains { $0.kind == kind } }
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
            Text(t("No squad fits that search.", "Kein Squad passt zu dieser Suche."))
                .font(.system(size: 13)).foregroundStyle(Desk.dim)
        }.frame(maxWidth: .infinity).padding(.vertical, 50)
    }

    private var trustNote: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "checkmark.seal.fill").font(.system(size: 16)).foregroundStyle(Desk.accent)
            VStack(alignment: .leading, spacing: 3) {
                Text(t("Every squad is checked by the Mochi Squad team", "Jeder Squad ist vom Mochi-Squad-Team geprüft"))
                    .font(.system(size: 13, weight: .semibold))
                Text(t("We put the squads together and test them before they appear here. Agents start with limited rights, and nothing is published or bought without your OK.",
                       "Wir stellen die Squads zusammen und testen sie, bevor sie hier erscheinen. Die Agenten starten mit begrenzten Rechten, und ohne dein OK wird nichts veröffentlicht oder gekauft."))
                    .explanation(12.5)
            }
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading).field(16)
    }

    private func open(_ squad: SquadListing) {
        withAnimation(.easeOut(duration: 0.25)) { shown = squad.id }
    }

    // MARK: Adding

    private func install(_ squad: SquadListing, into folder: URL) -> String? {
        switch Marketplace.install(squad, into: folder, settings: settings, agents: agents) {
        case .failure(let error):
            return error.message
        case .success(let done):
            var line = t("🧩 \(squad.name.text) from the marketplace: \(done.added.joined(separator: ", ")) joined the squad. Tell your coordinator what you have in mind, and the team gets going.",
                         "🧩 \(squad.name.text) aus dem Marketplace: \(done.added.joined(separator: ", ")) sind im Squad. Schreib deinem Koordinator, was du vorhast, dann legt das Team los.")
            if !done.skipped.isEmpty {
                line += t(" Already here, so left out: \(done.skipped.joined(separator: ", ")).",
                          " Schon da und darum ausgelassen: \(done.skipped.joined(separator: ", ")).")
            }
            team.notice(line, project: done.folder.path)
            adding = nil
            withAnimation(.easeOut(duration: 0.25)) { arrived = Arrival(squad: squad, done: done) }
            return nil
        }
    }
}

// MARK: - Artwork

/// The squad's colours as a soft, glowing surface: two tones, light from the top left, a faint grid.
private struct SquadArt: View {
    let squad: SquadListing
    var body: some View {
        let (a, b) = squad.palette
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

/// The squad's mochis standing side by side on the artwork. `lively` lets them breathe, blink and bob a little.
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
    init(squad: SquadListing, size: CGFloat, lively: Bool = false) {
        self.init(keys: squad.members.map { squad.avatar(of: $0) }, size: size, lively: lively)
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

// MARK: - Home pieces

/// While there are no squads yet: what is coming, with a few mochis waiting for their team.
private struct ComingSoon: View {
    let newAgent: (() -> Void)?

    /// The coordinator in the middle, two friends beside it.
    private static let crew = ["mochi:3.8.1.2:4C8DFF", MochiLook.coordinator.key, "mochi:1.12.5.3:FF7EB6"]
    private static let colors = SquadListing(id: "soon", version: 1, symbol: "sparkles", folder: "Soon",
                                             name: .init(en: "", de: ""), tagline: .init(en: "", de: ""), description: .init(en: "", de: ""),
                                             members: [], colors: ["2A6BFF", "9B5CFF"])

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                ZStack(alignment: .bottom) {
                    SquadArt(squad: Self.colors)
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
                    Text(t("Ready-made squads", "Fertige Squads")).font(.system(size: 34, weight: .bold))
                    Text(t("Soon you'll find whole teams here, each made for one job and checked by us. One click, and the team is in your app.",
                           "Bald findest du hier ganze Teams, jedes für eine Aufgabe gemacht und von uns geprüft. Ein Klick, und das Team ist in deiner App."))
                        .font(.system(size: 15)).foregroundStyle(Desk.dim).multilineTextAlignment(.center).lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true).frame(maxWidth: 480)
                }
                .padding(.top, 34)
                .rise(0.1)

                HStack(spacing: 12) {
                    point("person.3.fill", t("One team per job", "Ein Team je Aufgabe"))
                    point("checkmark.seal.fill", t("Checked by us", "Von uns geprüft"))
                    point("bolt.fill", t("Ready in one click", "Mit einem Klick startklar"))
                }
                .padding(.top, 26)
                .rise(0.18)

                if let newAgent {
                    VStack(spacing: 10) {
                        Text(t("Until then, put your squad together yourself.", "Bis dahin stellst du dir deinen Squad selbst zusammen."))
                            .font(.system(size: 13)).foregroundStyle(Desk.faint)
                        Button(action: newAgent) {
                            Label(t("Create an agent", "Agenten anlegen"), systemImage: "plus").font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(Desk.onPrimary).padding(.horizontal, 18).frame(height: 38).background(Desk.primary, in: Capsule())
                        }.buttonStyle(.press)
                    }
                    .padding(.top, 34)
                    .rise(0.26)
                }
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

private struct FeaturedBanner: View {
    let squad: SquadListing
    let open: () -> Void
    let add: () -> Void

    var body: some View {
        ZStack(alignment: .leading) {
            SquadArt(squad: squad)
            HStack(alignment: .bottom, spacing: 0) {
                VStack(alignment: .leading, spacing: 14) {
                    Label(t("Featured squad", "Empfohlener Squad"), systemImage: "star.fill").font(.system(size: 11.5, weight: .bold))
                        .textCase(.uppercase).tracking(0.8).foregroundStyle(.white.opacity(0.85))
                    Text(squad.name.text).font(.system(size: 38, weight: .bold)).foregroundStyle(.white).lineLimit(2).minimumScaleFactor(0.7)
                    Text(squad.tagline.text).font(.system(size: 15)).foregroundStyle(.white.opacity(0.86)).lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true).frame(maxWidth: 400, alignment: .leading)
                    HStack(spacing: 10) {
                        Button(action: add) {
                            Label(t("Get squad", "Squad holen"), systemImage: "plus").font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(Desk.onPrimary).padding(.horizontal, 18).frame(height: 38).background(.white, in: Capsule())
                        }.buttonStyle(.press)
                        Button(action: open) {
                            Text(t("Learn more", "Mehr erfahren")).font(.system(size: 13.5, weight: .semibold)).foregroundStyle(.white)
                                .padding(.horizontal, 18).frame(height: 38).background(.white.opacity(0.16), in: Capsule())
                                .overlay { Capsule().strokeBorder(.white.opacity(0.25)) }
                        }.buttonStyle(.press)
                    }.padding(.top, 4)
                }
                .padding(.leading, 36).padding(.vertical, 34)
                Spacer(minLength: 20)
                ViewThatFits(in: .horizontal) {
                    MochiTroupe(squad: squad, size: 108, lively: true).padding(.trailing, 36).padding(.bottom, 26)
                    MochiTroupe(squad: squad, size: 80, lively: true).padding(.trailing, 24).padding(.bottom, 26)
                    Color.clear.frame(width: 0)
                }
            }
        }
        .frame(height: 300)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(.white.opacity(0.12)) }
        .shadow(color: .black.opacity(0.35), radius: 24, y: 12)
        .contentShape(Rectangle())
        .onTapGesture(perform: open)
    }
}

private struct SquadTile: View {
    let squad: SquadListing
    let open: () -> Void
    @State private var hovered = false

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .bottom) {
                    SquadArt(squad: squad)
                    // As big as the tile allows: the troupe fills most of the width, the mochis overlap a little.
                    GeometryReader { geometry in
                        let count = CGFloat(max(1, squad.members.count))
                        let size = min(112, (geometry.size.width - 36) / (count * 0.88 + 0.12))
                        MochiTroupe(squad: squad, size: size, lively: hovered)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom).padding(.bottom, 8)
                    }
                }
                .frame(height: 170).clipped()
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Text(squad.name.text).font(.system(size: 15.5, weight: .semibold)).foregroundStyle(Desk.text).lineLimit(1)
                        CheckedSeal()
                        Spacer(minLength: 0)
                    }
                    Text(squad.tagline.text).font(.system(size: 12.5)).foregroundStyle(Desk.dim).lineSpacing(2).lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true).frame(minHeight: 34, alignment: .topLeading)
                    HStack(spacing: 14) {
                        if let kind = squad.kind {
                            Label(kind.title, systemImage: kind.symbol)
                        }
                        Label(t("\(squad.members.count) agents", "\(squad.members.count) Agenten"), systemImage: "person.2.fill")
                        Spacer(minLength: 0)
                        Text(t("Free", "Kostenlos")).fontWeight(.semibold).foregroundStyle(Desk.success)
                    }
                    .font(.system(size: 11.5, weight: .medium)).foregroundStyle(Desk.faint).labelStyle(.titleAndIcon)
                    .padding(.top, 2)
                }
                .padding(.horizontal, 16).padding(.vertical, 14)
            }
            .background(Desk.card)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Color.white.opacity(hovered ? 0.2 : 0.08)) }
            .shadow(color: .black.opacity(hovered ? 0.4 : 0.2), radius: hovered ? 18 : 8, y: hovered ? 10 : 4)
            .animation(.easeOut(duration: 0.18), value: hovered)
        }
        .buttonStyle(.press)
        .onHover { hovered = $0 }
    }
}

// MARK: - A squad's page

private struct SquadPage: View {
    let squad: SquadListing
    let add: () -> Void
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
            ZStack(alignment: .bottom) {
                SquadArt(squad: squad)
                MochiTroupe(squad: squad, size: 118, lively: true).padding(.bottom, 22)
            }
            .frame(height: 250)
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(.white.opacity(0.12)) }

            HStack(alignment: .center, spacing: 18) {
                Image(systemName: squad.symbol).font(.system(size: 26, weight: .semibold)).foregroundStyle(.white)
                    .frame(width: 68, height: 68)
                    .background(LinearGradient(colors: [Mochi.color(squad.palette.0), Mochi.color(squad.palette.1)], startPoint: .topLeading, endPoint: .bottomTrailing),
                                in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.white.opacity(0.2)) }
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 10) {
                        Text(squad.name.text).font(.system(size: 28, weight: .bold))
                        CheckedSeal()
                    }
                    Text(squad.tagline.text).font(.system(size: 14)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                    Text(t("by Mochi Squad", "von Mochi Squad")).font(.system(size: 12, weight: .medium)).foregroundStyle(Desk.faint)
                }
                Spacer(minLength: 16)
                VStack(alignment: .trailing, spacing: 6) {
                    Button(action: add) {
                        Label(t("Get squad", "Squad holen"), systemImage: "plus").font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Desk.onPrimary).padding(.horizontal, 22).frame(height: 42).background(Desk.primary, in: Capsule())
                    }.buttonStyle(.press).keyboardShortcut(.defaultAction)
                    Text(t("Free · \(squad.members.count) agents", "Kostenlos · \(squad.members.count) Agenten"))
                        .font(.system(size: 11.5, weight: .medium)).foregroundStyle(Desk.faint)
                }
            }
        }
    }

    private var main: some View {
        VStack(alignment: .leading, spacing: 40) {
            outcome
            section(t("Your team", "Dein Team")) {
                // The whole team in one row where it fits; otherwise rows of equal cards.
                let perRow = width >= 1100 ? squad.members.count : width >= 700 ? min(3, squad.members.count) : 2
                let rows = stride(from: 0, to: squad.members.count, by: max(1, perRow)).map { Array(squad.members[$0..<min($0 + max(1, perRow), squad.members.count)]) }
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { rowIndex, members in
                        HStack(alignment: .top, spacing: 14) {
                            ForEach(Array(members.enumerated()), id: \.element.name) { index, member in
                                MemberCard(squad: squad, member: member).frame(maxWidth: .infinity, maxHeight: .infinity)
                                    .rise(0.3 + Double(rowIndex * perRow + index) * 0.06, distance: 14)
                            }
                            ForEach(members.count..<max(1, perRow), id: \.self) { _ in Color.clear.frame(maxWidth: .infinity, maxHeight: 1) }
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title).font(.system(size: 18, weight: .semibold))
            content()
        }
    }

    /// The dream outcome: the result in one big sentence, then what exactly the user ends up with.
    private var outcome: some View {
        let (a, b) = squad.palette
        return VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 10) {
                Text(t("What you get", "Was du bekommst")).font(.system(size: 12, weight: .bold)).textCase(.uppercase).tracking(0.8)
                    .foregroundStyle(Mochi.color(a, factor: 1.15))
                Text((squad.promise ?? squad.tagline).text).font(.system(size: 30, weight: .bold)).lineSpacing(2)
                    .foregroundStyle(LinearGradient(colors: [Desk.text, Mochi.color(b, factor: 1.35)], startPoint: .leading, endPoint: .trailing))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .rise(0.08)
            if let outcomes = squad.outcomes, !outcomes.isEmpty {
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
            factBox(t("What the agents may do", "Was die Agenten dürfen")) {
                fact("folder.fill", t("Work only inside the squad's folder", "Arbeiten nur im Ordner des Squads"))
                fact("hand.raised.fill", t("Ask before anything goes online or costs money", "Fragen, bevor etwas online geht oder Geld kostet"))
                fact("lock.fill", t("No full access; you decide that per agent", "Kein Vollzugriff; das entscheidest du je Agent"))
            }
            if let needs = squad.needs, !needs.isEmpty {
                factBox(t("What you need", "Was du brauchst")) {
                    ForEach(Array(needs.enumerated()), id: \.offset) { _, need in fact("checkmark.circle.fill", need.text) }
                }
            }
            factBox(t("Details", "Details")) {
                row(t("Category", "Kategorie"), squad.kind?.title ?? "–")
                row(t("Agents", "Agenten"), "\(squad.members.count) + " + t("your coordinator", "dein Koordinator"))
                row(t("Price", "Preis"), t("Free", "Kostenlos"))
                row(t("Version", "Version"), "\(squad.version)")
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

/// A member as a character card: the mochi on its own colour, name, job, one sentence and what it delivers.
/// The full instruction stays one click away.
private struct MemberCard: View {
    let squad: SquadListing
    let member: SquadListing.Member
    @State private var showsBrief = false
    @State private var hovered = false

    var body: some View {
        let look = MochiLook(key: squad.avatar(of: member))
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
                .help(t("What \(member.name) is told", "Was \(member.name) gesagt bekommt"))
                .popover(isPresented: $showsBrief, arrowEdge: .bottom) { brief(look) }
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(member.name).font(.system(size: 15, weight: .bold))
                Text(member.job.text).font(.system(size: 11.5, weight: .semibold)).foregroundStyle(look.color).lineLimit(1)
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
                    Text(member.name).font(.system(size: 13.5, weight: .semibold))
                    Text(member.access == "read" ? t("Reads only, changes no files", "Liest nur, ändert keine Dateien")
                                                 : t("Works inside the squad's folder", "Arbeitet im Ordner des Squads"))
                        .font(.system(size: 11.5)).foregroundStyle(Desk.faint)
                }
            }
            Text(member.instructions.text).font(.system(size: 12.5)).foregroundStyle(Desk.dim).lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
            Text(t("You can change this at any time in the agent's settings.", "Das kannst du jederzeit in den Einstellungen des Agenten ändern."))
                .font(.system(size: 11)).foregroundStyle(Desk.faint)
        }
        .padding(16).frame(width: 340).preferredColorScheme(.dark)
    }
}

// MARK: - Adding a squad

private struct AddSquadSheet: View {
    let squad: SquadListing
    let cancel: () -> Void
    /// Installs into the folder; returns a problem to show, or nil when it worked.
    let install: (URL) -> String?
    @State private var folder: URL
    @State private var problem: String?

    init(squad: SquadListing, cancel: @escaping () -> Void, install: @escaping (URL) -> String?) {
        self.squad = squad
        self.cancel = cancel
        self.install = install
        _folder = State(initialValue: Marketplace.suggestedFolder(for: squad))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .bottom) {
                SquadArt(squad: squad)
                MochiTroupe(squad: squad, size: 72, lively: true).padding(.bottom, 12)
            }
            .frame(height: 150)
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(t("Add “\(squad.name.text)”", "„\(squad.name.text)“ hinzufügen")).font(.system(size: 20, weight: .bold))
                    Text(t("The squad gets its own folder. Your agents save everything they make there.",
                           "Der Squad bekommt einen eigenen Ordner. Dort legen deine Agenten alles ab, was sie machen."))
                        .explanation(13)
                }
                HStack(spacing: 10) {
                    Image(systemName: "folder.fill").foregroundStyle(Desk.accent)
                    Text(display(folder)).font(.system(size: 13, weight: .medium)).lineLimit(1).truncationMode(.middle)
                    Spacer()
                    Button(t("Change …", "Ändern …")) { chooseFolder() }.buttonStyle(.pill)
                }
                .padding(.horizontal, 12).frame(height: 46).field(12)
                VStack(alignment: .leading, spacing: 8) {
                    bullet("person.3.fill", t("\(squad.members.count) agents join: \(squad.members.map(\.name).joined(separator: ", ")). Your coordinator leads them.",
                                              "\(squad.members.count) Agenten kommen dazu: \(squad.members.map(\.name).joined(separator: ", ")). Dein Koordinator leitet sie an."))
                    bullet("lock.fill", t("They may only work inside this folder. Nothing is published or bought without your OK.",
                                          "Sie dürfen nur in diesem Ordner arbeiten. Ohne dein OK wird nichts veröffentlicht oder gekauft."))
                    bullet("slider.horizontal.3", t("Name, job, model and rights of every agent can be changed at any time.",
                                                    "Name, Aufgabe, Modell und Rechte jedes Agenten kannst du jederzeit ändern."))
                }
                if let problem {
                    Label(problem, systemImage: "exclamationmark.triangle.fill").font(.system(size: 12.5)).foregroundStyle(Desk.warning)
                        .fixedSize(horizontal: false, vertical: true)
                }
                HStack {
                    Button(t("Cancel", "Abbrechen"), action: cancel).buttonStyle(.pill).keyboardShortcut(.cancelAction)
                    Spacer()
                    Button(t("Add squad", "Squad hinzufügen")) { problem = install(folder) }.buttonStyle(.primaryPill).keyboardShortcut(.defaultAction)
                }
            }
            .padding(24)
        }
        .frame(width: 520)
    }

    private func bullet(_ symbol: String, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: symbol).font(.system(size: 12)).foregroundStyle(Desk.faint).frame(width: 18)
            Text(text).font(.system(size: 13)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
        }
    }

    private func display(_ folder: URL) -> String {
        let home = NSHomeDirectory()
        return folder.path.hasPrefix(home + "/") ? "~" + folder.path.dropFirst(home.count) : folder.path
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = t("Choose", "Auswählen")
        guard panel.runModal() == .OK, let url = panel.url else { return }
        folder = url
    }
}

/// The little moment after adding: the mochis hop in one after another, then the squad opens.
private struct ArrivalView: View {
    let arrival: MarketplaceView.Arrival
    let open: () -> Void
    let stay: () -> Void
    @State private var landed = 0
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        let squad = arrival.squad
        let members = squad.members.filter { arrival.done.added.contains($0.name) }
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea().onTapGesture(perform: stay)
            VStack(spacing: 22) {
                ZStack(alignment: .bottom) {
                    SquadArt(squad: squad)
                    HStack(alignment: .bottom, spacing: 4) {
                        ForEach(Array(members.enumerated()), id: \.offset) { index, member in
                            VStack(spacing: 6) {
                                MochiAvatar(key: squad.avatar(of: member), size: 70)
                                Text(member.name).font(.system(size: 12, weight: .semibold)).foregroundStyle(.white)
                            }
                            .opacity(index < landed ? 1 : 0)
                            .offset(y: index < landed ? 0 : -60)
                            .scaleEffect(index < landed ? 1 : 0.6, anchor: .bottom)
                        }
                    }
                    .padding(.bottom, 20)
                }
                .frame(height: 190)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                VStack(spacing: 8) {
                    Text(t("Your squad is here", "Dein Squad ist da")).font(.system(size: 22, weight: .bold))
                    Text(t("\(members.map(\.name).joined(separator: ", ")) are ready. Tell your coordinator what you have in mind, and the team gets going.",
                           "\(members.map(\.name).joined(separator: ", ")) sind bereit. Schreib deinem Koordinator, was du vorhast, dann legt das Team los."))
                        .font(.system(size: 13.5)).foregroundStyle(Desk.dim).multilineTextAlignment(.center).lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                    if !arrival.done.skipped.isEmpty {
                        Text(t("Already in the squad, so left out: \(arrival.done.skipped.joined(separator: ", ")).",
                               "Schon im Squad und darum ausgelassen: \(arrival.done.skipped.joined(separator: ", ")).")).font(.system(size: 12)).foregroundStyle(Desk.faint)
                    }
                }
                HStack(spacing: 10) {
                    Button(t("Stay in the marketplace", "Im Marketplace bleiben"), action: stay).buttonStyle(.pill)
                    Button(t("Open squad", "Zum Squad"), action: open).buttonStyle(.primaryPill).keyboardShortcut(.defaultAction)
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
        MarketplaceView(close: {}, newAgent: {}, market: Marketplace(cache: cache, bundled: catalog))
    }
    static func page(_ squad: SquadListing) -> some View { SquadPage(squad: squad, add: {}).background(Desk.canvas) }
    static func add(_ squad: SquadListing) -> some View { AddSquadSheet(squad: squad, cancel: {}, install: { _ in nil }) }
}
