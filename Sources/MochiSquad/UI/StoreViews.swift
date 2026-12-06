import SwiftUI

/// The store's name in one place.
enum Store {
    static var name: String { "Mochi Store" }
}

/// An app's or a skill's icon: a rounded square in its two colours with its symbol, lit from the top.
struct StoreIcon: View {
    let symbol: String
    let colors: (String, String)
    var size: CGFloat = 56
    /// The app's own logo; without one, the symbol on its colours.
    var image: NSImage? = nil

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.235, style: .continuous)
        if let image {
            Image(nsImage: image).resizable().interpolation(.high).aspectRatio(contentMode: .fit)
                .frame(width: size, height: size)
                .shadow(color: .black.opacity(0.35), radius: size * 0.12, y: size * 0.05)
        } else {
            symbolIcon(shape)
        }
    }

    private func symbolIcon(_ shape: RoundedRectangle) -> some View {
        ZStack {
            shape.fill(LinearGradient(colors: [Mochi.color(colors.0, factor: 1.05), Mochi.color(colors.1, factor: 0.85)],
                                      startPoint: .topLeading, endPoint: .bottomTrailing))
            shape.fill(LinearGradient(colors: [.white.opacity(0.22), .clear], startPoint: .top, endPoint: .center))
            Image(systemName: symbol).font(.system(size: size * 0.42, weight: .semibold)).foregroundStyle(.white)
                .shadow(color: .black.opacity(0.18), radius: 2, y: 1)
        }
        .frame(width: size, height: size)
        .overlay { shape.strokeBorder(.white.opacity(0.16), lineWidth: 1) }
        .shadow(color: Mochi.color(colors.0).opacity(0.28), radius: size * 0.22, y: size * 0.08)
    }
}

/// The button of a store entry: get, open, learned, update.
struct StoreButton: View {
    let title: String
    var prominent = true
    var done = false
    var large = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title).font(.system(size: large ? 14 : 12.5, weight: .bold)).lineLimit(1).fixedSize()
                .foregroundStyle(done ? Desk.dim : prominent ? Desk.onAccentFill : Desk.accent)
                .padding(.horizontal, large ? 22 : 16).frame(height: large ? 34 : 28)
                .background(done ? Desk.hover : prominent ? Desk.accentFill : Desk.accent.opacity(0.14), in: Capsule())
        }
        .buttonStyle(.press).disabled(done)
    }
}

/// One entry in a grid: icon, name, a line about it, the button. Like a row in an app store.
struct StoreRow: View {
    let symbol: String
    let colors: (String, String)
    let name: String
    let kind: String
    let tagline: String
    let button: StoreButton
    let open: () -> Void
    @State private var hovered = false

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            StoreIcon(symbol: symbol, colors: colors, size: 58)
            VStack(alignment: .leading, spacing: 3) {
                Text(name).font(.system(size: 14.5, weight: .semibold)).foregroundStyle(Desk.text).lineLimit(1)
                Text(kind).font(.system(size: 11.5, weight: .medium)).foregroundStyle(Desk.faint).lineLimit(1)
                Text(tagline).font(.system(size: 12.5)).foregroundStyle(Desk.dim).lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 2)
            }
            Spacer(minLength: 8)
            button
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(hovered ? Desk.hover : Desk.selected, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.white.opacity(hovered ? 0.14 : 0.07)) }
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .onTapGesture(perform: open)
        .onHover { hovered = $0 }
        .animation(.easeOut(duration: 0.15), value: hovered)
    }
}

/// The big card at the top of the store: calm surface, the colour only as a glow, the icon, and a preview of what
/// the entry does on the right.
struct StoreHero<Preview: View>: View {
    let eyebrow: String
    let symbol: String
    let colors: (String, String)
    let name: String
    let tagline: String
    let button: StoreButton
    var more: (() -> Void)?
    @ViewBuilder var preview: () -> Preview

