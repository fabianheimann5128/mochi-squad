import AppKit
import Charts
import SwiftUI

/// The page of the Mochi app "Shopping": searches with their options, the watchlist with price history, and the
/// price alerts. A page of its own in the main window, like "Job applications".
struct ShoppingView: View {
    let close: () -> Void
    /// Opens Mochi's chat with a sentence: sent at once (`true`) or put into the message field.
    var ask: (String, Bool) -> Void = { _, _ in }

    enum Tab: String, CaseIterable, Identifiable {
        case search, watchlist, alerts
        var id: String { rawValue }
        var title: String {
            switch self {
            case .search: return t("Search", "Suche")
            case .watchlist: return t("Watchlist", "Merkliste")
            case .alerts: return t("Price alerts", "Preisalarme")
            }
        }
        var symbol: String {
            switch self {
            case .search: return "magnifyingglass"
            case .watchlist: return "heart"
            case .alerts: return "bell"
            }
        }
    }

    @ObservedObject private var store = ShoppingStore.shared
    @EnvironmentObject private var settings: SettingsStore
    @State private var tab = Tab.search
    @State private var selected: UUID?
    @State private var query = ""

    private var mochi: String { settings.value.coordinatorName }
    private var detail: WatchItem? { selected.flatMap { id in store.items.first { $0.id == id } } }

    var body: some View {
        VStack(spacing: 0) {
            PageHeader(symbol: MochiAppListing.shopping.symbol, title: MochiAppListing.shopping.name.text, close: close,
                       closeHelp: t("Close the app", "App schließen")) {
                tabs.padding(.leading, 14)
            } trailing: {
                if tab == .watchlist, !store.items.isEmpty {
                    PageSearchField(prompt: t("Search the watchlist", "Merkliste durchsuchen"), text: $query, width: 220)
                }
            }
            Rectangle().fill(Desk.rule).frame(height: 1)
            HStack(spacing: 0) {
                Group {
                    switch tab {
                    case .search: ShoppingSearchTab(store: store, mochi: mochi, ask: ask, watched: { tab = .watchlist; selected = $0 })
                    case .watchlist: WatchlistTab(store: store, query: query, mochi: mochi, selected: $selected, search: { tab = .search })
                    case .alerts: AlertsTab(store: store, mochi: mochi, selected: $selected, ask: ask)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                if let detail, tab != .search {
                    Rectangle().fill(Desk.rule).frame(width: 1)
                    WatchDetail(item: detail, store: store, close: { withAnimation(.easeOut(duration: 0.18)) { selected = nil } })
                        .frame(width: 380)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                }
            }
            .animation(.easeOut(duration: 0.2), value: selected)
        }
        .background(Desk.canvas)
        .task {
            store.readInbox(projects: settings.projects)
            // Test copies only: MOCHI_OPEN=shopping/<tab>[/<product>] opens a tab (and a product), for screenshots.
            let parts = (TestHook.open ?? "").split(separator: "/").map(String.init)
            if parts.count > 1, let wanted = Tab(rawValue: parts[1]) { tab = wanted }
            if parts.count > 2 { selected = store.items.first { $0.title.localizedCaseInsensitiveContains(parts[2]) }?.id }
        }
    }

    private var tabs: some View {
        HStack(spacing: 4) {
            ForEach(Tab.allCases) { item in
                Button { withAnimation(.easeOut(duration: 0.18)) { tab = item } } label: {
                    HStack(spacing: 6) {
                        Image(systemName: item.symbol).font(.system(size: 11, weight: .semibold))
                        Text(item.title).font(.system(size: 13, weight: tab == item ? .semibold : .medium))
                        if item == .alerts, case let reached = store.alarms.filter(\.targetReached).count, reached > 0 {
                            Text("\(reached)").font(.system(size: 10.5, weight: .bold).monospacedDigit()).foregroundStyle(.white)
                                .padding(.horizontal, 5).frame(minWidth: 16, minHeight: 16).background(Desk.success, in: Capsule())
                        }
                    }
                    .foregroundStyle(tab == item ? Desk.text : Desk.dim)
                    .padding(.horizontal, 12).frame(height: 30)
                    .background(tab == item ? Desk.pillSelected : .clear, in: Capsule())
                    .contentShape(Capsule())
                }
                .buttonStyle(.press)
            }
        }
        .padding(3).background(Desk.hover, in: Capsule()).overlay { Capsule().strokeBorder(Desk.edge) }
    }
}

// MARK: - Shared pieces

/// The product's picture from its own page (kept on this Mac), or, while there is none, its symbol on a quiet tile.
struct ProductImage: View {
    var link: String? = nil
    let image: String?
    let symbol: String
    var height: CGFloat = 150
    var corner: CGFloat = 12
    @State private var picture: NSImage?

    var body: some View {
        ZStack {
            if let picture {
                // Product shots mostly stand on white: a light tile lets them sit as they were photographed.
                Color.white
                Image(nsImage: picture).resizable().interpolation(.high).aspectRatio(contentMode: .fit).padding(height * 0.07)
                    .transition(.opacity)
            } else {
                LinearGradient(colors: [Color(white: 0.17), Color(white: 0.12)], startPoint: .top, endPoint: .bottom)
                Image(systemName: symbol).font(.system(size: height * 0.3, weight: .light)).foregroundStyle(Color(white: 0.55))
            }
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: corner, style: .continuous).strokeBorder(Desk.edge) }
        .task(id: (link ?? "") + "|" + (image ?? "")) {
            let images = ProductImages.shared
            if let hit = images.cached(link: link, image: image) { picture = hit; return }
            picture = nil
            let fetched = await images.picture(link: link, image: image)
            withAnimation(.easeOut(duration: 0.25)) { picture = fetched }
        }
    }
}

/// "▼ 12 %" in green for a drop, "▲ 4 %" in a quiet tone for a rise.
private struct ChangeBadge: View {
    let change: Double
    var body: some View {
        let down = change < -0.0005
        HStack(spacing: 3) {
            Image(systemName: down ? "arrow.down.right" : change > 0.0005 ? "arrow.up.right" : "arrow.right").font(.system(size: 9, weight: .bold))
            Text(abs(change).formatted(.percent.precision(.fractionLength(0)))).font(.system(size: 11.5, weight: .semibold).monospacedDigit())
        }
        .foregroundStyle(down ? Desk.success : Desk.dim)
        .padding(.horizontal, 7).frame(height: 20)
        .background((down ? Desk.success : Desk.text).opacity(down ? 0.14 : 0.07), in: Capsule())
    }
}

private struct Tag: View {
    let text: String
    var symbol: String? = nil
    var tint: Color = Desk.accent
    var body: some View {
        HStack(spacing: 4) {
            if let symbol { Image(systemName: symbol).font(.system(size: 9.5, weight: .bold)) }
            Text(text).font(.system(size: 11, weight: .semibold))
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 8).frame(height: 21)
        .background(tint.opacity(0.14), in: Capsule())
    }
}

private struct RowHover: ButtonStyle {
    @State private var hovered = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(hovered || configuration.isPressed ? Desk.hover : .clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .onHover { hovered = $0 }
    }
}

private extension Date {
    var short: String { formatted(.dateTime.day().month(.abbreviated)) }
    var shortTime: String { formatted(.dateTime.day().month(.abbreviated).hour().minute()) }
    /// "today, 14:05", "yesterday", "3 Dec"
    var relative: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(self) { return t("today, ", "heute, ") + formatted(.dateTime.hour().minute()) }
        if calendar.isDateInYesterday(self) { return t("yesterday", "gestern") }
        return short
    }
}

