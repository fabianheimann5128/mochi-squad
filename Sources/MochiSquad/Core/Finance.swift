import AppKit
import Foundation
import PDFKit
import Vision

/// The Mochi app "Finances": income, expenses, subscriptions and the receipts behind them. Everything lies in the app
/// data on this Mac (apps/finance), never in the repository. Receipts are dropped onto the page (or into a watched
/// folder); the app reads their text itself and, unless the user chose to read on the Mac only, Mochi reads them too
/// and files them: who, when, how much, which category, and whether it repeats.

// MARK: - Money

extension Date {
    /// The day (or month) in the user's own time zone: "2026-11-15", never shifted to UTC.
    func local(_ format: String = "yyyy-MM-dd") -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = format
        return formatter.string(from: self)
    }
}

/// An amount in cents, so sums never drift.
typealias Cents = Int

enum Money {
    /// "39,95 €" / "€39.95", in the user's language.
    static func text(_ cents: Cents, _ currency: String = "EUR", sign: Bool = false, whole: Bool = false) -> String {
        let value = Decimal(cents) / 100
        var style = Decimal.FormatStyle.Currency(code: currency, locale: L10n.language == .en ? Locale(identifier: "en_IE") : Locale(identifier: "de_DE"))
        if whole { style = style.precision(.fractionLength(0)) }
        if sign { style = style.sign(strategy: .accountingAlways(showZero: false)) }
        let plain = value.formatted(style)
        return sign && cents > 0 && !plain.hasPrefix("+") ? "+" + plain : plain
    }

    /// Reads "39,95", "1.234,56", "1,234.56", "39.95 €", "EUR 12" → cents; "-8,50", "8,50-" and "(8.50)" are negative.
    static func cents(_ text: String?) -> Cents? {
        guard var s = text?.trimmingCharacters(in: .whitespacesAndNewlines), !s.isEmpty else { return nil }
        s = s.replacingOccurrences(of: "€", with: "").replacingOccurrences(of: "EUR", with: "").replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: "\u{00A0}", with: "").replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "'", with: "")
        // Accounting writes a debit in brackets: "(12.50)".
        let bracketed = s.count > 2 && s.hasPrefix("(") && s.hasSuffix(")")
        if bracketed { s = String(s.dropFirst().dropLast()) }
        // Some bank exports put the minus behind the number: "1.234,56-".
        let negative = bracketed || s.hasPrefix("-") || s.hasPrefix("−") || s.hasSuffix("-") || s.hasSuffix("−")
        s = s.trimmingCharacters(in: CharacterSet(charactersIn: "+-−"))
        guard !s.isEmpty, s.allSatisfy({ $0.isNumber || $0 == "," || $0 == "." }) else { return nil }
        let lastComma = s.lastIndex(of: ","), lastDot = s.lastIndex(of: ".")
        var decimalMark: Character?
        switch (lastComma, lastDot) {
        case let (c?, d?): decimalMark = c > d ? "," : "."
        case let (c?, nil): decimalMark = s.distance(from: c, to: s.endIndex) <= 3 ? "," : nil
        case let (nil, d?): decimalMark = s.distance(from: d, to: s.endIndex) <= 3 && s.filter({ $0 == "." }).count == 1 ? "." : nil
        default: decimalMark = nil
        }
        var whole = s, fraction = ""
        if let mark = decimalMark, let index = s.lastIndex(of: mark) {
            whole = String(s[..<index]); fraction = String(s[s.index(after: index)...])
        }
        whole.removeAll { $0 == "," || $0 == "." }
        guard let units = Int(whole.isEmpty ? "0" : whole), units < 100_000_000 else { return nil }
        let fractionDigits = (fraction + "00").prefix(2)
        guard let rest = Int(fractionDigits) else { return nil }
        let total = units * 100 + rest
        return negative ? -total : total
    }
}

// MARK: - Categories

enum FinanceCategory: String, Codable, CaseIterable, Identifiable {
    // Spending
    case housing, utilities, groceries, dining, transport, insurance, phone, media, software, shopping, health, education, travel, work, taxes, fees, other
    // Income
    case salary, freelance, refund, interest, gift, otherIncome
    /// Money moved between one's own accounts or pockets (Revolut top-ups, exchanges, savings): not counted.
    case transfer

    var id: String { rawValue }

    static let spending: [FinanceCategory] = [.housing, .utilities, .groceries, .dining, .transport, .insurance, .phone, .media, .software,
                                              .shopping, .health, .education, .travel, .work, .taxes, .fees, .other]
    static let earning: [FinanceCategory] = [.salary, .freelance, .refund, .interest, .gift, .otherIncome]