    var body: some View {
        let glow = Mochi.color(colors.0)
        HStack(alignment: .center, spacing: 36) {
            VStack(alignment: .leading, spacing: 18) {
                Text(eyebrow).font(.system(size: 11.5, weight: .bold)).textCase(.uppercase).tracking(1.1)
                    .foregroundStyle(Mochi.color(colors.0, factor: 1.25))
                HStack(alignment: .center, spacing: 18) {
                    StoreIcon(symbol: symbol, colors: colors, size: 76)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(name).font(.system(size: 32, weight: .bold)).foregroundStyle(Desk.text).lineLimit(1).minimumScaleFactor(0.7)
                        HStack(spacing: 5) {
                            Text(t("Free · by Mochi Squad", "Kostenlos · von Mochi Squad")).font(.system(size: 12.5, weight: .medium)).foregroundStyle(Desk.faint)
                            VerifiedBadge(size: 13)
                        }
                    }
                }
                Text(tagline).font(.system(size: 15)).foregroundStyle(Desk.dim).lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true).frame(maxWidth: 420, alignment: .leading)
                HStack(spacing: 10) {
                    button
                    if let more {
                        Button(action: more) {
                            Text(t("Learn more", "Mehr erfahren")).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(Desk.text)
                                .padding(.horizontal, 16).frame(height: 28).background(Desk.hover, in: Capsule())
                                .overlay { Capsule().strokeBorder(Desk.edge) }
                        }.buttonStyle(.press)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            ViewThatFits(in: .horizontal) {
                preview().frame(width: 430)
                Color.clear.frame(width: 0, height: 0)
            }
        }
        .padding(34)
        .background {
            ZStack {
                Desk.selected
                RadialGradient(colors: [glow.opacity(0.22), .clear], center: UnitPoint(x: 0.95, y: 0), startRadius: 0, endRadius: 520)
                RadialGradient(colors: [Mochi.color(colors.1).opacity(0.12), .clear], center: UnitPoint(x: 0.1, y: 1.1), startRadius: 0, endRadius: 420)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Color.white.opacity(0.09)) }
    }
}

/// A drawing of the applications app for the store: a small window with its overview. Shapes only, no numbers or
/// names, so it never pretends to be real data.
struct ApplicationsSketch: View {
    private let bars: [CGFloat] = [0.18, 0.3, 0.22, 0.46, 0.38, 0.62, 0.5, 0.74, 0.58, 0.86, 0.7, 1]

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                ForEach([Color(red: 1, green: 0.37, blue: 0.34), Color(red: 1, green: 0.74, blue: 0.18), Color(red: 0.16, green: 0.79, blue: 0.25)], id: \.self) { color in
                    Circle().fill(color.opacity(0.85)).frame(width: 9, height: 9)
                }
                Spacer()
                HStack(spacing: 4) {
                    ForEach(0..<4, id: \.self) { index in
                        Capsule().fill(index == 0 ? Desk.pillSelected : .clear).frame(width: 46, height: 16)
                            .overlay { Capsule().fill(Desk.text.opacity(index == 0 ? 0.7 : 0.28)).frame(width: 26, height: 4) }
                    }
                }
                Spacer()
                Color.clear.frame(width: 39, height: 1)
            }
            .padding(.horizontal, 14).frame(height: 34)
            Rectangle().fill(Desk.rule).frame(height: 1)
            HStack(spacing: 0) {
                VStack(spacing: 10) {
                    ForEach(0..<5, id: \.self) { index in
                        RoundedRectangle(cornerRadius: 6, style: .continuous).fill(index == 1 ? Desk.accent.opacity(0.85) : Desk.hover).frame(width: 20, height: 20)
                    }
                    Spacer()
                }
                .padding(.vertical, 14).frame(width: 40)
                Rectangle().fill(Desk.rule).frame(width: 1)
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 0) {
                        ForEach(0..<4, id: \.self) { index in
                            VStack(alignment: .leading, spacing: 6) {
                                Capsule().fill(Desk.text.opacity(0.3)).frame(width: 44, height: 4)
                                Capsule().fill(Desk.text.opacity(0.85)).frame(width: index == 1 ? 30 : 38, height: 11)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            if index < 3 { Rectangle().fill(Desk.rule).frame(width: 1, height: 28).padding(.trailing, 12) }
                        }
                    }
                    HStack(alignment: .bottom, spacing: 5) {
                        ForEach(Array(bars.enumerated()), id: \.offset) { index, height in
                            RoundedRectangle(cornerRadius: 2, style: .continuous)
                                .fill(index == bars.count - 1 ? Desk.accent : Desk.text.opacity(0.22))
                                .frame(height: 80 * height)
                        }
                    }
                    .frame(height: 80, alignment: .bottom)
                    VStack(spacing: 0) {
                        ForEach(0..<4, id: \.self) { index in
                            HStack(spacing: 10) {
                                Capsule().fill(Desk.text.opacity(0.6)).frame(width: CGFloat(60 + index * 11 % 30), height: 5)
                                Capsule().fill(Desk.text.opacity(0.22)).frame(width: CGFloat(90 - index * 9), height: 5)
                                Spacer()
                                Capsule().fill([Desk.accent, Desk.warning, Desk.text.opacity(0.3), Desk.success][index].opacity(0.8)).frame(width: 34, height: 8)
                            }
                            .frame(height: 22)
                            if index < 3 { Rectangle().fill(Desk.rule).frame(height: 1) }
                        }
                    }
                }
                .padding(16)
            }
        }
        .background(Desk.canvas, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.white.opacity(0.12)) }
        .shadow(color: .black.opacity(0.5), radius: 30, y: 18)
        .accessibilityHidden(true)
    }
}

