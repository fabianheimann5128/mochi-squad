import Foundation

/// The Mochi app "Shopping": Mochi looks for things to buy, compares merchants by the real final price, keeps a
/// watchlist with price history and checks prices on a schedule. Mochi never buys; the user does. The data lives in
/// the app data (apps/shopping), never in the repository. Agents write through Mochi's tools or the app's inbox.

/// A coupon Mochi found for an offer, and whether it really tried it.
struct ShoppingCoupon: Codable, Equatable {
    enum State: String, Codable { case works, failed, untested }
    var code: String
    /// What it takes off the price, in the offer's currency, when known.
    var saving: Double?
    var state: State = .untested

    var title: String {
        switch state {
        case .works: return t("Tested, works", "Getestet, funktioniert")
        case .failed: return t("Tested, does not work", "Getestet, funktioniert nicht")
        case .untested: return t("Not tested", "Nicht getestet")
        }
    }
}

/// One option of a search: a product at one merchant, with the price Mochi saw on the merchant's own page.
struct ShoppingOffer: Codable, Equatable, Identifiable {
    var id = UUID()
    var title: String
    var merchant: String
    var price: Double
    /// nil: not known; 0: free.
    var shipping: Double?
    var currency = "EUR"
    /// "Tue, 9 Dec" or "2–3 days", as the merchant says it.
    var delivery: String?
    var link: String?
    var image: String?
    /// One sentence: why this one.
    var reason: String?
    var coupon: ShoppingCoupon?
    /// Mochi opened the merchant's page and saw this price there itself (not only on a comparison site).
    var checked = false

    /// The price with shipping, less a coupon that was tested and works.
    var total: Double {
        let off = coupon?.state == .works ? (coupon?.saving ?? 0) : 0
        return max(0, price + (shipping ?? 0) - off)
    }
}

/// A search Mochi did for the user: what was asked, what Mochi assumed, and the options, the best first.
struct ShoppingSearch: Codable, Equatable, Identifiable {
    var id = UUID()
    var query: String
    var date = Date()
    /// What Mochi took as given (budget, by when, must-haves), in one or two sentences.
    var note: String?
    var offers: [ShoppingOffer] = []
}

/// A price seen at a moment, shipping included.
struct PricePoint: Codable, Equatable {
    var date: Date
    var price: Double
}

/// A product on the watchlist.
struct WatchItem: Codable, Equatable, Identifiable {
    var id = UUID()
    /// The product page; never two items with the same link.
    var link: String
    var title: String
    var merchant: String?
    var image: String?
    var currency = "EUR"
    var price: Double?
    var shipping: Double?
    var inStock: Bool?
    var history: [PricePoint] = []
    /// Tell the user once the total is at or below this.
    var target: Double?
    /// Tell the user once it is back in stock.
    var stockAlert: Bool?
    var added = Date()
    var checked: Date?
    /// When the target was last reached, so the user is told once, not on every check.
    var reached: Date?
    var bought: Date?
    var note: String?

    var total: Double? { price.map { $0 + (shipping ?? 0) } }
    var lowest: Double? { history.map(\.price).min() }
    var highest: Double? { history.map(\.price).max() }
    var first: Double? { history.first?.price }
    /// Change since it went on the list (−0.12 = 12 % cheaper).
    var change: Double? {
        guard let first, first > 0, let total else { return nil }
        return (total - first) / first
    }
    var atLowest: Bool {
        guard let total, let lowest, history.count > 2 else { return false }
        return total <= lowest + 0.005 && (highest ?? total) > total
    }
    var targetReached: Bool {
        guard let target, let total else { return false }
        return total <= target + 0.005
    }
    var hasAlarm: Bool { target != nil || stockAlert == true }

    /// A symbol that stands for the product while it has no picture.
    var symbol: String { Self.symbol(for: title) }