    var isIncome: Bool { Self.earning.contains(self) }

    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = FinanceCategory(rawValue: raw) ?? .other
    }

    /// What an agent or a person writes ("Lebensmittel", "groceries", "Telefon") → a category.
    static func guess(_ text: String?, income: Bool = false) -> FinanceCategory? {
        guard let text = text?.trimmingCharacters(in: .whitespaces).lowercased(), !text.isEmpty else { return nil }
        if let exact = FinanceCategory(rawValue: text) ?? allCases.first(where: { $0.titles.en.lowercased() == text || $0.titles.de.lowercased() == text }) { return exact }
        return allCases.first { $0.titles.en.lowercased().contains(text) || $0.titles.de.lowercased().contains(text) }
    }

    private var titles: (en: String, de: String) {
        switch self {
        case .housing: return ("Housing", "Wohnen")
        case .utilities: return ("Energy & utilities", "Energie & Nebenkosten")
        case .groceries: return ("Groceries", "Lebensmittel")
        case .dining: return ("Eating out", "Essen gehen")
        case .transport: return ("Transport", "Mobilität")
        case .insurance: return ("Insurance", "Versicherungen")
        case .phone: return ("Phone & internet", "Telefon & Internet")
        case .media: return ("Streaming & media", "Streaming & Medien")
        case .software: return ("Software & cloud", "Software & Cloud")
        case .shopping: return ("Shopping", "Einkäufe")
        case .health: return ("Health", "Gesundheit")
        case .education: return ("Education", "Bildung")
        case .travel: return ("Travel", "Reisen")
        case .work: return ("Work & business", "Arbeit & Business")
        case .taxes: return ("Taxes", "Steuern")
        case .fees: return ("Fees & bank", "Gebühren & Bank")
        case .other: return ("Other", "Sonstiges")
        case .salary: return ("Salary", "Gehalt")
        case .freelance: return ("Freelance & sales", "Selbstständig & Verkäufe")
        case .refund: return ("Refunds", "Erstattungen")
        case .interest: return ("Interest & dividends", "Zinsen & Dividenden")
        case .gift: return ("Gifts", "Geschenke")
        case .otherIncome: return ("Other income", "Sonstige Einnahmen")
        case .transfer: return ("Own transfers", "Umbuchungen")
        }
    }
    var title: String { t(titles.en, titles.de) }

    var symbol: String {
        switch self {
        case .housing: return "house"
        case .utilities: return "bolt"
        case .groceries: return "basket"
        case .dining: return "fork.knife"
        case .transport: return "tram"
        case .insurance: return "umbrella"
        case .phone: return "antenna.radiowaves.left.and.right"
        case .media: return "play.rectangle"
        case .software: return "app.badge"
        case .shopping: return "bag"
        case .health: return "cross.case"
        case .education: return "book"
        case .travel: return "airplane"
        case .work: return "briefcase"
        case .taxes: return "building.columns"
        case .fees: return "creditcard"
        case .other: return "square.grid.2x2"
        case .salary: return "banknote"
        case .freelance: return "person.crop.square"
        case .refund: return "arrow.uturn.backward"
        case .interest: return "chart.line.uptrend.xyaxis"
        case .gift: return "gift"
        case .otherIncome: return "plus.circle"
        case .transfer: return "arrow.left.arrow.right"
        }
    }

    /// Calm, distinct tones for charts; one hue family per kind of cost.
    var tint: (Double, Double, Double) {
        switch self {
        case .housing: return (0.30, 0.61, 1.00)
        case .utilities: return (0.98, 0.76, 0.30)
        case .groceries: return (0.33, 0.80, 0.55)
        case .dining: return (1.00, 0.55, 0.38)
        case .transport: return (0.55, 0.50, 1.00)
        case .insurance: return (0.38, 0.78, 0.86)
        case .phone: return (0.62, 0.70, 0.98)
        case .media: return (0.95, 0.45, 0.62)
        case .software: return (0.72, 0.55, 0.98)
        case .shopping: return (0.96, 0.65, 0.45)
        case .health: return (0.45, 0.85, 0.75)
        case .education: return (0.85, 0.80, 0.45)
        case .travel: return (0.40, 0.72, 0.98)
        case .work: return (0.65, 0.65, 0.70)
        case .taxes: return (0.80, 0.55, 0.50)
        case .fees: return (0.58, 0.58, 0.62)
        case .other: return (0.50, 0.50, 0.54)
        case .salary, .freelance, .refund, .interest, .gift, .otherIncome: return (0.20, 0.78, 0.52)
        case .transfer: return (0.45, 0.45, 0.48)
        }
    }

    /// From what a receipt says: shop names and words. Only a guess for the first look; Mochi decides.
    static func fromText(_ text: String) -> FinanceCategory {
        let s = text.lowercased()
        let rules: [(FinanceCategory, [String])] = [
            (.media, ["netflix", "spotify", "disney+", "disney plus", "youtube premium", "dazn", "audible", "apple music", "wow tv", "sky deutschland", "rundfunkbeitrag"]),
            (.software, ["adobe", "github", "openai", "anthropic", "claude", "chatgpt", "notion", "figma", "icloud", "google one", "dropbox", "microsoft 365", "1password", "jetbrains"]),
            (.phone, ["telekom", "vodafone", "o2 ", "telefónica", "telefonica", "1&1", "congstar", "freenet", "mobilfunk", "dsl", "glasfaser"]),
            (.utilities, ["stadtwerke", "strom", "gas ", "vattenfall", "e.on", "eon ", "enbw", "abschlag", "fernwärme", "wasser"]),
            (.housing, ["miete", "kaltmiete", "hausverwaltung", "nebenkostenabrechnung", "rent "]),
            (.insurance, ["versicherung", "allianz", "huk", "axa", "ergo", "debeka", "techniker krankenkasse", "insurance", "haftpflicht"]),
            (.groceries, ["rewe", "edeka", "aldi", "lidl", "kaufland", "netto", "penny", "dm-drogerie", "rossmann", "supermarkt", "alnatura"]),
            (.dining, ["restaurant", "lieferando", "wolt", "uber eats", "café", "cafe ", "bäckerei", "pizzeria", "bewirtung"]),
            (.transport, ["deutsche bahn", "db fernverkehr", "bahncard", "deutschlandticket", "bvg", "mvv", "hvv", "shell", "aral", "esso", "tankstelle", "uber", "bolt", "sixt", "parken", "miles mobility"]),
            (.travel, ["hotel", "booking.com", "airbnb", "lufthansa", "ryanair", "eurowings", "flug", "flight"]),
            (.health, ["apotheke", "arzt", "zahnarzt", "praxis", "physiotherapie", "pharmacy"]),
            (.education, ["udemy", "coursera", "volkshochschule", "kurs", "seminar", "schule"]),
            (.shopping, ["amazon", "zalando", "otto", "mediamarkt", "saturn", "ikea", "apple store", "about you"]),
            (.taxes, ["finanzamt", "steuerbescheid", "einkommensteuer", "kfz-steuer"]),
            (.fees, ["kontoführung", "bankgebühr", "gebühr", "paypal"]),
        ]
        return rules.first { _, words in words.contains { s.contains($0) } }?.0 ?? .other
    }
}

// MARK: - Entries, subscriptions, receipts

/// One booking: money that came in or went out.
struct FinanceEntry: Codable, Identifiable, Equatable {
    enum Kind: String, Codable, CaseIterable, Identifiable {
        case income, expense
        var id: String { rawValue }
        var title: String { self == .income ? t("Income", "Einnahme") : t("Expense", "Ausgabe") }
    }

    var id = UUID()
    /// Where it came from, to recognise it again (an invoice number, a mail id); never two entries with the same key.
    var key: String?
    var kind: Kind = .expense
    var title: String
    /// Always positive; `kind` says the direction.
    var amount: Cents
    var currency = "EUR"
    var date: Date
    var category: FinanceCategory = .other
    var note: String?
    var invoiceNumber: String?
    var due: Date?
    var document: UUID?
    var subscription: UUID?
    /// Who entered it: "Mochi", "Mac" (read on the Mac), `FinanceEntry.byHand`, or a bank's name.
    var via: String?
    /// The stored mark of a booking the user typed in themselves; shown as `viaText`.
    static let byHand = "Hand"

    /// `via` in words for the "From" column; bookings saved before keep working, they hold the same mark.
    var viaText: String {
        guard let via else { return "–" }
        return via == Self.byHand ? t("Entered by you", "Von dir") : via
    }

    init(kind: Kind = .expense, title: String, amount: Cents, date: Date, category: FinanceCategory = .other) {
        self.kind = kind; self.title = title; self.amount = abs(amount); self.date = date; self.category = category
    }

    var signed: Cents { kind == .income ? amount : -amount }
}