/// A skill's steps for the hero: who does what, in order.
struct SkillStepsSketch: View {
    let skill: SkillListing

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(skill.members.prefix(5).enumerated()), id: \.offset) { index, member in
                HStack(spacing: 12) {
                    Text("\(index + 1)").font(.system(size: 11, weight: .bold).monospacedDigit()).foregroundStyle(Desk.onAccentFill)
                        .frame(width: 22, height: 22).background(Mochi.color(index % 2 == 0 ? skill.palette.0 : skill.palette.1, factor: 0.9), in: Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text(member.job.text).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(Desk.text).lineLimit(1)
                        if let handoff = member.handoff {
                            Text(handoff.text).font(.system(size: 11)).foregroundStyle(Desk.faint).lineLimit(1)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 8)
                if index < min(skill.members.count, 5) - 1 {
                    Rectangle().fill(Desk.edge).frame(width: 1, height: 8).padding(.leading, 11)
                }
            }
        }
        .padding(16)
        .background(Desk.canvas, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.white.opacity(0.1)) }
        .accessibilityHidden(true)
    }
}

// MARK: - The App Store page

/// The App Store: apps for Mochi, each with a page of its own in the window. One click and the app sits in the
/// sidebar. Skills are not sold here; they are added in the skill library.
struct AppStoreView: View {
    let close: () -> Void

    @ObservedObject private var apps = MochiApps.shared
    @EnvironmentObject private var library: SkillStore
    @EnvironmentObject private var nav: Navigation
    @EnvironmentObject private var settings: SettingsStore
    @State private var shown: String?
    @State private var problem: String?

    private var mochi: String { settings.value.coordinatorName }
    private var page: MochiAppListing? { shown.flatMap { id in MochiAppListing.all.first { $0.id == id } } }

    var body: some View {
        VStack(spacing: 0) {
            PageHeader(symbol: "storefront.fill", title: Store.name,
                       back: page != nil ? { withAnimation(.easeOut(duration: 0.22)) { shown = nil } } : nil,
                       backHelp: t("Back to all apps", "Zurück zu allen Apps"),
                       close: close, closeHelp: t("Close the store", "Store schließen")) { EmptyView() } trailing: { EmptyView() }
            Rectangle().fill(Desk.rule).frame(height: 1)
            ZStack {
                if let page {
                    AppStorePage(app: page, installed: apps.isInstalled(page.id), install: { install(page) }, open: { openApp(page) })
                        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
                } else {
                    front.transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Desk.canvas)
        .alert(AppPaths.appName, isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })) {
            Button("OK") { problem = nil }
        } message: { Text(problem ?? "") }
        .task {
            // Test copies only: open an app's page at launch (MOCHI_OPEN=marketplace/<id>).
            let parts = (TestHook.open ?? "").split(separator: "/").map(String.init)
            if parts.count > 1, parts[0] == "marketplace" { shown = parts[1] }
        }
    }