private func openLink(_ link: String?) {
    if let link, link.hasPrefix("http"), let url = URL(string: link) { NSWorkspace.shared.open(url) }
}

// MARK: - Search

private struct ShoppingSearchTab: View {
    @ObservedObject var store: ShoppingStore
    let mochi: String
    let ask: (String, Bool) -> Void
    let watched: (UUID) -> Void
    @State private var text = ""
    @State private var shown: UUID?
    @FocusState private var focused: Bool

    private var search: ShoppingSearch? { (shown.flatMap { id in store.searches.first { $0.id == id } }) ?? store.recent.first }

    var body: some View {
        VStack(spacing: 0) {
            askBar.padding(.horizontal, 32).padding(.top, 24).padding(.bottom, 20)
            if store.searches.isEmpty {
                empty
            } else {
                Rectangle().fill(Desk.rule).frame(height: 1)
                HStack(spacing: 0) {
                    list.frame(width: 290)
                    Rectangle().fill(Desk.rule).frame(width: 1)
                    if let search { SearchResult(search: search, store: store, watched: watched).id(search.id) }
                }
            }
        }
    }

    private var askBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "sparkle.magnifyingglass").font(.system(size: 17, weight: .medium)).foregroundStyle(Desk.accent)
            TextField(t("What are you looking for? Say it as you would to a friend.", "Was suchst du? Sag es, wie du es einem Freund sagen würdest."), text: $text)
                .textFieldStyle(.plain).font(.system(size: 15.5)).focused($focused)
                .onSubmit(send)
            if !text.trimmingCharacters(in: .whitespaces).isEmpty {
                Button(action: send) {
                    HStack(spacing: 6) {
                        Text(t("Let \(mochi) search", "\(mochi) suchen lassen")).font(.system(size: 13, weight: .semibold))
                        Image(systemName: "arrow.up").font(.system(size: 11, weight: .bold))
                    }
                    .foregroundStyle(Desk.onAccentFill).padding(.horizontal, 14).frame(height: 32)
                    .background(Desk.accentFill, in: Capsule())
                }
                .buttonStyle(.press)
                .transition(.opacity.combined(with: .scale(scale: 0.9)))
            }
        }
        .padding(.leading, 18).padding(.trailing, 9).frame(height: 54)
        .background(Desk.selected, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(focused ? Desk.accent.opacity(0.55) : Desk.edge) }
        .animation(.easeOut(duration: 0.15), value: text.isEmpty)
        .frame(maxWidth: 920).frame(maxWidth: .infinity)
    }

    private func send() {
        let wanted = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !wanted.isEmpty else { return }
        text = ""
        ask(t("Find me this, following the skill “Shopping”: ", "Finde für mich, nach dem Skill „Shopping“: ") + wanted, true)
    }

    private var empty: some View {
        VStack(spacing: 30) {
            VStack(spacing: 10) {
                Text(t("Tell \(mochi) what you need", "Sag \(mochi), was du brauchst")).font(.system(size: 26, weight: .semibold)).tracking(-0.4)
                Text(t("\(mochi) asks at most two questions, compares merchants by the real final price and gives you three options, the best first.",
                       "\(mochi) fragt höchstens zweimal nach, vergleicht die Händler nach dem echten Endpreis und gibt dir drei Optionen, die beste zuerst."))
                    .font(.system(size: 14.5)).foregroundStyle(Desk.dim).multilineTextAlignment(.center).frame(maxWidth: 520)
            }
            VStack(spacing: 8) {
                ForEach([t("Noise-cancelling headphones for the train, up to 250 €", "Kopfhörer mit Noise Cancelling für die Bahn, bis 250 €"),
                         t("An office chair for long days, delivered this week", "Ein Bürostuhl für lange Tage, Lieferung diese Woche"),
                         t("A good espresso machine for beginners", "Eine gute Siebträgermaschine für Einsteiger")], id: \.self) { example in
                    Button { text = example; focused = true } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "text.bubble").font(.system(size: 12)).foregroundStyle(Desk.faint)
                            Text(example).font(.system(size: 13.5)).foregroundStyle(Desk.dim)
                            Spacer()
                            Image(systemName: "arrow.up.left").font(.system(size: 10, weight: .semibold)).foregroundStyle(Desk.faint)
                        }
                        .padding(.horizontal, 14).frame(width: 460, height: 40)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(RowHover())
                }
            }
            HStack(spacing: 28) {
                promise("eurosign.circle", t("Final price with shipping", "Endpreis mit Versand"))
                promise("ticket", t("Coupons, honestly tested", "Gutscheine, ehrlich getestet"))
                promise("hand.raised", t("You buy, \(mochi) never does", "Du kaufst, \(mochi) nie"))
            }
            .padding(.top, 6)
        }
        .padding(.bottom, 60)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func promise(_ symbol: String, _ text: String) -> some View {
        Label(text, systemImage: symbol).font(.system(size: 12.5, weight: .medium)).foregroundStyle(Desk.faint)
    }

    private var list: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 2) {
                Text(t("Your searches", "Deine Suchen")).font(.system(size: 12, weight: .semibold)).foregroundStyle(Desk.faint)
                    .padding(.horizontal, 12).padding(.bottom, 6)
                ForEach(store.recent) { item in
                    let on = item.id == search?.id
                    Button { shown = item.id } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.query).font(.system(size: 13, weight: .semibold)).foregroundStyle(on ? Desk.text : Desk.text.opacity(0.88))
                                .lineLimit(2).multilineTextAlignment(.leading)
                            HStack(spacing: 5) {
                                Text(item.date.relative)
                                if let best = item.offers.map(\.total).min(), let currency = item.offers.first?.currency {
                                    Text("·")
                                    Text(t("from ", "ab ") + Money.text(best, currency))
                                }
                            }
                            .font(.system(size: 11.5).monospacedDigit()).foregroundStyle(Desk.faint)
                        }
                        .padding(.horizontal, 12).padding(.vertical, 10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(on ? Desk.pillSelected.opacity(0.7) : .clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.press)
                    .contextMenu {
                        Button(t("Remove", "Entfernen"), role: .destructive) { store.removeSearch(item.id); if shown == item.id { shown = nil } }
                    }
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 18)
        }
    }
}