/// Something that comes back: a subscription, rent, a salary.
struct FinanceSubscription: Codable, Identifiable, Equatable {
    enum Interval: String, Codable, CaseIterable, Identifiable {
        case weekly, biweekly, monthly, quarterly, halfYearly, yearly
        var id: String { rawValue }
        var title: String {
            switch self {
            case .weekly: return t("weekly", "wöchentlich")
            case .biweekly: return t("every 2 weeks", "alle 2 Wochen")
            case .monthly: return t("monthly", "monatlich")
            case .quarterly: return t("quarterly", "vierteljährlich")
            case .halfYearly: return t("every 6 months", "halbjährlich")
            case .yearly: return t("yearly", "jährlich")
            }
        }
        var short: String {
            switch self {
            case .weekly: return t("/wk", "/Wo.")
            case .biweekly: return t("/2 wk", "/2 Wo.")
            case .monthly: return t("/mo", "/Mon.")
            case .quarterly: return t("/qtr", "/Quartal")
            case .halfYearly: return t("/6 mo", "/Halbj.")
            case .yearly: return t("/yr", "/Jahr")
            }
        }
        /// Factor to a monthly amount.
        var perMonth: Double {
            switch self {
            case .weekly: return 52.0 / 12
            case .biweekly: return 26.0 / 12
            case .monthly: return 1
            case .quarterly: return 1.0 / 3
            case .halfYearly: return 1.0 / 6
            case .yearly: return 1.0 / 12
            }
        }
        func step(_ date: Date, by count: Int = 1, calendar: Calendar = .current) -> Date {
            switch self {
            case .weekly: return calendar.date(byAdding: .weekOfYear, value: count, to: date) ?? date
            case .biweekly: return calendar.date(byAdding: .weekOfYear, value: 2 * count, to: date) ?? date
            case .monthly: return calendar.date(byAdding: .month, value: count, to: date) ?? date
            case .quarterly: return calendar.date(byAdding: .month, value: 3 * count, to: date) ?? date
            case .halfYearly: return calendar.date(byAdding: .month, value: 6 * count, to: date) ?? date
            case .yearly: return calendar.date(byAdding: .year, value: count, to: date) ?? date
            }
        }
        static func guess(_ text: String?) -> Interval? {
            guard let s = text?.lowercased().trimmingCharacters(in: .whitespaces), !s.isEmpty, !["none", "no", "nein", "-", "once", "einmalig"].contains(s) else { return nil }
            if let exact = Interval(rawValue: s) { return exact }
            // "biweekly", "alle 2 Wochen", "zweiwöchentlich", "every 14 days": every two weeks, not every week.
            if ["biweek", "bi-week", "fortnight", "2 week", "two week", "2 woch", "zwei woch", "zweiwöch", "14 day", "14 tag", "14-täg", "14täg"].contains(where: { s.contains($0) }) { return .biweekly }
            if s.contains("week") || s.contains("woch") || s.contains("wöch") { return .weekly }
            if s.contains("quart") || s.contains("viertel") { return .quarterly }
            if s.contains("half") || s.contains("halb") || s.contains("6") { return .halfYearly }
            if s.contains("year") || s.contains("jahr") || s.contains("annual") || s.contains("jährl") { return .yearly }
            if s.contains("month") || s.contains("monat") { return .monthly }
            return nil
        }
    }

    var id = UUID()
    var kind: FinanceEntry.Kind = .expense
    var name: String
    var amount: Cents
    var currency = "EUR"
    var interval: Interval = .monthly
    /// The next time it is due.
    var next: Date
    var category: FinanceCategory = .other
    /// The last day it can still be cancelled for the next term.
    var cancelBy: Date?
    var active = true
    var since: Date?
    var website: String?
    var note: String?

    init(name: String, amount: Cents, interval: Interval = .monthly, next: Date, category: FinanceCategory = .other, kind: FinanceEntry.Kind = .expense) {
        self.name = name; self.amount = abs(amount); self.interval = interval; self.next = next; self.category = category; self.kind = kind
    }

    var monthly: Cents { Cents((Double(amount) * interval.perMonth).rounded()) }
    var yearly: Cents { Cents((Double(amount) * interval.perMonth * 12).rounded()) }

    /// The next due date that is not in the past.
    func upcoming(from now: Date = Date(), calendar: Calendar = .current) -> Date {
        // Counted from `next` each time, so a payment on the 31st stays on the month's last day (31 Jan → 28 Feb → 31 Mar).
        var date = next
        let today = calendar.startOfDay(for: now)
        var steps = 0
        while date < today, steps < 600 { steps += 1; date = interval.step(next, by: steps, calendar: calendar) }
        return date
    }

    /// The cancellation deadline lies within the next `days` days.
    func cancelSoon(within days: Int = 30, now: Date = Date()) -> Bool {
        guard active, let cancelBy else { return false }
        let left = cancelBy.timeIntervalSince(Calendar.current.startOfDay(for: now)) / 86_400
        return left >= 0 && left <= Double(days)
    }
}

/// A receipt or invoice the user gave Mochi: the file, and what was read from it.
struct FinanceDocument: Codable, Identifiable, Equatable {
    enum Status: String, Codable {
        /// Waiting for Mochi to read it.
        case reading
        /// Read and filed.
        case done
        /// Read, but something is unsure: the user should have a look.
        case review
        /// Could not be read.
        case failed

        var title: String {
            switch self {
            case .reading: return t("Reading…", "Wird gelesen …")
            case .done: return t("Filed", "Abgelegt")
            case .review: return t("Please check", "Bitte prüfen")
            case .failed: return t("Not readable", "Nicht lesbar")
            }
        }
    }

    var id = UUID()
    /// The name it had when it came in.
    var original: String
    /// Path inside the app's documents folder.
    var file: String
    var added: Date
    var status: Status = .reading
    var entry: UUID?
    /// Where it came from: "Drop", "Folder", "Mail", "Chat".
    var source: String?
    /// How often Mochi was asked to read it.
    var attempts = 0
    /// One line from Mochi when something was unclear.
    var remark: String?
}

/// How the app gets and reads receipts.
struct FinanceSettings: Codable, Equatable {
    /// Read receipts on this Mac only (text recognition), without asking Mochi.
    var localOnly = false
    /// A Finder folder whose new PDFs and pictures come in by themselves.
    var watchFolder: String?
    /// Files in the watched folder from before this moment are left alone.
    var watchSince: Date?
    /// Mochi looks through the connected mailbox once a day for invoices.
    var mailbox = false
    var currency = "EUR"
}

// MARK: - Reading a receipt on the Mac

/// What the app can tell from a receipt's text without help: total, date, who, invoice number, whether it repeats.
struct ReceiptGuess: Equatable {
    var title: String?
    var amount: Cents?
    var date: Date?
    var invoiceNumber: String?
    var category: FinanceCategory = .other
    var interval: FinanceSubscription.Interval?
    var income = false