    static func symbol(for title: String) -> String {
        let s = title.lowercased()
        let map: [([String], String)] = [
            (["kopfhörer", "headphone", "earbud", "airpods", "in-ear"], "headphones"),
            (["lautsprecher", "speaker", "soundbar"], "hifispeaker.fill"),
            (["stuhl", "chair", "sessel"], "chair.lounge.fill"),
            (["lampe", "lamp", "leuchte"], "lamp.desk.fill"),
            (["kaffee", "coffee", "espresso", "siebträger"], "cup.and.saucer.fill"),
            (["rucksack", "backpack", "tasche", "bag"], "backpack.fill"),
            (["laptop", "macbook", "notebook"], "laptopcomputer"),
            (["monitor", "bildschirm", "display", "fernseher", " tv"], "display"),
            (["uhr", "watch"], "applewatch"),
            (["kamera", "camera"], "camera.fill"),
            (["schuh", "sneaker", "shoe", "laufschuh"], "shoe.fill"),
            (["fahrrad", "bike", "e-bike"], "bicycle"),
            (["tastatur", "keyboard"], "keyboard.fill"),
            (["maus", "mouse"], "computermouse.fill"),
            (["handy", "iphone", "smartphone", "phone"], "iphone"),
            (["tablet", "ipad"], "ipad"),
            (["staubsauger", "vacuum"], "fan.fill"),
            (["jacke", "jacket", "mantel", "shirt", "hose"], "tshirt.fill"),
            (["buch", "book"], "book.closed.fill"),
            (["konsole", "playstation", "xbox", "switch", "controller"], "gamecontroller.fill"),
        ]
        return map.first { words in words.0.contains { s.contains($0) } }?.1 ?? "bag.fill"
    }
}

/// How often Mochi checks the watchlist's prices.
struct PriceCheckPlan: Codable, Equatable {
    var active = true
    /// Hours between two checks (one of Routine.hourChoices).
    var hours = 6

    static let choices = [1, 2, 3, 4, 6, 12]

    mutating func clamp() {
        if !Self.choices.contains(hours) { hours = Self.choices.min { abs($0 - hours) < abs($1 - hours) } ?? 6 }
    }

    var summary: String { hours == 1 ? t("every hour", "stündlich") : t("every \(hours) hours", "alle \(hours) Stunden") }
}

/// Money as people read it: "1.299,00 €" in German, "€1,299.00" in English. Prices in the shopping app are plain
/// numbers; the finance app counts in cents (see Finance.swift).
extension Money {
    static func text(_ value: Double, _ currency: String = "EUR", cents: Bool = true) -> String {
        value.formatted(.currency(code: currency).precision(.fractionLength(cents ? 2 : 0))
            .locale(Locale(identifier: L10n.language == .en ? "en_IE" : "de_DE")))
    }
}

@MainActor final class ShoppingStore: ObservableObject {
    nonisolated static let appID = "shopping"
    static let shared = ShoppingStore()

    @Published private(set) var searches: [ShoppingSearch]
    @Published private(set) var items: [WatchItem]
    @Published private(set) var plan: PriceCheckPlan

    private let folder: URL

    init(folder: URL = AppPaths.folder("apps").appendingPathComponent(ShoppingStore.appID, isDirectory: true)) {
        self.folder = folder
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        searches = JSONFile.load([ShoppingSearch].self, from: folder.appendingPathComponent("searches.json")) ?? []
        items = JSONFile.load([WatchItem].self, from: folder.appendingPathComponent("watchlist.json")) ?? []
        plan = JSONFile.load(PriceCheckPlan.self, from: folder.appendingPathComponent("plan.json")) ?? PriceCheckPlan()
    }

    /// After the app was removed with its data (the folder went to the Trash): starts empty, so nothing old is written back.
    func forgetData() {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        searches = []
        items = []
        plan = PriceCheckPlan()
    }

    /// Newest first.
    var recent: [ShoppingSearch] { searches.sorted { $0.date > $1.date } }
    /// What needs the user first: a target reached, then the rest by date; bought ones last.
    var watchlist: [WatchItem] {
        items.sorted { a, b in
            if (a.bought == nil) != (b.bought == nil) { return a.bought == nil }
            if a.targetReached != b.targetReached { return a.targetReached }
            return a.added > b.added
        }
    }
    var alarms: [WatchItem] { watchlist.filter { $0.hasAlarm && $0.bought == nil } }
    var watching: [WatchItem] { items.filter { $0.bought == nil } }

    // MARK: Changes