    private var front: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 44) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(t("Apps for \(mochi)", "Apps für \(mochi)")).font(.system(size: 40, weight: .bold)).tracking(-0.8)
                    Text(t("Each app gives \(mochi) a page of its own for one part of your work. One click, and it sits in your sidebar.",
                           "Jede App gibt \(mochi) eine eigene Seite für einen Teil deiner Arbeit. Ein Klick, und sie sitzt in deiner Seitenleiste."))
                        .font(.system(size: 16)).foregroundStyle(Desk.dim).frame(maxWidth: 620, alignment: .leading)
                }
                .rise(0, distance: 12)
                if let star = MochiAppListing.all.first { featured(star).rise(0.05, distance: 16) }
                VStack(alignment: .leading, spacing: 16) {
                    Text(t("All apps", "Alle Apps")).font(.system(size: 20, weight: .semibold))
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 16) {
                        ForEach(MochiAppListing.shelf) { app in card(app) }
                    }
                }
                .rise(0.1)
                HStack(spacing: 10) {
                    Image(systemName: "lock.shield").foregroundStyle(Desk.faint)
                    Text(t("Apps bring no code of their own. Your data stays on this Mac; \(mochi) works with your own Claude or ChatGPT plan.",
                           "Apps bringen keinen eigenen Code mit. Deine Daten bleiben auf diesem Mac, \(mochi) arbeitet mit deinem eigenen Claude- oder ChatGPT-Abo."))
                        .font(.system(size: 12.5)).foregroundStyle(Desk.faint)
                }
            }
            .padding(.horizontal, 48).padding(.top, 40).padding(.bottom, 56)
            .frame(maxWidth: 1200).frame(maxWidth: .infinity)
        }
    }

    private func featured(_ app: MochiAppListing) -> some View {
        let glow = Mochi.color(app.colors.0)
        return HStack(alignment: .center, spacing: 40) {
            VStack(alignment: .leading, spacing: 20) {
                Text(t("New", "Neu")).font(.system(size: 11, weight: .bold)).textCase(.uppercase).tracking(1.2)
                    .foregroundStyle(Mochi.color(app.colors.0, factor: 1.3))
                StoreIcon(symbol: app.symbol, colors: app.colors, size: 84, image: app.icon)
                VStack(alignment: .leading, spacing: 8) {
                    Text(app.name.text).font(.system(size: 34, weight: .bold)).tracking(-0.5)
                    Text(app.tagline.text).font(.system(size: 15.5)).foregroundStyle(Desk.dim).lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true).frame(maxWidth: 380, alignment: .leading)
                }
                HStack(spacing: 14) {
                    getButton(app, large: true)
                    Button { withAnimation(.easeOut(duration: 0.22)) { shown = app.id } } label: {
                        Text(t("Details", "Details")).font(.system(size: 13, weight: .semibold)).foregroundStyle(Desk.text)
                            .padding(.horizontal, 18).frame(height: 34).background(Desk.hover, in: Capsule())
                            .overlay { Capsule().strokeBorder(Desk.edge) }
                    }.buttonStyle(.press)
                }
                HStack(spacing: 16) {
                    fact("gift", t("Free", "Kostenlos"))
                    fact("internaldrive", t("Data on your Mac", "Daten auf deinem Mac"))
                    fact("person.crop.circle.badge.checkmark", t("Your own plan", "Dein eigenes Abo"))
                }
                .padding(.top, 4)
            }
            .frame(width: 400, alignment: .leading)
            Group {
                if let shot = app.screenshots.first, let picture = app.picture(shot.file) {
                    Image(nsImage: picture).resizable().aspectRatio(contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.white.opacity(0.12)) }
                        .shadow(color: .black.opacity(0.5), radius: 30, y: 18)
                } else {
                    ApplicationsSketch()
                }
            }
            .frame(maxWidth: .infinity).padding(.vertical, 6)
        }
        .padding(40)
        .background {
            ZStack {
                Desk.selected
                RadialGradient(colors: [glow.opacity(0.28), .clear], center: UnitPoint(x: 0.85, y: 0.15), startRadius: 0, endRadius: 600)
                RadialGradient(colors: [Mochi.color(app.colors.1).opacity(0.14), .clear], center: UnitPoint(x: 0.05, y: 1.05), startRadius: 0, endRadius: 480)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(LinearGradient(colors: [.white.opacity(0.16), .white.opacity(0.04)], startPoint: .top, endPoint: .bottom))
        }
        .shadow(color: .black.opacity(0.4), radius: 30, y: 16)
    }

    private func fact(_ symbol: String, _ text: String) -> some View {
        Label(text, systemImage: symbol).font(.system(size: 12, weight: .medium)).foregroundStyle(Desk.faint)
    }

    private func card(_ app: MochiAppListing) -> some View {
        AppStoreCard(app: app, button: getButton(app), open: { if !app.soon { withAnimation(.easeOut(duration: 0.22)) { shown = app.id } } })
    }

    @ViewBuilder private func getButton(_ app: MochiAppListing, large: Bool = false) -> some View {
        if app.soon {
            Text(t("Soon", "Bald")).font(.system(size: 12, weight: .semibold)).foregroundStyle(Desk.faint)
                .padding(.horizontal, 14).frame(height: 28).background(Desk.hover, in: Capsule())
        } else if apps.isInstalled(app.id) {
            StoreButton(title: t("Open", "Öffnen"), prominent: false, large: large) { openApp(app) }
        } else {
            StoreButton(title: t("Get", "Laden"), large: large) { install(app) }
        }
    }

    private func install(_ app: MochiAppListing) {
        guard apps.install(app, skills: library) else {
            problem = t("The app could not be installed. Check that there is room on your Mac and try again.",
                        "Die App ließ sich nicht installieren. Prüf, ob auf deinem Mac noch Platz ist, und versuch es noch einmal.")
            return
        }
        AppState.shared.followSendingPlan(JobApplicationStore.shared.plan)
        AppState.shared.followFinance(FinanceStore.shared.settings)
        openApp(app)
    }

    private func openApp(_ app: MochiAppListing) {
        close()
        withAnimation(.easeOut(duration: 0.2)) { nav.app = app.id }
    }
}