    static func parse(_ text: String, fileName: String = "") -> ReceiptGuess {
        var guess = ReceiptGuess()
        let lines = text.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        let lower = text.lowercased()

        // Total: the largest amount on a line that names a total; otherwise the largest amount with a currency sign.
        let totalWords = ["gesamtbetrag", "rechnungsbetrag", "endbetrag", "zu zahlen", "zahlbetrag", "gesamtsumme", "summe", "gesamt", "total", "amount due", "betrag"]
        func amounts(in line: String) -> [Cents] {
            let pattern = #"(?<![\d.,])-?\d{1,3}(?:[.\s']\d{3})*(?:[.,]\d{2})(?![\d])|(?<![\d.,])-?\d+[.,]\d{2}(?![\d])"#
            guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
            return regex.matches(in: line, range: NSRange(line.startIndex..., in: line)).compactMap { match in
                Range(match.range, in: line).flatMap { Money.cents(String(line[$0]).replacingOccurrences(of: " ", with: "")) }
            }.filter { $0 > 0 && $0 < 10_000_000 }
        }
        let totalLines = lines.filter { line in let l = line.lowercased(); return totalWords.contains { l.contains($0) } && !l.contains("netto") && !l.contains("mwst") && !l.contains("ust") }
        if let best = totalLines.flatMap(amounts).max() {
            guess.amount = best
        } else {
            let marked = lines.filter { $0.contains("€") || $0.lowercased().contains("eur") }
            guess.amount = (marked.isEmpty ? lines : marked).flatMap(amounts).max()
        }

        // Date: prefer the line that names the invoice date.
        let dateLines = lines.filter { let l = $0.lowercased(); return l.contains("rechnungsdatum") || l.contains("datum") || l.contains("date") }
        guess.date = (dateLines + lines).lazy.compactMap(Self.firstDate).first

        // Invoice number.
        if let regex = try? NSRegularExpression(pattern: #"(?i)(rechnungs?-?\s?(nr|nummer)|invoice\s?(no|number|#)|beleg-?nr)\.?:?\s*([A-Z0-9][A-Z0-9\-/]{2,})"#),
           let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)), let range = Range(match.range(at: 4), in: text) {
            guess.invoiceNumber = String(text[range])
        }

        // Who: a line near the top that looks like a name, not like a heading, an address or a number.
        let skip = ["rechnung", "invoice", "quittung", "beleg", "receipt", "seite", "page", "datum", "date", "kunde", "customer", "www.", "http", "@", "tel.", "tel:", "telefon:", "fax", "str.", "straße", "strasse"]
        guess.title = lines.prefix(12).first { line in
            let l = line.lowercased()
            let letters = line.filter(\.isLetter).count
            return letters >= 3 && line.count <= 48 && Double(letters) / Double(line.count) > 0.6 && !skip.contains { l.contains($0) }
                && line.range(of: #"^\d{5}\s"#, options: .regularExpression) == nil
        }
        if guess.title == nil {
            let name = (fileName as NSString).deletingPathExtension.replacingOccurrences(of: "_", with: " ").replacingOccurrences(of: "-", with: " ")
            if name.filter(\.isLetter).count >= 3 { guess.title = name }
        }

        guess.category = FinanceCategory.fromText(lower + " " + fileName.lowercased())
        if ["abonnement", "abo ", "monatlich", "pro monat", "/monat", "subscription", "monthly", "mitgliedschaft", "laufzeit"].contains(where: { lower.contains($0) }) {
            guess.interval = .monthly
        }
        if ["jährlich", "pro jahr", "yearly", "annual", "jahresbeitrag"].contains(where: { lower.contains($0) }) { guess.interval = .yearly }
        if ["gutschrift", "auszahlung", "gehaltsabrechnung", "lohnabrechnung", "credit note"].contains(where: { lower.contains($0) }) {
            guess.income = true
            guess.category = lower.contains("gehalt") || lower.contains("lohn") ? .salary : .refund
        }
        return guess
    }

    static func firstDate(in line: String) -> Date? {
        let patterns: [(String, String)] = [(#"\b\d{1,2}\.\d{1,2}\.\d{4}\b"#, "d.M.yyyy"), (#"\b\d{4}-\d{2}-\d{2}\b"#, "yyyy-MM-dd"),
                                            (#"\b\d{1,2}\.\d{1,2}\.\d{2}\b"#, "d.M.yy"), (#"\b\d{1,2}/\d{1,2}/\d{4}\b"#, "MM/dd/yyyy")]
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        for (pattern, format) in patterns {
            guard let range = line.range(of: pattern, options: .regularExpression) else { continue }
            formatter.dateFormat = format
            if let date = formatter.date(from: String(line[range])) { return date }
        }
        // "3. November 2026", "November 3, 2026"
        let words = DateFormatter()
        for (locale, format) in [("de_DE", "d. MMMM yyyy"), ("de_DE", "d. MMM yyyy"), ("en_US", "MMMM d, yyyy"), ("en_US", "d MMMM yyyy")] {
            words.locale = Locale(identifier: locale); words.dateFormat = format
            let pattern = format.hasPrefix("MMMM") ? #"[A-Z][a-z]+ \d{1,2}, \d{4}"# : #"\d{1,2}\.? [A-ZÄÖÜ][a-zäöü]+\.? \d{4}"#
            if let range = line.range(of: pattern, options: .regularExpression), let date = words.date(from: String(line[range])) { return date }
        }
        return nil
    }
}

/// Text from a PDF or a picture, read on this Mac: the PDF's own text, or text recognition (Vision) for scans and photos.
enum ReceiptText {
    static let kinds: Set<String> = ["pdf", "png", "jpg", "jpeg", "heic", "heif", "tiff", "tif", "webp", "gif"]

    static func read(_ file: URL) -> String {
        let ext = file.pathExtension.lowercased()
        if ext == "pdf", let pdf = PDFDocument(url: file) {
            let own = (0..<min(pdf.pageCount, 6)).compactMap { pdf.page(at: $0)?.string }.joined(separator: "\n")
            if own.filter(\.isLetter).count > 40 { return own }
            // A scan: recognise the first pages as pictures.
            return (0..<min(pdf.pageCount, 3)).compactMap { index -> String? in
                guard let page = pdf.page(at: index) else { return nil }
                let image = page.thumbnail(of: CGSize(width: 1700, height: 2200), for: .mediaBox)
                return image.cgImage(forProposedRect: nil, context: nil, hints: nil).map(recognise)
            }.joined(separator: "\n")
        }
        guard let image = NSImage(contentsOf: file)?.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return "" }
        return recognise(image)
    }

    static func recognise(_ image: CGImage) -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["de-DE", "en-US"]
        request.usesLanguageCorrection = true
        try? VNImageRequestHandler(cgImage: image).perform([request])
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
    }

    /// A small picture of the receipt for the page.
    static func thumbnail(_ file: URL, size: CGFloat = 320) -> NSImage? {
        if file.pathExtension.lowercased() == "pdf", let page = PDFDocument(url: file)?.page(at: 0) {
            return page.thumbnail(of: CGSize(width: size, height: size * 1.4), for: .mediaBox)
        }
        return NSImage(contentsOf: file)
    }
}

// MARK: - Numbers

struct FinanceMonth: Equatable {
    var start: Date
    var income: Cents
    var expense: Cents
    var balance: Cents { income - expense }
}

// MARK: - Store

@MainActor final class FinanceStore: ObservableObject {
    nonisolated static let appID = "finance"
    static let shared = FinanceStore()

    @Published private(set) var entries: [FinanceEntry]
    @Published private(set) var subscriptions: [FinanceSubscription]
    @Published private(set) var documents: [FinanceDocument]
    @Published private(set) var settings: FinanceSettings

    let folder: URL
    /// Where the receipts lie, sorted by year.
    var filesFolder: URL { folder.appendingPathComponent("documents", isDirectory: true) }