/// One search: what was asked, what Mochi assumed, the best option large and the others beside it.
private struct SearchResult: View {
    let search: ShoppingSearch
    @ObservedObject var store: ShoppingStore
    let watched: (UUID) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(search.query).font(.system(size: 24, weight: .semibold)).tracking(-0.4).fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 6) {
                        Text(search.date.shortTime)
                        Text("·")
                        Text(search.offers.count == 1 ? t("1 option", "1 Option") : t("\(search.offers.count) options", "\(search.offers.count) Optionen"))
                    }
                    .font(.system(size: 12.5).monospacedDigit()).foregroundStyle(Desk.faint)
                    if let note = search.note {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Image(systemName: "text.quote").font(.system(size: 11)).foregroundStyle(Desk.faint)
                            Text(note).font(.system(size: 13)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.top, 2)
                    }
                }
                if let best = search.offers.first {
                    OfferCard(offer: best, seen: search.date, best: true, watched: store.isWatched(best), watch: { watched(store.watch(best).id) })
                }
                if search.offers.count > 1 {
                    Text(t("Also good", "Auch gut")).font(.system(size: 13, weight: .semibold)).padding(.top, 6)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 16, alignment: .top), GridItem(.flexible(), spacing: 16, alignment: .top)], spacing: 16) {
                        ForEach(search.offers.dropFirst()) { offer in
                            OfferCard(offer: offer, seen: search.date, best: false, watched: store.isWatched(offer), watch: { watched(store.watch(offer).id) })
                        }
                    }
                }
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.shield").foregroundStyle(Desk.faint)
                    Text(t("No affiliate links: Mochi earns nothing on what you buy. You buy at the merchant yourself.",
                           "Keine Affiliate-Links: Mochi verdient nichts an deinem Einkauf. Gekauft wird von dir beim Händler."))
                        .font(.system(size: 12)).foregroundStyle(Desk.faint)
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 32).padding(.vertical, 26)
            .frame(maxWidth: 980, alignment: .leading).frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct OfferCard: View {
    let offer: ShoppingOffer
    /// When the search was saved: the price is what Mochi reported seeing then, not a live price.
    let seen: Date
    let best: Bool
    let watched: Bool
    let watch: () -> Void

    var body: some View {
        Group {
            if best {
                HStack(alignment: .top, spacing: 24) {
                    ProductImage(link: offer.link, image: offer.image, symbol: WatchItem.symbol(for: offer.title), height: 196, corner: 14).frame(width: 196)
                    VStack(alignment: .leading, spacing: 10) {
                        Tag(text: t("Best choice", "Beste Wahl"), symbol: "star.fill")
                        about(size: 18)
                        Spacer(minLength: 0)
                        coupon
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    VStack(alignment: .trailing, spacing: 8) {
                        price(size: 30)
                        Spacer(minLength: 12)
                        buttons
                    }
                    .frame(minWidth: 200, alignment: .trailing)
                }
                .padding(22)
                .background(Desk.selected, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Desk.accent.opacity(0.35)) }
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .top, spacing: 14) {
                        ProductImage(link: offer.link, image: offer.image, symbol: WatchItem.symbol(for: offer.title), height: 84, corner: 10).frame(width: 84)
                        about(size: 14.5)
                    }
                    coupon
                    Rectangle().fill(Desk.rule).frame(height: 1)
                    HStack(alignment: .bottom) {
                        price(size: 21, leading: true)
                        Spacer()
                        buttons
                    }
                }
                .padding(16)
                .frame(maxHeight: .infinity, alignment: .top)
                .background(Desk.selected, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Desk.edge) }
            }
        }
    }

    private func about(size: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(offer.title).font(.system(size: size, weight: .semibold)).lineLimit(2).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 6) {
                Text(offer.merchant).font(.system(size: 12.5, weight: .medium)).foregroundStyle(Desk.dim)
                if offer.checked {
                    Label(t("price seen at the merchant on \(seen.short)", "Preis am \(seen.short) beim Händler gesehen"), systemImage: "eye")
                        .font(.system(size: 11.5)).foregroundStyle(Desk.faint).labelStyle(CompactLabel())
                }
            }
            if let reason = offer.reason {
                Text(reason).font(.system(size: 13)).foregroundStyle(Desk.dim).lineSpacing(2).fixedSize(horizontal: false, vertical: true).padding(.top, 2)
            }
        }
    }

    @ViewBuilder private var coupon: some View {
        if let coupon = offer.coupon {
            let tint: Color = coupon.state == .works ? Desk.success : coupon.state == .failed ? Desk.faint : Desk.warning
            HStack(spacing: 8) {
                Image(systemName: "ticket").font(.system(size: 11, weight: .semibold)).foregroundStyle(tint)
                Text(coupon.code).font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .padding(.horizontal, 6).frame(height: 20)
                    .background(Desk.hover, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                    .overlay { RoundedRectangle(cornerRadius: 5, style: .continuous).strokeBorder(Desk.edge, style: StrokeStyle(lineWidth: 1, dash: [3, 2])) }
                    .strikethrough(coupon.state == .failed)
                Text(coupon.title + (coupon.state == .works ? coupon.saving.map { " · −" + Money.text($0, offer.currency) } ?? "" : ""))
                    .font(.system(size: 12)).foregroundStyle(tint)
            }
        }
    }

    private func price(size: CGFloat, leading: Bool = false) -> some View {
        VStack(alignment: leading ? .leading : .trailing, spacing: 3) {
            Text(Money.text(offer.total, offer.currency)).font(.system(size: size, weight: .semibold).monospacedDigit()).tracking(-0.3)
            Text(breakdown).font(.system(size: 11.5).monospacedDigit()).foregroundStyle(Desk.faint)
            if let delivery = offer.delivery {
                Label(delivery, systemImage: "shippingbox").font(.system(size: 12)).foregroundStyle(Desk.dim).labelStyle(CompactLabel())
                    .padding(.top, 2)
            }
        }
    }

    private var breakdown: String {
        let shipping: String
        switch offer.shipping {
        case .none: shipping = t("plus shipping?", "zzgl. Versand?")
        case .some(let value) where value < 0.005: shipping = t("free shipping", "versandkostenfrei")
        case .some(let value): shipping = t("incl. ", "inkl. ") + Money.text(value, offer.currency) + t(" shipping", " Versand")
        }
        if offer.coupon?.state == .works, (offer.coupon?.saving ?? 0) > 0 { return shipping + t(", with coupon", ", mit Gutschein") }
        return shipping
    }

    private var buttons: some View {
        HStack(spacing: 8) {
            Button(action: watch) {
                Image(systemName: watched ? "heart.fill" : "heart").font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(watched ? Color(red: 1, green: 0.4, blue: 0.5) : Desk.text)
                    .frame(width: 32, height: 32).background(Desk.hover, in: Circle()).overlay { Circle().strokeBorder(Desk.edge) }
            }
            .buttonStyle(.press).help(watched ? t("On your watchlist", "Auf deiner Merkliste") : t("Add to watchlist", "Auf die Merkliste"))
            if offer.link != nil {
                Button { openLink(offer.link) } label: {
                    HStack(spacing: 5) {
                        Text(t("To the shop", "Zum Händler")).font(.system(size: 12.5, weight: .semibold))
                        Image(systemName: "arrow.up.right").font(.system(size: 10, weight: .bold))
                    }
                    .foregroundStyle(best ? Desk.onPrimary : Desk.text)
                    .padding(.horizontal, 14).frame(height: 32)
                    .background(best ? Desk.primary : Desk.hover, in: Capsule())
                    .overlay { if !best { Capsule().strokeBorder(Desk.edge) } }
                }
                .buttonStyle(.press)
            }
        }
    }
}