    func setPlan(_ new: PriceCheckPlan) {
        var new = new
        new.clamp()
        guard new != plan else { return }
        plan = new
        try? JSONFile.save(plan, to: folder.appendingPathComponent("plan.json"))
        onChange?()
    }

    /// Called when the plan or the alarms changed, so the price-check routine follows (set by the app).
    var onChange: (() -> Void)?

    func setTarget(_ id: UUID, _ target: Double?) {
        edit(id) { $0.target = target.map { max(0, $0) }; $0.reached = nil }
        onChange?()
    }

    func setStockAlert(_ id: UUID, _ on: Bool) {
        edit(id) { $0.stockAlert = on ? true : nil }
        onChange?()
    }

    func setBought(_ id: UUID, _ on: Bool) {
        edit(id) { $0.bought = on ? Date() : nil }
        onChange?()
    }

    func remove(_ id: UUID) {
        items.removeAll { $0.id == id }
        persistItems()
        onChange?()
    }

    func removeSearch(_ id: UUID) {
        searches.removeAll { $0.id == id }
        persistSearches()
    }

    /// Puts an offer of a search on the watchlist (or finds it there).
    @discardableResult
    func watch(_ offer: ShoppingOffer) -> WatchItem {
        if let link = offer.link, let known = items.first(where: { Self.same($0.link, link) }) { return known }
        var item = WatchItem(link: offer.link ?? "offer:" + offer.id.uuidString, title: offer.title)
        item.merchant = offer.merchant; item.image = offer.image; item.currency = offer.currency
        item.price = offer.price; item.shipping = offer.shipping; item.inStock = true
        item.history = [.init(date: Date(), price: offer.total)]
        item.checked = Date()
        items.append(item)
        persistItems()
        onChange?()
        return item
    }

    func isWatched(_ offer: ShoppingOffer) -> Bool {
        guard let link = offer.link else { return false }
        return items.contains { Self.same($0.link, link) }
    }