    /// Asks Mochi to read what is waiting (set by the app); false when Mochi could not be started.
    var askMochi: (() -> Bool)?
    /// Called when the mailbox setting changed, so the daily routine follows it (set by the app).
    var onSettingsChange: ((FinanceSettings) -> Void)?
    /// The project folders Mochi works in; incoming receipts and Mochi's answers lie in the first.
    var projects: () -> [URL] = { [] }

    init(folder: URL = AppPaths.folder("apps").appendingPathComponent(FinanceStore.appID, isDirectory: true)) {
        self.folder = folder
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        var entries = JSONFile.load([FinanceEntry].self, from: folder.appendingPathComponent("entries.json")) ?? []
        var subscriptions = JSONFile.load([FinanceSubscription].self, from: folder.appendingPathComponent("subscriptions.json")) ?? []
        let repaired = Self.repairYears(&entries, &subscriptions)
        self.entries = entries
        self.subscriptions = subscriptions
        documents = JSONFile.load([FinanceDocument].self, from: folder.appendingPathComponent("documents.json")) ?? []
        settings = JSONFile.load(FinanceSettings.self, from: folder.appendingPathComponent("settings.json")) ?? FinanceSettings()
        if repaired {
            // Only the repaired files: a documents.json that failed to load must not be overwritten with nothing.
            try? JSONFile.save(entries, to: folder.appendingPathComponent("entries.json"))
            try? JSONFile.save(subscriptions, to: folder.appendingPathComponent("subscriptions.json"))
        }
    }

    /// After the app was removed with its data (the folder went to the Trash): starts empty, so nothing old is written back.
    func forgetData() {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        entries = []
        subscriptions = []
        documents = []
        settings = FinanceSettings()
    }

    /// Earlier versions read a two-digit year ("15.01.24", from DKB or Sparkasse) as a four-digit one: the day became
    /// the year and the year the day (the year 15, 24 January). Puts such dates back (15 January 2024). Only dates
    /// before the year 100 are touched, so running it again changes nothing. True if something changed.
    nonisolated static func repairYears(_ entries: inout [FinanceEntry], _ subscriptions: inout [FinanceSubscription]) -> Bool {
        var changed = false
        func fix(_ date: inout Date?) { if let old = date, let good = repairedDate(old) { date = good; changed = true } }
        for index in entries.indices {
            if let good = repairedDate(entries[index].date) { entries[index].date = good; changed = true }
            fix(&entries[index].due)
        }
        for index in subscriptions.indices {
            if let good = repairedDate(subscriptions[index].next) { subscriptions[index].next = good; changed = true }
            fix(&subscriptions[index].since); fix(&subscriptions[index].cancelBy)
        }
        return changed
    }

    /// The real date behind one read the wrong way; nil for a date that is fine (the year 100 or later).
    nonisolated static func repairedDate(_ date: Date) -> Date? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let parts = calendar.dateComponents([.era, .year, .month, .day], from: date)
        guard parts.era == 1, let year = parts.year, year < 100, let month = parts.month, let day = parts.day else { return nil }
        // "dd.MM.yy" read as "yyyy-MM-dd": the wrong year is the real day, the wrong day the real year.
        if (1...31).contains(year), let swapped = calendar.date(from: DateComponents(year: 2000 + day, month: month, day: year)),
           calendar.component(.day, from: swapped) == year, calendar.component(.month, from: swapped) == month {
            return swapped
        }
        return calendar.date(byAdding: .year, value: 2000, to: date)
    }

    // MARK: Reading the numbers

    var sorted: [FinanceEntry] { entries.sorted { $0.date > $1.date } }
    var activeSubscriptions: [FinanceSubscription] { subscriptions.filter(\.active).sorted { $0.upcoming() < $1.upcoming() } }
    var reading: [FinanceDocument] { documents.filter { $0.status == .reading } }
    var toCheck: [FinanceDocument] { documents.filter { $0.status == .review || $0.status == .failed } }

    /// The currency every total is in. Bookings in other currencies stay in the lists with their own currency, but are
    /// never added to these totals: 100 USD are not 100 €.
    var mainCurrency: String { Self.currencyCode(settings.currency) }

    /// A currency as its code: "eur", "€" and an empty field (the default) are "EUR".
    nonisolated static func currencyCode(_ text: String) -> String {
        let code = text.trimmingCharacters(in: .whitespaces).uppercased()
        return code.isEmpty || code == "€" ? "EUR" : code
    }

    /// Whether a booking is added up in the totals: in the main currency and not a move between one's own accounts.
    func counted(_ entry: FinanceEntry) -> Bool { entry.category != .transfer && Self.currencyCode(entry.currency) == mainCurrency }

    /// Bookings between `start` and `end` the totals leave out because of their currency, by currency ("USD": 3).
    func notCounted(from start: Date, to end: Date) -> [String: Int] {
        var counts = [String: Int]()
        for entry in entries where entry.category != .transfer && entry.date >= start && entry.date < end && Self.currencyCode(entry.currency) != mainCurrency {
            counts[Self.currencyCode(entry.currency), default: 0] += 1
        }
        return counts
    }

    /// Bookings of a month left out of its totals because of their currency.
    func notCounted(inMonth date: Date, calendar: Calendar = .current) -> [String: Int] {
        let interval = calendar.dateInterval(of: .month, for: date) ?? DateInterval(start: date, duration: 0)
        return notCounted(from: interval.start, to: interval.end)
    }

    /// Active subscriptions in another currency, left out of `subscriptionsPerMonth`.
    var subscriptionsNotCounted: [String: Int] {
        var counts = [String: Int]()
        for s in subscriptions where s.active && s.kind == .expense && Self.currencyCode(s.currency) != mainCurrency { counts[Self.currencyCode(s.currency), default: 0] += 1 }
        return counts
    }

    /// "Not counted: 3 transactions in USD" for the page; nil when everything is counted.
    static func notCountedHint(_ counts: [String: Int], subscriptions: Bool = false) -> String? {
        guard !counts.isEmpty else { return nil }
        let parts = counts.sorted { $0.key < $1.key }.map { currency, count in
            subscriptions
                ? (count == 1 ? t("1 subscription in \(currency)", "1 Abo in \(currency)") : t("\(count) subscriptions in \(currency)", "\(count) Abos in \(currency)"))
                : (count == 1 ? t("1 transaction in \(currency)", "1 Buchung in \(currency)") : t("\(count) transactions in \(currency)", "\(count) Buchungen in \(currency)"))
        }
        return t("Not counted: ", "Nicht mitgezählt: ") + parts.joined(separator: ", ")
    }

    func month(_ date: Date, calendar: Calendar = .current) -> FinanceMonth {
        let interval = calendar.dateInterval(of: .month, for: date) ?? DateInterval(start: date, duration: 0)
        let inMonth = entries.filter { interval.contains($0.date) && $0.date < interval.end && counted($0) }
        return FinanceMonth(start: interval.start, income: inMonth.filter { $0.kind == .income }.map(\.amount).reduce(0, +),
                            expense: inMonth.filter { $0.kind == .expense }.map(\.amount).reduce(0, +))
    }

    /// The last `count` months, oldest first.
    func months(_ count: Int = 12, until date: Date = Date(), calendar: Calendar = .current) -> [FinanceMonth] {
        (0..<count).reversed().map { back in month(calendar.date(byAdding: .month, value: -back, to: date) ?? date, calendar: calendar) }
    }