/// An app in the store's grid.
private struct AppStoreCard<Button: View>: View {
    let app: MochiAppListing
    let button: Button
    let open: () -> Void
    @State private var hovered = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                StoreIcon(symbol: app.symbol, colors: app.colors, size: 60, image: app.icon).saturation(app.soon ? 0.35 : 1).opacity(app.soon ? 0.75 : 1)
                Spacer()
                button
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(app.name.text).font(.system(size: 16, weight: .semibold))
                Text(app.category.text).font(.system(size: 12, weight: .medium)).foregroundStyle(Desk.faint)
            }
            Text(app.tagline.text).font(.system(size: 13)).foregroundStyle(Desk.dim).lineSpacing(2).lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(20)
        .frame(maxWidth: .infinity, minHeight: 200, alignment: .topLeading)
        .background(hovered && !app.soon ? Desk.hover : Desk.selected, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Color.white.opacity(hovered && !app.soon ? 0.14 : 0.07)) }
        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .onTapGesture(perform: open)
        .onHover { hovered = $0 }
        .animation(.easeOut(duration: 0.15), value: hovered)
    }
}

/// An app's page, as in a good app store: the head with the button and the key facts, the screenshots, then what it
/// does, how it treats your data and the details.
private struct AppStorePage: View {
    let app: MochiAppListing
    let installed: Bool
    let install: () -> Void
    let open: () -> Void
    @State private var zoomed: Int?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                head.padding(.bottom, 26)
                facts.padding(.bottom, 34)
                gallery.padding(.bottom, 40)
                HStack(alignment: .top, spacing: 56) {
                    about.frame(maxWidth: .infinity, alignment: .leading)
                    privacy.frame(width: 320)
                }
                .padding(.bottom, 44)
                information
            }
            .padding(.horizontal, 48).padding(.top, 36).padding(.bottom, 56)
            .frame(maxWidth: 1200).frame(maxWidth: .infinity)
        }
        .overlay {
            if let zoomed, let picture = app.picture(app.screenshots[zoomed].file) {
                ZStack {
                    Color.black.opacity(0.75).ignoresSafeArea().onTapGesture { withAnimation(.easeOut(duration: 0.18)) { self.zoomed = nil } }
                    Image(nsImage: picture).resizable().aspectRatio(contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .shadow(color: .black.opacity(0.6), radius: 40, y: 20)
                        .padding(48)
                        .onTapGesture { withAnimation(.easeOut(duration: 0.18)) { self.zoomed = nil } }
                }
                .transition(.opacity)
            }
        }
    }

    /// Icon, name, line and publisher; price and button top right on one line.
    private var head: some View {
        HStack(alignment: .center, spacing: 26) {
            StoreIcon(symbol: app.symbol, colors: app.colors, size: 128, image: app.icon)
            VStack(alignment: .leading, spacing: 6) {
                Text(app.name.text).font(.system(size: 36, weight: .bold)).tracking(-0.6)
                Text(app.tagline.text).font(.system(size: 16)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 5) {
                    Text("Mochi Squad").font(.system(size: 13, weight: .medium)).foregroundStyle(Desk.accent)
                    VerifiedBadge(size: 14)
                }
            }
            Spacer(minLength: 20)
            // Top right, on one line: what it costs, then the button.
            HStack(spacing: 12) {
                Text(installed ? t("In your sidebar", "In deiner Seitenleiste") : t("Free", "Kostenlos"))
                    .font(.system(size: 12.5)).foregroundStyle(Desk.faint)
                if installed { StoreButton(title: t("Open", "Öffnen"), prominent: false, large: true, action: open) }
                else { StoreButton(title: t("Get", "Laden"), large: true, action: install) }
            }
        }
    }

    /// Four facts in a row under the head, as in the Mac App Store: a small heading, the value large, a short line.
    private var facts: some View {
        let items: [(String, String, String)] = [
            (t("Category", "Kategorie"), app.category.text, t("App for Mochi", "App für Mochi")),
            (t("Price", "Preis"), t("Free", "Kostenlos"), t("no subscription", "ohne Abo")),
            (t("Your data", "Deine Daten"), "Mac", t("stays on this Mac", "bleiben auf dem Mac")),
            (t("Languages", "Sprachen"), "DE", t("+ English", "+ Englisch")),
        ]
        return HStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                VStack(spacing: 6) {
                    Text(item.0.uppercased()).font(.system(size: 10.5, weight: .semibold)).tracking(0.7).foregroundStyle(Desk.faint)
                    Text(item.1).font(.system(size: 20, weight: .semibold)).foregroundStyle(Desk.dim)
                    Text(item.2).font(.system(size: 11.5)).foregroundStyle(Desk.faint)
                }
                .frame(maxWidth: .infinity)
                if index < items.count - 1 { Rectangle().fill(Desk.edge).frame(width: 1, height: 44) }
            }
        }
        .padding(.vertical, 16)
        .overlay(alignment: .top) { Rectangle().fill(Desk.edge).frame(height: 1) }
        .overlay(alignment: .bottom) { Rectangle().fill(Desk.edge).frame(height: 1) }
    }

    /// The screenshots, made with invented data, side by side; a click shows one large.
    private var gallery: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 20) {
                ForEach(Array(app.screenshots.enumerated()), id: \.offset) { index, shot in
                    VStack(alignment: .leading, spacing: 12) {
                        if let picture = app.picture(shot.file) {
                            Image(nsImage: picture).resizable().aspectRatio(contentMode: .fit)
                                .frame(width: 560)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.white.opacity(0.1)) }
                                .shadow(color: .black.opacity(0.45), radius: 18, y: 10)
                                .onTapGesture { withAnimation(.easeOut(duration: 0.18)) { zoomed = index } }
                        }
                        Text(shot.caption.text).font(.system(size: 13, weight: .semibold)).foregroundStyle(Desk.dim)
                    }
                }
            }
            .padding(.vertical, 12).padding(.horizontal, 2)
        }
    }

    private var about: some View {
        VStack(alignment: .leading, spacing: 22) {
            Text(t("About this app", "Über diese App")).font(.system(size: 20, weight: .semibold))
            Text(app.description.text).font(.system(size: 14.5)).foregroundStyle(Desk.dim).lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 28, alignment: .topLeading), GridItem(.flexible(), spacing: 28, alignment: .topLeading)],
                      alignment: .leading, spacing: 22) {
                ForEach(Array(app.features.enumerated()), id: \.offset) { _, feature in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: feature.symbol).font(.system(size: 14, weight: .semibold)).foregroundStyle(Mochi.color(app.colors.0, factor: 1.2))
                            .frame(width: 32, height: 32).background(Mochi.color(app.colors.0).opacity(0.12), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(feature.title.text).font(.system(size: 13.5, weight: .semibold))
                            Text(feature.text.text).font(.system(size: 12.5)).foregroundStyle(Desk.dim).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            .padding(.top, 4)
        }
    }

    /// How the app treats data, in the manner of a privacy label.
    private var privacy: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(t("Privacy", "Datenschutz")).font(.system(size: 20, weight: .semibold))
            VStack(alignment: .leading, spacing: 14) {
                Image(systemName: "hand.raised.fill").font(.system(size: 22)).foregroundStyle(Desk.accent)
                Text(app.id == FinanceStore.appID ? t("Your money data stays on your Mac", "Deine Finanzdaten bleiben auf deinem Mac")
                                                  : t("No data leaves your Mac through this app", "Diese App gibt keine Daten von deinem Mac weiter"))
                    .font(.system(size: 14.5, weight: .semibold)).fixedSize(horizontal: false, vertical: true)
                VStack(alignment: .leading, spacing: 9) {
                    if app.id == FinanceStore.appID {
                        point(t("Bookings and receipts are stored on this Mac only", "Buchungen und Belege liegen nur auf diesem Mac"))
                        point(t("Bank access is read only; it can never pay", "Bankzugriff nur lesend, zahlen kann er nie"))
                        point(t("Your bank key stays in the macOS keychain", "Dein Bankschlüssel bleibt im macOS-Schlüsselbund"))
                        point(t("Receipts are read by your own Claude or ChatGPT plan, or on the Mac only if you choose", "Belege liest dein eigenes Claude- oder ChatGPT-Abo, oder auf Wunsch nur der Mac"))
                        point(t("No Mochi server, no tracking", "Kein Mochi-Server, kein Tracking"))
                    } else {
                        point(t("Applications are stored on this Mac only", "Bewerbungen liegen nur auf diesem Mac"))
                        point(t("No Mochi server, no tracking", "Kein Mochi-Server, kein Tracking"))
                        point(t("Mail is read and sent only through services you connected", "Mails nur über Dienste, die du verbunden hast"))
                        point(t("Nothing is sent before you switch the plan on", "Gesendet wird erst, wenn du den Plan einschaltest"))
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Desk.selected, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Desk.edge) }
        }
    }

    private func point(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: "checkmark").font(.system(size: 10, weight: .bold)).foregroundStyle(Desk.success)
            Text(text).font(.system(size: 12.5)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
        }
    }

    private var information: some View {
        let rows: [(String, String)] = [
            (t("Publisher", "Anbieter"), t("Mochi Squad (verified)", "Mochi Squad (verifiziert)")),
            (t("Category", "Kategorie"), app.category.text),
            (t("Works with", "Läuft mit"), t("Your Claude or ChatGPT plan", "Deinem Claude- oder ChatGPT-Abo")),
            (t("Requires", "Voraussetzung"), t("macOS 14 or later", "macOS 14 oder neuer")),
            (t("Languages", "Sprachen"), t("German, English", "Deutsch, Englisch")),
            (t("Price", "Preis"), t("Free", "Kostenlos")),
        ]
        return VStack(alignment: .leading, spacing: 16) {
            Text(t("Information", "Informationen")).font(.system(size: 20, weight: .semibold))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 32, alignment: .topLeading), count: 3), alignment: .leading, spacing: 0) {
                ForEach(rows, id: \.0) { row in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(row.0).font(.system(size: 12)).foregroundStyle(Desk.faint)
                        Text(row.1).font(.system(size: 13.5, weight: .medium)).fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 14)
                    .overlay(alignment: .top) { Rectangle().fill(Desk.rule).frame(height: 1) }
                }
            }
        }
    }
}


/// The publisher is verified: Mochi Squad checks and publishes every app in the store itself.
struct VerifiedBadge: View {
    var size: CGFloat = 14
    var body: some View {
        Image(systemName: "checkmark.seal.fill")
            .font(.system(size: size, weight: .semibold))
            .symbolRenderingMode(.palette)
            .foregroundStyle(.white, Desk.accent)
            .help(t("Verified publisher: checked and published by Mochi Squad", "Verifizierter Anbieter: von Mochi Squad geprüft und veröffentlicht"))
            .accessibilityLabel(t("Verified", "Verifiziert"))
    }
}