private struct CompactLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) { configuration.icon.font(.system(size: 10.5)); configuration.title }
    }
}

// MARK: - Watchlist

private struct WatchlistTab: View {
    @ObservedObject var store: ShoppingStore
    let query: String
    let mochi: String
    @Binding var selected: UUID?
    let search: () -> Void

    private var shown: [WatchItem] {
        let words = query.trimmingCharacters(in: .whitespaces).lowercased()
        return store.watchlist.filter { words.isEmpty || [$0.title, $0.merchant ?? ""].contains { $0.lowercased().contains(words) } }
    }

    var body: some View {
        if store.items.isEmpty {
            VStack(spacing: 14) {
                Image(systemName: "heart").font(.system(size: 34, weight: .light)).foregroundStyle(Desk.accent)
                Text(t("Nothing on your watchlist yet", "Noch nichts auf deiner Merkliste")).font(.system(size: 20, weight: .semibold))
                Text(t("Tap the heart on an option, or tell \(mochi): “Remember this.” Prices are then checked for you.",
                       "Tipp bei einer Option aufs Herz, oder sag \(mochi): „Merk dir das.“ Die Preise werden dann für dich geprüft."))
                    .font(.system(size: 14)).foregroundStyle(Desk.dim).multilineTextAlignment(.center).frame(maxWidth: 420)
                Button(t("Start a search", "Suche starten"), action: search).buttonStyle(.pill)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    figures
                    let open = shown.filter { $0.bought == nil }, bought = shown.filter { $0.bought != nil }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 250, maximum: 340), spacing: 16, alignment: .top)], spacing: 16) {
                        ForEach(open) { item in card(item) }
                    }
                    if !bought.isEmpty {
                        Text(t("Bought", "Gekauft")).font(.system(size: 13, weight: .semibold)).padding(.top, 8)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 250, maximum: 340), spacing: 16, alignment: .top)], spacing: 16) {
                            ForEach(bought) { item in card(item).opacity(0.6) }
                        }
                    }
                }
                .padding(.horizontal, 32).padding(.vertical, 26)
                .frame(maxWidth: 1400).frame(maxWidth: .infinity)
            }
        }
    }

    private var figures: some View {
        let watching = store.watching
        let saved = watching.compactMap { item -> Double? in
            guard let first = item.first, let total = item.total, total < first else { return nil }
            return first - total
        }.reduce(0, +)
        let currency = watching.first?.currency ?? "EUR"
        let reached = store.alarms.filter(\.targetReached).count
        let lows = watching.filter(\.atLowest).count
        let items: [(String, String, String)] = [
            (t("Watching", "Auf der Merkliste"), "\(watching.count)", t("checked \(store.plan.summary)", "geprüft \(store.plan.summary)")),
            (t("Cheaper since added", "Günstiger seit dem Merken"), Money.text(saved, currency, cents: false), t("across all products", "über alle Produkte")),
            (t("Target reached", "Wunschpreis erreicht"), "\(reached)", reached == 0 ? t("no alert yet", "noch kein Alarm") : t("time to decide", "Zeit zu entscheiden")),
            (t("At the lowest price", "Beim Tiefstpreis"), "\(lows)", t("since \(mochi) watches", "seit \(mochi) beobachtet")),
        ]
        return HStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.0).font(.system(size: 12, weight: .medium)).foregroundStyle(Desk.faint)
                    Text(item.1).font(.system(size: 30, weight: .semibold).monospacedDigit()).tracking(-0.5).contentTransition(.numericText())
                    Text(item.2).font(.system(size: 12)).foregroundStyle(Desk.dim).lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, index == 0 ? 0 : 24)
                if index < items.count - 1 { Rectangle().fill(Desk.edge).frame(width: 1, height: 58) }
            }
        }
        .padding(.vertical, 16)
        .overlay(alignment: .top) { Rectangle().fill(Desk.edge).frame(height: 1) }
        .overlay(alignment: .bottom) { Rectangle().fill(Desk.edge).frame(height: 1) }
    }

    private func card(_ item: WatchItem) -> some View {
        Button { selected = selected == item.id ? nil : item.id } label: {
            VStack(alignment: .leading, spacing: 12) {
                ProductImage(link: item.link, image: item.image, symbol: item.symbol, height: 150)
                    .overlay(alignment: .topLeading) {
                        Group {
                            if item.bought != nil { Tag(text: t("Bought", "Gekauft"), symbol: "checkmark", tint: Desk.dim) }
                            else if item.targetReached { Tag(text: t("Target reached", "Wunschpreis erreicht"), symbol: "bell.fill", tint: Desk.success) }
                            else if item.inStock == false { Tag(text: t("Sold out", "Ausverkauft"), tint: Desk.warning) }
                            else if item.atLowest { Tag(text: t("Lowest price", "Tiefstpreis"), symbol: "arrow.down", tint: Desk.success) }
                        }
                        .padding(10)
                    }
                VStack(alignment: .leading, spacing: 3) {
                    Text(item.title).font(.system(size: 13.5, weight: .semibold)).lineLimit(2).multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, minHeight: 36, alignment: .topLeading)
                    Text(item.merchant ?? "").font(.system(size: 12)).foregroundStyle(Desk.faint).lineLimit(1)
                }
                HStack(alignment: .center, spacing: 8) {
                    Text(item.total.map { Money.text($0, item.currency) } ?? "–").font(.system(size: 19, weight: .semibold).monospacedDigit())
                        .lineLimit(1).fixedSize()
                    if let change = item.change, item.history.count > 1 { ChangeBadge(change: change).fixedSize() }
                    Spacer(minLength: 0)
                    if let target = item.target {
                        Label(Money.text(target, item.currency, cents: false), systemImage: "bell")
                            .font(.system(size: 11.5, weight: .medium).monospacedDigit()).foregroundStyle(item.targetReached ? Desk.success : Desk.faint)
                            .labelStyle(CompactLabel())
                    }
                }
                Sparkline(points: item.history, target: item.target).frame(height: 34)
            }
            .padding(12)
            .background(selected == item.id ? Desk.pillSelected.opacity(0.6) : Desk.selected, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(selected == item.id ? Desk.accent.opacity(0.6) : item.targetReached && item.bought == nil ? Desk.success.opacity(0.45) : Desk.edge)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .contextMenu {
            if item.link.hasPrefix("http") { Button(t("Open at the merchant", "Beim Händler öffnen")) { openLink(item.link) } }
            Button(item.bought == nil ? t("Mark as bought", "Als gekauft markieren") : t("Not bought", "Doch nicht gekauft")) { store.setBought(item.id, item.bought == nil) }
            Divider()
            Button(t("Remove", "Entfernen"), role: .destructive) { if selected == item.id { selected = nil }; store.remove(item.id) }
        }
    }
}