    private func edit(_ id: UUID, _ change: (inout WatchItem) -> Void) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        change(&items[index])
        persistItems()
    }

    private func persistItems() { try? JSONFile.save(items, to: folder.appendingPathComponent("watchlist.json")) }
    private func persistSearches() { try? JSONFile.save(searches, to: folder.appendingPathComponent("searches.json")) }

    // MARK: Agents

    enum RecordError: Error { case missing }

    /// A search with its options from an agent. `offers` is a JSON array; the best option first.
    @discardableResult
    func saveSearch(query: String, note: String?, offers: [[String: Any]], now: Date = Date()) -> Result<ShoppingSearch, RecordError> {
        let query = Self.clean(query, 300)
        guard let query else { return .failure(.missing) }
        let parsed = offers.prefix(8).compactMap(Self.offer(from:))
        guard !parsed.isEmpty else { return .failure(.missing) }
        // The same question asked again today replaces the earlier answer instead of piling up.
        let calendar = Calendar.current
        searches.removeAll { $0.query.lowercased() == query.lowercased() && calendar.isDate($0.date, inSameDayAs: now) }
        let search = ShoppingSearch(query: query, date: now, note: Self.clean(note, 600), offers: parsed)
        searches.append(search)
        if searches.count > 200 { searches = Array(recent.prefix(200)) }
        persistSearches()
        return .success(search)
    }

    /// Adds, updates or prices a watchlist item. Keys as in `shopping_watch`; unknown keys are ignored.
    @discardableResult
    func record(_ fields: [String: Any], now: Date = Date()) -> Result<WatchItem, RecordError> {
        func text(_ key: String, _ limit: Int = 400) -> String? { Self.clean(fields[key].map { "\($0)" }, limit) }
        func number(_ key: String) -> Double? { Self.number(fields[key]) }
        func flag(_ key: String) -> Bool? { Self.flag(fields[key]) }
        guard let link = text("link", 1000), link.hasPrefix("http") else { return .failure(.missing) }
        var item: WatchItem
        if let index = items.firstIndex(where: { Self.same($0.link, link) }) {
            item = items[index]
        } else {
            guard let title = text("title", 200) else { return .failure(.missing) }
            item = WatchItem(link: link, title: title, added: now)
        }
        if flag("remove") == true {
            items.removeAll { $0.id == item.id }
            persistItems()
            onChange?()
            return .success(item)
        }
        if let title = text("title", 200) { item.title = title }
        if let merchant = text("merchant", 120) { item.merchant = merchant }
        if let image = text("image", 1000), image.hasPrefix("http") { item.image = image }
        if let currency = text("currency", 3)?.uppercased(), currency.count == 3 { item.currency = currency }
        if let note = text("note", 600) { item.note = note }
        if let stock = flag("in_stock") { item.inStock = stock }
        if let alert = flag("stock_alert") { item.stockAlert = alert ? true : nil }
        if let bought = flag("bought") { item.bought = bought ? (item.bought ?? now) : nil }
        if fields["target_price"] != nil {
            let target = number("target_price")
            if target != item.target { item.reached = nil }
            item.target = target.map { max(0, $0) }
        }
        if let price = number("price") {
            item.price = price
            if let shipping = number("shipping") { item.shipping = shipping }
            item.checked = now
            let total = price + (item.shipping ?? 0)
            // One point per check; a check within ten minutes of the last one replaces it.
            if let last = item.history.last, now.timeIntervalSince(last.date) < 600 { item.history[item.history.count - 1] = .init(date: now, price: total) }
            else { item.history.append(.init(date: now, price: total)) }
            if item.history.count > 1000 { item.history.removeFirst(item.history.count - 1000) }
            if item.targetReached { item.reached = item.reached ?? now } else { item.reached = nil }
        } else if let shipping = number("shipping") {
            item.shipping = shipping
        }
        if let index = items.firstIndex(where: { $0.id == item.id }) { items[index] = item } else { items.append(item) }
        persistItems()
        onChange?()
        return .success(item)
    }

    /// Every inbox file is read once and then removed. `"kind": "search"` files carry a search, all others a watch entry.
    func readInbox(projects: [URL]) {
        let fm = FileManager.default
        for inbox in projects.map(Self.inbox(in:)) + [Self.sharedInbox] {
            for file in (try? fm.contentsOfDirectory(at: inbox, includingPropertiesForKeys: nil)) ?? [] where file.pathExtension == "json" {
                defer { try? fm.removeItem(at: file) }
                guard let data = AppPaths.readSmallFile(file, limit: 128_000),
                      let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { continue }
                if (object["kind"] as? String) == "search" {
                    saveSearch(query: object["query"] as? String ?? "", note: object["note"] as? String,
                               offers: object["offers"] as? [[String: Any]] ?? [])
                } else {
                    record(object)
                }
            }
        }
    }

    nonisolated static func inbox(in project: URL) -> URL {
        project.appendingPathComponent(".mochi/apps/shopping/inbox", isDirectory: true)
    }

    /// One inbox for agents outside Mochi: ~/Library/Caches/dev.mochisquad.app/apps/shopping/inbox.
    nonisolated static var sharedInbox: URL {
        let folder = AppPaths.shared.appendingPathComponent("apps/shopping/inbox", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    /// What the price check reads: the products still watched, with link, last price and target. Written into the project.
    func writeWatchList(projects: [URL]) {
        let rows = watching.prefix(300).map { item -> [String: Any] in
            var row: [String: Any] = ["link": item.link, "title": item.title, "currency": item.currency]
            if let merchant = item.merchant { row["merchant"] = merchant }
            if let total = item.total { row["last_total"] = total }
            if let target = item.target { row["target_price"] = target }
            if item.stockAlert == true { row["stock_alert"] = true }
            if let inStock = item.inStock { row["in_stock"] = inStock }
            if item.reached != nil { row["already_told"] = true }
            return row
        }
        guard let data = try? JSONSerialization.data(withJSONObject: Array(rows), options: [.prettyPrinted, .sortedKeys]) else { return }
        for project in projects {
            let folder = Self.inbox(in: project).deletingLastPathComponent()
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try? data.write(to: folder.appendingPathComponent("watch.json"), options: .atomic)
        }
    }

    // MARK: Parsing

    nonisolated static func offer(from row: [String: Any]) -> ShoppingOffer? {
        guard let title = clean(row["title"].map { "\($0)" }, 200), let merchant = clean(row["merchant"].map { "\($0)" }, 120),
              let price = number(row["price"]) else { return nil }
        var offer = ShoppingOffer(title: title, merchant: merchant, price: price)
        offer.shipping = number(row["shipping"])
        if let currency = clean(row["currency"].map { "\($0)" }, 3)?.uppercased(), currency.count == 3 { offer.currency = currency }
        offer.delivery = clean(row["delivery"].map { "\($0)" }, 80)
        offer.link = clean(row["link"].map { "\($0)" }, 1000).flatMap { $0.hasPrefix("http") ? $0 : nil }
        offer.image = clean(row["image"].map { "\($0)" }, 1000).flatMap { $0.hasPrefix("http") ? $0 : nil }
        offer.reason = clean(row["reason"].map { "\($0)" }, 300)
        offer.checked = flag(row["checked"]) ?? false
        if let code = clean(row["coupon"].map { "\($0)" }, 40) {
            let state = clean(row["coupon_state"].map { "\($0)" }, 20).flatMap(ShoppingCoupon.State.init(rawValue:)) ?? .untested
            offer.coupon = ShoppingCoupon(code: code, saving: number(row["coupon_saving"]), state: state)
        }
        return offer
    }

    nonisolated static func clean(_ text: String?, _ limit: Int) -> String? {
        let value = text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return value.isEmpty || value == "-" || value == "<null>" ? nil : String(value.prefix(limit))
    }

    /// 249, "249.99", "249,99", "1.299,00 €", "€1,299.00" → a number.
    nonisolated static func number(_ value: Any?) -> Double? {
        if let n = value as? NSNumber { return n.doubleValue.isFinite ? n.doubleValue : nil }
        guard var s = (value as? String)?.trimmingCharacters(in: .whitespaces), !s.isEmpty, s != "-" else { return nil }
        s = String(s.filter { "0123456789.,".contains($0) })
        guard !s.isEmpty else { return nil }
        let comma = s.lastIndex(of: ","), dot = s.lastIndex(of: ".")
        if let comma, let dot {
            // The later one is the decimal mark.
            s = comma > dot ? s.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")
                            : s.replacingOccurrences(of: ",", with: "")
        } else if let comma {
            // "1,299" (thousands) or "249,99" (decimals): two digits after the comma are cents.
            let after = s.distance(from: comma, to: s.endIndex) - 1
            s = after == 3 && s.filter({ $0 == "," }).count >= 1 && s.count > 4 ? s.replacingOccurrences(of: ",", with: "")
                                                                                 : s.replacingOccurrences(of: ",", with: ".")
        } else if let dot, s.filter({ $0 == "." }).count > 1 || s.distance(from: dot, to: s.endIndex) - 1 == 3 && s.count > 4 {
            s = s.replacingOccurrences(of: ".", with: "")
        }
        return Double(s)
    }

    nonisolated static func flag(_ value: Any?) -> Bool? {
        if let b = value as? Bool { return b }
        if let n = value as? NSNumber { return n.boolValue }
        guard let s = (value as? String)?.lowercased().trimmingCharacters(in: .whitespaces) else { return nil }
        if ["yes", "true", "on", "ja", "1"].contains(s) { return true }
        if ["no", "false", "off", "nein", "0"].contains(s) { return false }
        return nil
    }

    /// Two links to the same product page: tracking parameters and the fragment do not count.
    nonisolated static func same(_ a: String, _ b: String) -> Bool { canonical(a) == canonical(b) }

    nonisolated static func canonical(_ link: String) -> String {
        guard var parts = URLComponents(string: link.trimmingCharacters(in: .whitespaces)) else { return link.lowercased() }
        parts.fragment = nil
        parts.host = parts.host?.lowercased().replacingOccurrences(of: "www.", with: "")
        parts.scheme = "https"
        let noise = ["utm_", "ref", "tag", "gclid", "fbclid", "affid", "aff", "partner", "campaign"]
        parts.queryItems = parts.queryItems?.filter { item in !noise.contains { item.name.lowercased().hasPrefix($0) } }
        if parts.queryItems?.isEmpty == true { parts.queryItems = nil }
        var text = parts.string ?? link
        while text.hasSuffix("/") { text.removeLast() }
        return text
    }
}