    /// Spending of a month by category, largest first.
    func spending(in date: Date, calendar: Calendar = .current) -> [(category: FinanceCategory, amount: Cents)] {
        let interval = calendar.dateInterval(of: .month, for: date) ?? DateInterval(start: date, duration: 0)
        var sums = [FinanceCategory: Cents]()
        for entry in entries where entry.kind == .expense && counted(entry) && entry.date >= interval.start && entry.date < interval.end { sums[entry.category, default: 0] += entry.amount }
        return sums.map { ($0.key, $0.value) }.sorted { $0.1 > $1.1 }
    }

    var subscriptionsPerMonth: Cents {
        subscriptions.filter { $0.active && $0.kind == .expense && Self.currencyCode($0.currency) == mainCurrency }.map(\.monthly).reduce(0, +)
    }

    /// Subscriptions due in the next `days` days, soonest first.
    func upcoming(days: Int = 30, now: Date = Date()) -> [(subscription: FinanceSubscription, date: Date)] {
        let limit = now.addingTimeInterval(Double(days) * 86_400)
        return activeSubscriptions.map { ($0, $0.upcoming(from: now)) }.filter { $0.1 <= limit }.sorted { $0.1 < $1.1 }
    }

    func document(_ id: UUID?) -> FinanceDocument? { id.flatMap { id in documents.first { $0.id == id } } }
    func fileURL(_ document: FinanceDocument) -> URL { filesFolder.appendingPathComponent(document.file) }

    // MARK: Changes by hand

    func save(_ entry: FinanceEntry) {
        if let index = entries.firstIndex(where: { $0.id == entry.id }) { entries[index] = entry } else { entries.append(entry) }
        persist()
    }

    func removeEntry(_ id: UUID) {
        entries.removeAll { $0.id == id }
        persist()
    }

    func save(_ subscription: FinanceSubscription) {
        if let index = subscriptions.firstIndex(where: { $0.id == subscription.id }) { subscriptions[index] = subscription } else { subscriptions.append(subscription) }
        persist()
    }

    func removeSubscription(_ id: UUID) {
        subscriptions.removeAll { $0.id == id }
        for index in entries.indices where entries[index].subscription == id { entries[index].subscription = nil }
        persist()
    }

    /// Removes a receipt and its file; the booking stays unless `withEntry`.
    func removeDocument(_ id: UUID, withEntry: Bool = false) {
        guard let document = document(id) else { return }
        try? FileManager.default.trashItem(at: fileURL(document), resultingItemURL: nil)
        if withEntry, let entry = document.entry { entries.removeAll { $0.id == entry } }
        for index in entries.indices where entries[index].document == id { entries[index].document = nil }
        documents.removeAll { $0.id == id }
        persist()
    }

    func setSettings(_ new: FinanceSettings) {
        guard new != settings else { return }
        var new = new
        if new.watchFolder != settings.watchFolder { new.watchSince = new.watchFolder == nil ? nil : Date() }
        settings = new
        try? JSONFile.save(settings, to: folder.appendingPathComponent("settings.json"))
        onSettingsChange?(settings)
    }

    func markChecked(_ id: UUID) {
        guard let index = documents.firstIndex(where: { $0.id == id }) else { return }
        documents[index].status = .done
        documents[index].remark = nil
        persist()
    }

    func replaceEntries(_ new: [FinanceEntry]) {
        entries = new
        persist()
    }

    private func persist() {
        try? JSONFile.save(entries, to: folder.appendingPathComponent("entries.json"))
        try? JSONFile.save(subscriptions, to: folder.appendingPathComponent("subscriptions.json"))
        try? JSONFile.save(documents, to: folder.appendingPathComponent("documents.json"))
    }

    // MARK: Receipts coming in

    /// Takes receipts in: each file is copied into the app's documents, read on this Mac at once (a first booking the
    /// user sees right away), and then handed to Mochi, who reads it properly and files it. Returns how many came in.
    @discardableResult
    func add(_ files: [URL], source: String = "Drop", now: Date = Date()) async -> Int {
        var added = [FinanceDocument]()
        for file in files where ReceiptText.kinds.contains(file.pathExtension.lowercased()) {
            guard let document = take(file, source: source, now: now) else { continue }
            added.append(document)
        }
        guard !added.isEmpty else { return 0 }
        for document in added {
            let url = fileURL(document)
            let text = await Task.detached(priority: .userInitiated) { ReceiptText.read(url) }.value
            firstLook(document.id, text: text)
            if !settings.localOnly { handToMochi(document.id, text: text) }
        }
        if !settings.localOnly { _ = askMochi?() }
        return added.count
    }