/// The price over time in one quiet line; the target as a dashed line.
private struct Sparkline: View {
    let points: [PricePoint]
    let target: Double?

    var body: some View {
        if points.count < 2 {
            HStack { Text(t("Price history appears after the next check", "Preisverlauf erscheint nach der nächsten Prüfung")).font(.system(size: 11)).foregroundStyle(Desk.faint); Spacer() }
        } else {
            let low = min(points.map(\.price).min() ?? 0, target ?? .infinity), high = max(points.map(\.price).max() ?? 0, target ?? 0)
            let pad = max((high - low) * 0.15, 1)
            let falling = (points.last?.price ?? 0) < (points.first?.price ?? 0)
            Chart {
                ForEach(Array(points.enumerated()), id: \.offset) { _, point in
                    AreaMark(x: .value("Date", point.date), yStart: .value("Base", low - pad), yEnd: .value("Price", point.price))
                        .foregroundStyle(LinearGradient(colors: [(falling ? Desk.success : Desk.accent).opacity(0.22), .clear], startPoint: .top, endPoint: .bottom))
                        .interpolationMethod(.stepEnd)
                    LineMark(x: .value("Date", point.date), y: .value("Price", point.price))
                        .foregroundStyle(falling ? Desk.success : Desk.accent).lineStyle(StrokeStyle(lineWidth: 1.6))
                        .interpolationMethod(.stepEnd)
                }
                if let target {
                    RuleMark(y: .value("Target", target)).foregroundStyle(Desk.faint).lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                }
            }
            .chartXAxis(.hidden).chartYAxis(.hidden)
            .chartYScale(domain: (low - pad)...(high + pad))
        }
    }
}

// MARK: - Detail

private struct WatchDetail: View {
    let item: WatchItem
    @ObservedObject var store: ShoppingStore
    let close: () -> Void
    @State private var target = ""
    @FocusState private var editing: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top) {
                    Spacer()
                    Button(action: close) {
                        Image(systemName: "xmark").font(.system(size: 10.5, weight: .semibold)).foregroundStyle(Desk.dim).frame(width: 24, height: 24)
                            .background(Desk.hover, in: Circle())
                    }.buttonStyle(.press).help(t("Close", "Schließen"))
                }
                .padding(.bottom, -10)
                ProductImage(link: item.link, image: item.image, symbol: item.symbol, height: 190, corner: 14)
                VStack(alignment: .leading, spacing: 5) {
                    Text(item.title).font(.system(size: 18, weight: .semibold)).fixedSize(horizontal: false, vertical: true)
                    if let merchant = item.merchant { Text(merchant).font(.system(size: 13)).foregroundStyle(Desk.dim) }
                }
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(item.total.map { Money.text($0, item.currency) } ?? "–").font(.system(size: 28, weight: .semibold).monospacedDigit()).tracking(-0.4)
                    if let change = item.change, item.history.count > 1 { ChangeBadge(change: change) }
                    Spacer()
                }
                Text(priceLine).font(.system(size: 12).monospacedDigit()).foregroundStyle(Desk.faint).padding(.top, -12)
                if item.link.hasPrefix("http") {
                    Button { openLink(item.link) } label: {
                        HStack(spacing: 6) {
                            Text(t("Buy at ", "Kaufen bei ") + (item.merchant ?? t("the merchant", "dem Händler"))).font(.system(size: 13, weight: .semibold))
                            Image(systemName: "arrow.up.right").font(.system(size: 10.5, weight: .bold))
                        }
                        .foregroundStyle(Desk.onPrimary).frame(maxWidth: .infinity).frame(height: 36)
                        .background(Desk.primary, in: Capsule())
                    }
                    .buttonStyle(.press)
                }
                Rectangle().fill(Desk.rule).frame(height: 1)
                history
                Rectangle().fill(Desk.rule).frame(height: 1)
                alarm
                Rectangle().fill(Desk.rule).frame(height: 1)
                HStack(spacing: 8) {
                    Button(item.bought == nil ? t("Mark as bought", "Als gekauft markieren") : t("Not bought after all", "Doch nicht gekauft")) {
                        store.setBought(item.id, item.bought == nil)
                    }
                    .buttonStyle(.pill)
                    Spacer()
                    Button(t("Remove", "Entfernen")) { close(); store.remove(item.id) }.buttonStyle(.plain)
                        .font(.system(size: 12.5, weight: .medium)).foregroundStyle(Desk.danger)
                }
                if let note = item.note, !note.isEmpty {
                    Text(note).font(.system(size: 12.5)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(20)
        }
        .background(Desk.canvas)
        .onAppear { target = item.target.map { Self.plain($0) } ?? "" }
        .onChange(of: item.id) { _, _ in target = item.target.map { Self.plain($0) } ?? "" }
    }

    private var priceLine: String {
        var parts = [String]()
        if let price = item.price { parts.append(Money.text(price, item.currency)) }
        switch item.shipping {
        case .some(let s) where s < 0.005: parts.append(t("free shipping", "versandkostenfrei"))
        case .some(let s): parts.append("+ " + Money.text(s, item.currency) + t(" shipping", " Versand"))
        case .none: break
        }
        if let checked = item.checked { parts.append(t("checked ", "geprüft ") + checked.relative) }
        return parts.joined(separator: " · ")
    }

    private var history: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(t("Price history", "Preisverlauf")).font(.system(size: 13, weight: .semibold))
                Spacer()
                if let first = item.history.first { Text(t("since ", "seit ") + first.date.short).font(.system(size: 12)).foregroundStyle(Desk.faint) }
            }
            if item.history.count > 1 {
                Chart {
                    ForEach(Array(item.history.enumerated()), id: \.offset) { _, point in
                        LineMark(x: .value("Date", point.date), y: .value("Price", point.price))
                            .foregroundStyle(Desk.accent).interpolationMethod(.stepEnd).lineStyle(StrokeStyle(lineWidth: 2))
                    }
                    if let target = item.target {
                        RuleMark(y: .value("Target", target)).foregroundStyle(Desk.success.opacity(0.8)).lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                            .annotation(position: .top, alignment: .leading, spacing: 2) {
                                Text(t("target", "Wunschpreis")).font(.system(size: 10)).foregroundStyle(Desk.success)
                            }
                    }
                }
                .chartYScale(domain: .automatic(includesZero: false))
                .chartYAxis { AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { AxisGridLine().foregroundStyle(Desk.rule); AxisValueLabel().foregroundStyle(Desk.faint) } }
                .chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) { AxisValueLabel(format: .dateTime.day().month(.abbreviated)).foregroundStyle(Desk.faint) } }
                .frame(height: 150)
            } else {
                Text(t("The history starts with the next check.", "Der Verlauf beginnt mit der nächsten Prüfung.")).font(.system(size: 12.5)).foregroundStyle(Desk.faint)
            }
            HStack(spacing: 0) {
                fact(t("Lowest", "Tiefstpreis"), item.lowest)
                fact(t("Highest", "Höchstpreis"), item.highest)
                fact(t("When added", "Beim Merken"), item.first)
            }
        }
    }

    private func fact(_ title: String, _ value: Double?) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.system(size: 11, weight: .medium)).foregroundStyle(Desk.faint)
            Text(value.map { Money.text($0, item.currency) } ?? "–").font(.system(size: 13, weight: .semibold).monospacedDigit())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var alarm: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(t("Price alert", "Preisalarm")).font(.system(size: 13, weight: .semibold))
            HStack(spacing: 10) {
                Image(systemName: "bell").foregroundStyle(item.target == nil ? Desk.faint : Desk.accent)
                Text(t("Tell me at", "Bescheid bei")).font(.system(size: 13)).foregroundStyle(Desk.dim)
                HStack(spacing: 4) {
                    TextField(t("price", "Preis"), text: $target).textFieldStyle(.plain).font(.system(size: 14, weight: .semibold).monospacedDigit())
                        .multilineTextAlignment(.trailing).frame(width: 70).focused($editing).onSubmit(apply)
                    Text(item.currency == "EUR" ? "€" : item.currency).font(.system(size: 13)).foregroundStyle(Desk.faint)
                }
                .padding(.horizontal, 10).frame(height: 30)
                .background(Desk.selected, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(editing ? Desk.accent.opacity(0.6) : Desk.edge) }
                .onChange(of: editing) { _, now in if !now { apply() } }
                Text(t("or less", "oder weniger")).font(.system(size: 13)).foregroundStyle(Desk.dim)
                Spacer()
                if item.target != nil {
                    Button { target = ""; store.setTarget(item.id, nil) } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Desk.faint) }
                        .buttonStyle(.plain).help(t("No price alert", "Kein Preisalarm"))
                        .accessibilityLabel(t("Remove price alert", "Preisalarm entfernen"))
                }
            }
            if item.target == nil, let suggestion {
                Button { target = Self.plain(suggestion); store.setTarget(item.id, suggestion) } label: {
                    Text(t("Suggestion: \(Money.text(suggestion, item.currency, cents: false)), just under the lowest price so far",
                           "Vorschlag: \(Money.text(suggestion, item.currency, cents: false)), knapp unter dem bisherigen Tiefstpreis"))
                        .font(.system(size: 12)).foregroundStyle(Desk.accent)
                }
                .buttonStyle(.plain)
            } else if let target = item.target, let total = item.total {
                Text(item.targetReached ? t("Reached. Mochi told you.", "Erreicht. Mochi hat dir Bescheid gesagt.")
                                        : t("Still \(Money.text(total - target, item.currency)) to go.", "Noch \(Money.text(total - target, item.currency)) entfernt."))
                    .font(.system(size: 12)).foregroundStyle(item.targetReached ? Desk.success : Desk.faint)
            }
            Toggle(isOn: Binding(get: { item.stockAlert == true }, set: { store.setStockAlert(item.id, $0) })) {
                Text(t("Tell me when it is back in stock", "Bescheid, wenn es wieder lieferbar ist")).font(.system(size: 13))
            }
            .toggleStyle(.switch).controlSize(.small)
        }
    }

    /// Just under the lowest price seen, rounded to a sensible step.
    private var suggestion: Double? {
        guard let lowest = item.lowest, item.history.count > 1 else { return nil }
        let step: Double = lowest > 500 ? 10 : lowest > 50 ? 5 : 1
        let value = (lowest / step).rounded(.down) * step - (lowest.truncatingRemainder(dividingBy: step) == 0 ? step : 0)
        return value > 0 ? value : nil
    }

    private func apply() {
        let value = ShoppingStore.number(target)
        if value != item.target { store.setTarget(item.id, value) }
    }

    static func plain(_ value: Double) -> String {
        value.rounded() == value ? String(Int(value)) : String(format: "%.2f", value).replacingOccurrences(of: ".", with: L10n.language == .en ? "." : ",")
    }
}