    /// Copies one file into documents/<year>/; nil if it is already there (same name and size) or unreadable.
    private func take(_ file: URL, source: String, now: Date) -> FinanceDocument? {
        let fm = FileManager.default
        let size = (try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        guard size > 0, size < 40_000_000 else { return nil }
        if documents.contains(where: { $0.original == file.lastPathComponent && (try? fileURL($0).resourceValues(forKeys: [.fileSizeKey]).fileSize) == size }) { return nil }
        let year = String(Calendar.current.component(.year, from: now))
        let folder = filesFolder.appendingPathComponent(year, isDirectory: true)
        try? fm.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let id = UUID()
        let name = id.uuidString.prefix(8).lowercased() + "." + file.pathExtension.lowercased()
        do { try fm.copyItem(at: file, to: folder.appendingPathComponent(name)) } catch { return nil }
        let document = FinanceDocument(id: id, original: file.lastPathComponent, file: year + "/" + name, added: now, source: source)
        documents.append(document)
        persist()
        return document
    }

    /// The Mac's own reading: a booking from what the text says, marked so the user sees it is a first guess.
    func firstLook(_ id: UUID, text: String) {
        guard let index = documents.firstIndex(where: { $0.id == id }) else { return }
        let guess = ReceiptGuess.parse(text, fileName: documents[index].original)
        guard let amount = guess.amount else {
            if settings.localOnly { documents[index].status = text.isEmpty ? .failed : .review }
            persist()
            return
        }
        let kind: FinanceEntry.Kind = guess.income ? .income : .expense
        let bank = Self.bankMatch(in: entries, amount: amount, kind: kind, date: guess.date ?? documents[index].added).map { entries[$0] }
        var entry = documents[index].entry.flatMap { e in entries.first { $0.id == e } } ?? bank
            ?? FinanceEntry(kind: guess.income ? .income : .expense, title: guess.title ?? documents[index].original, amount: amount,
                            date: guess.date ?? documents[index].added, category: guess.category)
        entry.invoiceNumber = guess.invoiceNumber ?? entry.invoiceNumber
        entry.document = id
        if bank == nil { entry.via = "Mac" }
        save(entry)
        documents[index].entry = entry.id
        if settings.localOnly {
            documents[index].status = guess.title == nil || guess.date == nil ? .review : .done
            if let interval = guess.interval { linkSubscription(entry.id, interval: interval) }
            rename(id)
        }
        persist()
    }

    /// Copies the receipt and its text where Mochi reads (the project's .mochi/apps/finance/incoming).
    private func handToMochi(_ id: UUID, text: String) {
        guard let document = document(id), let incoming = Self.incoming(projects()) else { return }
        try? FileManager.default.createDirectory(at: incoming, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        // Receipts pass through the project folder only while Mochi reads them; never into a repository or a sync.
        let ignore = incoming.deletingLastPathComponent().appendingPathComponent(".gitignore")
        if !FileManager.default.fileExists(atPath: ignore.path) { try? Data("*\n".utf8).write(to: ignore) }
        let base = incoming.appendingPathComponent(id.uuidString)
        try? FileManager.default.removeItem(at: base.appendingPathExtension(fileURL(document).pathExtension))
        try? FileManager.default.copyItem(at: fileURL(document), to: base.appendingPathExtension(fileURL(document).pathExtension))
        if !text.isEmpty { try? Data(text.prefix(20_000).utf8).write(to: base.appendingPathExtension("txt"), options: .atomic) }
        if let index = documents.firstIndex(where: { $0.id == id }) { documents[index].attempts += 1 }
        persist()
    }

    nonisolated static func incoming(_ projects: [URL]) -> URL? {
        projects.first.map { $0.appendingPathComponent(".mochi/apps/finance/incoming", isDirectory: true) }
    }
    nonisolated static func inbox(_ projects: [URL]) -> URL? {
        projects.first.map { $0.appendingPathComponent(".mochi/apps/finance/inbox", isDirectory: true) }
    }

    /// Mochi's answers (one JSON file per receipt or booking) and files a helper put into the incoming folder by itself
    /// (an invoice from the mailbox). Every answer is read once and then removed.
    func readInbox() async {
        let fm = FileManager.default
        if let inbox = Self.inbox(projects()) {
            for file in (try? fm.contentsOfDirectory(at: inbox, includingPropertiesForKeys: nil)) ?? [] where file.pathExtension == "json" {
                defer { try? fm.removeItem(at: file) }
                guard let data = AppPaths.readSmallFile(file, limit: 64_000),
                      let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { continue }
                record(object.compactMapValues { $0 as? String ?? ($0 as? NSNumber)?.stringValue })
            }
        }
        // Files that came into the incoming folder without the app (a helper saved a mail's attachment there).
        if let incoming = Self.incoming(projects()) {
            let strangers = ((try? fm.contentsOfDirectory(at: incoming, includingPropertiesForKeys: nil)) ?? []).filter { file in
                ReceiptText.kinds.contains(file.pathExtension.lowercased()) && UUID(uuidString: file.deletingPathExtension().lastPathComponent) == nil
            }
            if !strangers.isEmpty {
                await add(strangers, source: "Mail")
                strangers.forEach { try? fm.removeItem(at: $0) }
            }
        }
        // Reading that never came back within half an hour (Mochi could not start, the plan was used up): the Mac's own
        // guess stays, marked for the user to check.
        let stale = documents.filter { $0.status == .reading && Date().timeIntervalSince($0.added) > 30 * 60 }
        for document in stale {
            guard let index = documents.firstIndex(where: { $0.id == document.id }) else { continue }
            documents[index].status = documents[index].entry == nil ? .failed : .review
            documents[index].remark = documents[index].remark ?? t("Mochi could not read this receipt; the amounts are the Mac's own guess.", "Mochi konnte den Beleg nicht lesen; die Beträge sind die Schätzung des Macs.")
            cleanIncoming(document.id)
        }
        if !stale.isEmpty { persist() }
    }

    /// Looks for new receipts in the watched folder.
    func scanWatchedFolder() async {
        guard let path = settings.watchFolder else { return }
        let since = settings.watchSince ?? .distantPast
        let fm = FileManager.default
        let files = ((try? fm.contentsOfDirectory(at: URL(fileURLWithPath: path), includingPropertiesForKeys: [.contentModificationDateKey, .creationDateKey], options: [.skipsHiddenFiles])) ?? [])
            .filter { file in
                let values = try? file.resourceValues(forKeys: [.contentModificationDateKey, .creationDateKey])
                let date = max(values?.contentModificationDate ?? .distantPast, values?.creationDate ?? .distantPast)
                return ReceiptText.kinds.contains(file.pathExtension.lowercased()) && date > since
            }
        guard !files.isEmpty else { return }
        var new = settings
        new.watchSince = Date()
        settings = new
        try? JSONFile.save(settings, to: folder.appendingPathComponent("settings.json"))
        await add(files, source: "Folder")
    }

    // MARK: Mochi's answers and tool calls

    enum RecordError: Error { case missing(String) }

    /// One answer from Mochi: a read receipt (`document`), a new booking, a subscription, or a change. Keys:
    /// kind (income/expense/subscription), title, amount, currency, date, category, recurring, next, cancel_by,
    /// invoice_number, due, note, key, document, confidence, remark, delete.
    @discardableResult
    func record(_ fields: [String: String], now: Date = Date()) -> Result<String, RecordError> {
        func field(_ key: String, _ limit: Int = 300) -> String? {
            let value = fields[key]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return value.isEmpty || value == "-" ? nil : String(value.prefix(limit))
        }
        let documentID = field("document").flatMap(UUID.init(uuidString:))
        let kindText = field("kind")?.lowercased() ?? ""
        let interval = FinanceSubscription.Interval.guess(field("recurring") ?? field("interval"))

        // A subscription on its own ("Netflix 13,99 a month").
        if kindText == "subscription" || kindText == "abo" {
            guard let name = field("title", 120) else { return .failure(.missing("title")) }
            if field("delete") == "yes" {
                guard let found = subscriptions.first(where: { $0.name.lowercased() == name.lowercased() }) else { return .failure(.missing("an existing subscription of that name")) }
                removeSubscription(found.id)
                return .success("removed subscription " + name)
            }
            var subscription = subscriptions.first { $0.name.lowercased() == name.lowercased() }
                ?? FinanceSubscription(name: name, amount: 0, next: now)
            if let amount = Money.cents(field("amount")) { subscription.amount = abs(amount) }
            guard subscription.amount > 0 else { return .failure(.missing("amount")) }
            subscription.interval = interval ?? subscription.interval
            if let next = JobApplicationStore.date(field("next")) ?? JobApplicationStore.date(field("date")) { subscription.next = next }
            if let cancel = JobApplicationStore.date(field("cancel_by")) { subscription.cancelBy = cancel }
            if let category = FinanceCategory.guess(field("category")) { subscription.category = category }
            else if subscription.category == .other { subscription.category = FinanceCategory.fromText(name) }
            if field("income") == "yes" || subscription.category.isIncome { subscription.kind = .income }
            if let active = field("active") { subscription.active = !["no", "nein", "false", "off", "cancelled", "gekündigt"].contains(active.lowercased()) }
            subscription.currency = field("currency", 3).map(Self.currencyCode) ?? subscription.currency
            if let website = field("website") { subscription.website = website }
            if let note = field("note", 1000) { subscription.note = note }
            save(subscription)
            return .success("subscription " + subscription.name + " " + Money.text(subscription.amount, subscription.currency) + " " + subscription.interval.rawValue)
        }

        // A booking, from a receipt or on its own.
        var entry: FinanceEntry?
        if let documentID, let linked = document(documentID)?.entry { entry = entries.first { $0.id == linked } }
        if entry == nil, let key = field("key", 120) { entry = entries.first { $0.key == key } }
        if entry == nil, documentID != nil, let amount = Money.cents(field("amount")),
           let index = Self.bankMatch(in: entries, amount: abs(amount), kind: kindText == "income" ? .income : .expense,
                                      date: JobApplicationStore.date(field("date")) ?? now) { entry = entries[index] }
        let fromBank = (entry?.key ?? "").hasPrefix("bank-")
        if field("delete") == "yes" {
            guard let entry else { return .failure(.missing("key or document of an existing booking")) }
            removeEntry(entry.id)
            return .success("removed " + entry.title)
        }
        let amount = Money.cents(field("amount"))
        guard let title = field("title", 120) ?? entry?.title else {
            if let documentID { unreadable(documentID, remark: field("remark", 300)) }
            return .failure(.missing("title"))
        }
        guard let amount = amount ?? entry?.amount else {
            if let documentID { unreadable(documentID, remark: field("remark", 300)) }
            return .failure(.missing("amount"))
        }
        var booking = entry ?? FinanceEntry(title: title, amount: amount, date: now)
        booking.title = title
        if !fromBank { booking.amount = abs(amount) }
        if kindText == "income" || kindText == "einnahme" { booking.kind = .income }
        else if kindText == "expense" || kindText == "ausgabe" { booking.kind = .expense }
        else if amount < 0 { booking.kind = .expense }
        if !fromBank, let date = JobApplicationStore.date(field("date")) { booking.date = date }
        if let category = FinanceCategory.guess(field("category")) { booking.category = category }
        else if entry == nil { booking.category = booking.kind == .income ? .otherIncome : FinanceCategory.fromText(title) }
        if booking.kind == .income, !booking.category.isIncome { booking.category = .otherIncome }
        if booking.kind == .expense, booking.category.isIncome { booking.category = .other }
        booking.currency = field("currency", 3).map(Self.currencyCode) ?? booking.currency
        booking.key = booking.key ?? field("key", 120)
        if let number = field("invoice_number", 60) { booking.invoiceNumber = number }
        if let due = JobApplicationStore.date(field("due")) { booking.due = due }
        if let note = field("note", 1000) { booking.note = note }
        if !fromBank { booking.via = "Mochi" }
        if let documentID, document(documentID) != nil { booking.document = documentID }
        save(booking)

        if let interval { linkSubscription(booking.id, interval: interval, cancelBy: JobApplicationStore.date(field("cancel_by"))) }

        if let documentID, let index = documents.firstIndex(where: { $0.id == documentID }) {
            documents[index].entry = booking.id
            let unsure = field("confidence")?.lowercased() == "low"
            documents[index].status = unsure ? .review : .done
            documents[index].remark = field("remark", 300)
            persist()
            rename(documentID)
            cleanIncoming(documentID)
        }
        return .success(booking.kind.rawValue + " " + booking.title + " " + Money.text(booking.amount, booking.currency))
    }

    private func unreadable(_ id: UUID, remark: String?) {
        guard let index = documents.firstIndex(where: { $0.id == id }) else { return }
        documents[index].status = documents[index].entry == nil ? .failed : .review
        documents[index].remark = remark
        persist()
        cleanIncoming(id)
    }

    /// A booking that repeats becomes (or updates) a subscription of the same name.
    func linkSubscription(_ entryID: UUID, interval: FinanceSubscription.Interval, cancelBy: Date? = nil) {
        guard let index = entries.firstIndex(where: { $0.id == entryID }) else { return }
        let entry = entries[index]
        let name = entry.title
        var subscription = subscriptions.first { $0.id == entry.subscription }
            ?? subscriptions.first { $0.name.lowercased() == name.lowercased() || name.lowercased().hasPrefix($0.name.lowercased() + " ") }
            ?? FinanceSubscription(name: name, amount: entry.amount, interval: interval, next: interval.step(entry.date), category: entry.category, kind: entry.kind)
        subscription.amount = entry.amount
        subscription.interval = interval
        subscription.currency = entry.currency
        let next = interval.step(entry.date)
        if next > subscription.next || subscription.since == nil { subscription.next = next }
        subscription.since = min(subscription.since ?? entry.date, entry.date)
        if let cancelBy { subscription.cancelBy = cancelBy }
        save(subscription)
        entries[index].subscription = subscription.id
        persist()
    }

    /// Gives the stored file a name that says what it is: "2026-11-03 Telekom 39,95 €.pdf".
    func rename(_ id: UUID) {
        guard let index = documents.firstIndex(where: { $0.id == id }), let entry = document(id)?.entry.flatMap({ e in entries.first { $0.id == e } }) else { return }
        let fm = FileManager.default
        let old = fileURL(documents[index])
        let year = String(Calendar.current.component(.year, from: entry.date))
        let day = entry.date.local()
        let cleanTitle = entry.title.components(separatedBy: CharacterSet(charactersIn: "/\\:?*\"<>|\n")).joined(separator: " ").prefix(60)
        let amount = Money.text(entry.amount, entry.currency).replacingOccurrences(of: "\u{00A0}", with: " ")
        let base = "\(day) \(cleanTitle) \(amount)"
        let folder = filesFolder.appendingPathComponent(year, isDirectory: true)
        try? fm.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        var target = folder.appendingPathComponent(base).appendingPathExtension(old.pathExtension)
        var counter = 2
        while fm.fileExists(atPath: target.path), target != old {
            target = folder.appendingPathComponent("\(base) (\(counter))").appendingPathExtension(old.pathExtension)
            counter += 1
        }
        guard target != old, (try? fm.moveItem(at: old, to: target)) != nil else { return }
        documents[index].file = year + "/" + target.lastPathComponent
        persist()
    }

    private func cleanIncoming(_ id: UUID) {
        guard let incoming = Self.incoming(projects()) else { return }
        for file in (try? FileManager.default.contentsOfDirectory(at: incoming, includingPropertiesForKeys: nil)) ?? []
        where file.deletingPathExtension().lastPathComponent == id.uuidString {
            try? FileManager.default.removeItem(at: file)
        }
    }

    /// Receipts that wait for Mochi and have their file in the incoming folder; Mochi is asked again for them.
    var waitingForMochi: Bool {
        guard let incoming = Self.incoming(projects()) else { return false }
        return reading.contains { document in FileManager.default.fileExists(atPath: incoming.appendingPathComponent(document.id.uuidString).appendingPathExtension(fileURL(document).pathExtension).path) }
    }

    /// Sample data for the store's screenshots (test copies only).
    func loadSample(_ entries: [FinanceEntry], _ subscriptions: [FinanceSubscription], _ documents: [FinanceDocument]) {
        self.entries = entries; self.subscriptions = subscriptions; self.documents = documents
        persist()
    }
}