// MARK: - Alerts

private struct AlertsTab: View {
    @ObservedObject var store: ShoppingStore
    let mochi: String
    @Binding var selected: UUID?
    let ask: (String, Bool) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                schedule
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(t("Your alerts", "Deine Alarme")).font(.system(size: 13, weight: .semibold))
                        Spacer()
                        Text(t("closest first", "am nächsten zuerst")).font(.system(size: 12)).foregroundStyle(Desk.faint)
                    }
                    .padding(.bottom, 8)
                    if store.alarms.isEmpty {
                        Text(t("No alert yet. Open a product on your watchlist and set a target price.", "Noch kein Alarm. Öffne ein Produkt auf deiner Merkliste und leg einen Wunschpreis fest."))
                            .font(.system(size: 13)).foregroundStyle(Desk.dim).padding(.vertical, 10)
                    }
                    ForEach(sorted) { item in row(item) }
                }
                let quiet = store.watching.filter { !$0.hasAlarm }
                if !quiet.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(t("Without an alert", "Ohne Alarm")).font(.system(size: 13, weight: .semibold)).padding(.bottom, 8)
                        ForEach(quiet) { item in quietRow(item) }
                    }
                }
                HStack(spacing: 10) {
                    Image(systemName: "bubble.left.and.text.bubble.right").foregroundStyle(Desk.accent)
                    Text(t("You can also just tell \(mochi): “Let me know when the headphones drop below 200 €.”",
                           "Du kannst es \(mochi) auch einfach sagen: „Sag Bescheid, wenn die Kopfhörer unter 200 € fallen.“"))
                        .font(.system(size: 12.5)).foregroundStyle(Desk.dim)
                    Spacer()
                    Button(t("Ask \(mochi)", "\(mochi) fragen")) { ask(t("Price alert: ", "Preisalarm: "), false) }.buttonStyle(.pill)
                }
            }
            .padding(.horizontal, 32).padding(.vertical, 26)
            .frame(maxWidth: 980).frame(maxWidth: .infinity)
        }
    }

    /// Reached first, then by how far the price still has to fall.
    private var sorted: [WatchItem] {
        store.alarms.sorted { a, b in
            func gap(_ i: WatchItem) -> Double { guard let t = i.target, let p = i.total, t > 0 else { return .infinity }; return max(0, (p - t) / t) }
            return gap(a) < gap(b)
        }
    }

    private var schedule: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(t("\(mochi) checks your prices", "\(mochi) prüft deine Preise")).font(.system(size: 16, weight: .semibold))
                    Text(store.plan.active
                         ? t("\(store.plan.summary.capitalizedFirst), on the merchant's own page, while your Mac is awake. You hear from \(mochi) only when it matters.",
                             "\(store.plan.summary.capitalizedFirst), direkt auf der Händlerseite, solange dein Mac wach ist. \(mochi) meldet sich nur, wenn es zählt.")
                         : t("Paused. No prices are checked. When on, \(mochi) opens the shops' pages on the internet.",
                             "Pausiert. Es werden keine Preise geprüft. Eingeschaltet öffnet \(mochi) dafür die Seiten der Shops im Internet."))
                        .font(.system(size: 13)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Toggle("", isOn: Binding(get: { store.plan.active }, set: { var p = store.plan; p.active = $0; store.setPlan(p) }))
                    .toggleStyle(.switch).labelsHidden().controlSize(.large)
                    .accessibilityLabel(t("\(mochi) checks your prices", "\(mochi) prüft deine Preise"))
            }
            HStack(spacing: 6) {
                Text(t("How often", "Wie oft")).font(.system(size: 12.5)).foregroundStyle(Desk.faint).padding(.trailing, 6)
                ForEach(PriceCheckPlan.choices, id: \.self) { hours in
                    let on = store.plan.hours == hours
                    Button { var p = store.plan; p.hours = hours; store.setPlan(p) } label: {
                        Text(hours == 1 ? t("1 h", "1 Std.") : t("\(hours) h", "\(hours) Std.")).font(.system(size: 12.5, weight: on ? .semibold : .medium)).monospacedDigit()
                            .foregroundStyle(on ? Desk.onAccentFill : Desk.dim)
                            .padding(.horizontal, 12).frame(minWidth: 52, minHeight: 30)
                            .background(on ? Desk.accentFill : Desk.hover, in: Capsule())
                            .overlay { if !on { Capsule().strokeBorder(Desk.edge) } }
                    }
                    .buttonStyle(.press).disabled(!store.plan.active)
                }
                Spacer()
                Text(t("fewer checks save your plan", "seltener prüfen schont dein Abo")).font(.system(size: 11.5)).foregroundStyle(Desk.faint)
            }
            .opacity(store.plan.active ? 1 : 0.5)
        }
        .padding(20)
        .background(Desk.selected, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Desk.edge) }
    }

    private func row(_ item: WatchItem) -> some View {
        Button { selected = item.id } label: {
            HStack(spacing: 16) {
                ProductImage(link: item.link, image: item.image, symbol: item.symbol, height: 48, corner: 10).frame(width: 48)
                VStack(alignment: .leading, spacing: 3) {
                    Text(item.title).font(.system(size: 13.5, weight: .semibold)).lineLimit(1)
                    Text([item.merchant, item.checked.map { t("checked ", "geprüft ") + $0.relative }].compactMap { $0 }.joined(separator: " · "))
                        .font(.system(size: 12)).foregroundStyle(Desk.faint).lineLimit(1)
                }
                .frame(width: 280, alignment: .leading)
                Progress(item: item).frame(maxWidth: .infinity)
                VStack(alignment: .trailing, spacing: 3) {
                    if item.target != nil {
                        if item.targetReached {
                            Tag(text: t("Reached", "Erreicht"), symbol: "checkmark", tint: Desk.success)
                        } else if let target = item.target, let total = item.total {
                            Text(t("\(Money.text(total - target, item.currency)) to go", "noch \(Money.text(total - target, item.currency))"))
                                .font(.system(size: 12.5, weight: .medium).monospacedDigit()).foregroundStyle(Desk.dim)
                        }
                    }
                    if item.stockAlert == true {
                        Text(item.inStock == false ? t("waiting for stock", "wartet auf Lieferbarkeit") : t("in stock", "lieferbar"))
                            .font(.system(size: 11.5)).foregroundStyle(item.inStock == false ? Desk.warning : Desk.faint)
                    }
                }
                .frame(width: 140, alignment: .trailing)
            }
            .padding(.horizontal, 12).padding(.vertical, 10)
            .background(selected == item.id ? Desk.pillSelected.opacity(0.5) : .clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(RowHover())
    }

    private func quietRow(_ item: WatchItem) -> some View {
        Button { selected = item.id } label: {
            HStack(spacing: 14) {
                ProductImage(link: item.link, image: item.image, symbol: item.symbol, height: 36, corner: 8).frame(width: 36)
                Text(item.title).font(.system(size: 13)).lineLimit(1)
                Spacer()
                Text(item.total.map { Money.text($0, item.currency) } ?? "–").font(.system(size: 12.5).monospacedDigit()).foregroundStyle(Desk.dim)
                Text(t("Set alert", "Alarm setzen")).font(.system(size: 12, weight: .semibold)).foregroundStyle(Desk.accent).frame(width: 110, alignment: .trailing)
            }
            .padding(.horizontal, 12).frame(height: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowHover())
    }
}

/// How close the price is to the target: the bar fills as the price falls towards it.
private struct Progress: View {
    let item: WatchItem
    var body: some View {
        if let target = item.target, let total = item.total {
            let start = max(item.highest ?? total, total, target + 0.01)
            let share = item.targetReached ? 1 : max(0.04, min(1, (start - total) / max(start - target, 0.01)))
            VStack(alignment: .leading, spacing: 6) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Desk.hover)
                        Capsule().fill(item.targetReached ? Desk.success : Desk.accent).frame(width: geo.size.width * share)
                    }
                }
                .frame(height: 6)
                HStack {
                    Text(Money.text(total, item.currency)).font(.system(size: 12, weight: .semibold).monospacedDigit())
                    Spacer()
                    Label(Money.text(target, item.currency, cents: false), systemImage: "bell").labelStyle(CompactLabel())
                        .font(.system(size: 11.5).monospacedDigit()).foregroundStyle(Desk.faint)
                }
            }
        } else {
            Spacer()
        }
    }
}

private extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
