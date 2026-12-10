import AppKit
import Foundation
import os

/// Mochi apps: things Mochi can do that come with a page of their own (a dashboard, a board, a list), not only a skill.
/// An app is data plus views plus a skill: the app's data lies in the app data on this Mac, Mochi draws the views
/// itself, and the skill tells Mochi how to fill and use it. Apps bring no code of their own; that keeps the door
/// shut when others publish apps later. For now only apps that ship with Mochi exist.
struct MochiAppListing: Identifiable, Equatable {
    let id: String
    let symbol: String
    let colors: (String, String)
    let name: SkillListing.Words
    let tagline: SkillListing.Words
    let description: SkillListing.Words
    let features: [SkillListing.Outcome]
    /// The skill Mochi learns with the app (written into the skill library on install).
    let skill: String
    /// The version of `skill`. Raise it whenever the skill text changes: at launch, installed apps whose skill is older
    /// learn the new text, unless the user changed theirs. (Installs from before this field learned version 1.)
    var skillVersion = 2
    /// What kind of app it is, for the store ("Office", "Sales").
    var category: SkillListing.Words = .init(en: "Office", de: "Büro")
    /// Announced, not yet ready: shown in the store without a button.
    var soon = false
    /// How the app treats data, for the privacy label of its store page.
    var privacy: [SkillListing.Words] = []
    /// The privacy label's headline: where the app keeps data and who gets any of it. Only true statements.
    var privacyHeadline: SkillListing.Words = .init(en: "Stored on your Mac", de: "Gespeichert auf deinem Mac")
    /// What the app sends on the user's behalf, for the store page's details; nil when it sends nothing itself.
    var sends: SkillListing.Words?

    static func == (a: Self, b: Self) -> Bool { a.id == b.id }

    static let applications = MochiAppListing(
        id: JobApplicationStore.appID,
        symbol: "paperplane",
        colors: ("2A6BFF", "7A5CFF"),
        name: .init(en: "Job applications", de: "Bewerbungen"),
        tagline: .init(en: "Every application in one place: who, when, which job, and who replied.",
                       de: "Jede Bewerbung an einem Ort: wer, wann, welche Stelle, und wer geantwortet hat."),
        description: .init(
            en: "Mochi keeps track of your job applications: company, job posting, contact, the CV version that went out and every reply. A dashboard shows what is happening this week, a board shows where each application stands. Mochi can also send applications for you on a schedule you set: how often, from when to when, and how many a day (at most 30). Nothing is sent before you switch the sending plan on with a click on your Mac.",
            de: "Mochi behält deine Bewerbungen im Blick: Firma, Stellenanzeige, Ansprechpartner, welche Lebenslauf-Version rausging und jede Antwort. Ein Dashboard zeigt, was diese Woche passiert, eine Pinnwand zeigt, wo jede Bewerbung steht. Mochi kann auch für dich Bewerbungen verschicken, nach deinem Plan: wie oft, von wann bis wann und wie viele am Tag (höchstens 30). Gesendet wird erst, wenn du den Versandplan mit einem Klick auf deinem Mac einschaltest."),
        features: [
            .init(symbol: "chart.bar.xaxis", title: .init(en: "Dashboard", de: "Dashboard"),
                  text: .init(en: "Sent this week, reply rate, talks, what needs a follow-up.", de: "Gesendet diese Woche, Antwortquote, Gespräche, was nachgefasst werden muss.")),
            .init(symbol: "rectangle.split.3x1", title: .init(en: "Pipeline", de: "Pipeline"),
                  text: .init(en: "Sent, confirmed, talking, offer: drag a card on.", de: "Gesendet, bestätigt, im Gespräch, Angebot: Karte einfach weiterziehen.")),
            .init(symbol: "clock.badge.checkmark", title: .init(en: "Sending plan", de: "Versandplan"),
                  text: .init(en: "Every 20 minutes from 5 to 21, Mon–Fri, at most 30 a day. Or just tell Mochi.", de: "Alle 20 Minuten von 5 bis 21 Uhr, Mo–Fr, höchstens 30 am Tag. Oder sag es Mochi einfach.")),
            .init(symbol: "tablecells", title: .init(en: "Import", de: "Import"),
                  text: .init(en: "Brings in the spreadsheet you kept so far, without doubles.", de: "Übernimmt deine bisherige Tabelle, ohne Doppelte.")),
        ],
        skill: """
        ---
        name: Job applications
        description: Track and send job applications with the Mochi app "Job applications". Use it whenever the user talks about applications, job postings, replies from employers or the sending plan.
        ---

        # Job applications

        The user installed the Mochi app "Job applications". It keeps every application with company, role, posting link,
        contact, channel, stage, dates, the CV and cover letter version and every reply. The user sees it as a page in Mochi.

        ## Tools

        - `applications_overview`: numbers, the sending plan and the latest applications. Read it before you answer questions about applications.
        - `applications_record`: add or update one application after it was sent, or when a reply came in. Give `key` (the Gmail message id or another stable id) so it is never doubled.
        - `applications_plan`: change the sending plan when the user asks ("every 30 minutes from 6 to 20", "pause", "at most 20 a day"; never more than 30 a day). Pausing applies at once. Switching sending on, or sending more, only shows the user a card: they confirm it with a click in the app on their Mac. Say in one sentence what changed, or that they have to confirm it there.

        Helpers and routines without these tools write one JSON file per application into `.mochi/apps/applications/inbox/`
        in the project folder, with the same fields as `applications_record`; Mochi picks it up.

        ## Stages

        draft, sent, received (receipt confirmed / under review), talking (invitation, interview), offer, rejected, bounced, withdrawn.

        ## Sending

        When the plan sends an application: first read `.mochi/apps/applications/applied.json` (every company and job
        applied to so far, rejections included, and how many went out today), find one fitting job posting from the brief,
        check it is real and still open, write a specific application in the user's voice with the CV version named in Mochi
        Memory, send it through the user's connected mail, then record it. Never invent experience, never apply to the same
        company and role twice, never send more than the daily limit, never pay for anything, and stop and tell the user when
        something is unclear.
        """,
        privacy: [.init(en: "Your list of applications is stored on this Mac", de: "Deine Liste der Bewerbungen liegt auf diesem Mac"),
                  .init(en: "Mochi works on it with your own Claude or ChatGPT plan", de: "Mochi arbeitet damit über dein eigenes Claude- oder ChatGPT-Abo"),
                  .init(en: "Mail is read and sent only through services you connected", de: "Mails nur über Dienste, die du verbunden hast"),
                  .init(en: "Nothing is sent before you switch the sending plan on with a click on your Mac", de: "Gesendet wird erst, wenn du den Versandplan mit einem Klick auf deinem Mac einschaltest"),
                  .init(en: "No Mochi server, no tracking", de: "Kein Mochi-Server, kein Tracking")],
        privacyHeadline: .init(en: "Stored on your Mac. Sent only to your Claude or ChatGPT plan, your mail service and the employers you apply to.",
                               de: "Gespeichert auf deinem Mac. Geht nur an dein Claude- oder ChatGPT-Abo, deinen Mail-Dienst und die Firmen, bei denen du dich bewirbst."),
        sends: .init(en: "only once you switch on the sending plan", de: "erst, wenn du den Versandplan einschaltest")
    )

    static let shopping = MochiAppListing(
        id: ShoppingStore.appID,
        symbol: "bag",
        colors: ("FF8A3D", "FF5E7A"),
        name: .init(en: "Shopping", de: "Shopping"),
        tagline: .init(en: "Mochi finds it, compares the real final price and tells you when it gets cheaper.",
                       de: "Mochi findet es, vergleicht den echten Endpreis und sagt dir, wenn es günstiger wird."),
        description: .init(
            en: "Tell Mochi what you need. It asks at most two questions, searches price comparison sites and the merchants themselves, opens the merchant's page and checks the real price with shipping. Coupons it finds are tried where it can, and you see whether one really worked. You get three options, the best first, each with price, delivery and one sentence why. Keep products on your watchlist with their price history, set a target price, and Mochi checks for you and speaks up once it is reached. No affiliate links, no paid placements: Mochi earns nothing on what you buy. And Mochi is told never to buy: you buy at the merchant yourself.",
            de: "Sag Mochi, was du brauchst. Er fragt höchstens zweimal nach, sucht bei Preisvergleichern und direkt bei den Händlern, öffnet die Händlerseite und prüft den echten Endpreis mit Versand. Gefundene Gutscheine probiert er aus, wo es geht, und du siehst, ob einer wirklich funktioniert hat. Du bekommst drei Optionen, die beste zuerst, jeweils mit Preis, Lieferzeit und einem Satz, warum. Produkte merkst du dir mit Preisverlauf, legst einen Wunschpreis fest, und Mochi prüft für dich und meldet sich, sobald er erreicht ist. Keine Affiliate-Links, keine bezahlten Plätze: Mochi verdient nichts an deinem Einkauf. Und Mochi ist angewiesen, nie zu kaufen: Du kaufst selbst beim Händler."),
        features: [
            .init(symbol: "magnifyingglass", title: .init(en: "Search", de: "Suche"),
                  text: .init(en: "Comparison sites and merchants, at most two questions to you.", de: "Preisvergleicher und Händler, höchstens zwei Rückfragen an dich.")),
            .init(symbol: "eurosign", title: .init(en: "Real final price", de: "Echter Endpreis"),
                  text: .init(en: "Checked on the merchant's page, shipping included.", de: "Auf der Händlerseite geprüft, mit Versand.")),
            .init(symbol: "ticket", title: .init(en: "Coupons", de: "Gutscheine"),
                  text: .init(en: "Tried where possible; you see which ones really worked.", de: "Ausprobiert, wo es geht; du siehst, welche wirklich funktionieren.")),
            .init(symbol: "chart.line.downtrend.xyaxis", title: .init(en: "Watchlist", de: "Merkliste"),
                  text: .init(en: "Price history, the lowest price, and how it moved.", de: "Preisverlauf, Tiefstpreis und wie er sich bewegt hat.")),
            .init(symbol: "bell.badge", title: .init(en: "Price alerts", de: "Preisalarm"),
                  text: .init(en: "Mochi checks every few hours and tells you when your price is reached.", de: "Mochi prüft alle paar Stunden und meldet sich bei deinem Wunschpreis.")),
            .init(symbol: "hand.raised", title: .init(en: "You buy", de: "Du kaufst"),
                  text: .init(en: "Mochi is told never to order or enter payment details; you buy at the merchant yourself.", de: "Mochi ist angewiesen, nie zu bestellen oder Zahlungsdaten einzugeben; du kaufst selbst beim Händler.")),
        ],
        skill: """
        ---
        name: Shopping
        description: Find, compare and watch things to buy with the Mochi app "Shopping". Use it whenever the user wants to buy something, asks for the best price, a coupon, a product comparison, or wants to be told when something gets cheaper or is back in stock.
        ---

        # Shopping

        The user installed the Mochi app "Shopping". It keeps the user's searches with their options, a watchlist with
        price history, and price alerts. The user sees it as a page in Mochi. You find and compare; the user buys.

        ## Rules

        - Never buy, order, reserve, sign up or enter payment, address or login details. Never put anything in a cart
          except to test a coupon, and empty it again. The user buys.
        - No affiliate or tracking links: link to the plain product page. Mochi earns nothing on what the user buys,
          and you favour no merchant.
        - Ask at most two questions, and only what really changes the result: what exactly (size, model, use),
          the budget, by when. Otherwise decide and say what you assumed.
        - Search price comparison sites (for Germany e.g. idealo, geizhals, billiger.de) and the merchants directly.
          Then open the merchant's own product page for every option and read the price there: comparison prices are
          often stale. Read the item price, not a saving, a monthly rate or a bundle; the product's structured data
          (schema.org offers) is the most reliable source. Add shipping. If the page shows no clear price, say so
          instead of guessing.
        - Prefer known, trustworthy merchants. Mention marketplace sellers, imports without EU warranty, and refurbished
          or used items plainly.
        - Coupons: look for codes for the merchant. Test a code only where it works without an account or payment
          (enter it in the cart, read the result, empty the cart). Set coupon_state to "works" or "failed" only after
          you really tried it; otherwise "untested". Never claim a saving you did not see.
        - Answer with three options, the best first, each with final price (shipping included), delivery time, merchant
          and one sentence why. Then save them with `shopping_save_search`.

        ## Tools

        - `shopping_overview`: the watchlist with prices and alerts, the price-check schedule and the latest searches.
          Read it before you answer questions about the user's shopping.
        - `shopping_save_search`: save a finished search with its options (best first). The user sees it in the app.
        - `shopping_watch`: put a product on the watchlist ("remember this"), update its price, set or clear a target
          price ("tell me below 200 €" = target_price 200), a back-in-stock alert, mark it bought or remove it. The
          link is the key: the same link updates the same entry.

        Helpers and routines without these tools write one JSON file into `.mochi/apps/shopping/inbox/` in the project
        folder: a watch entry with the fields of `shopping_watch` (link, title, price, shipping, in_stock, …), or
        `{"kind": "search", "query": …, "note": …, "offers": [ … ]}` for a search. Mochi picks them up.

        ## Price checks

        When the price-check routine runs: open each watched product's page, read price, shipping and availability,
        and record them. Tell the user only what matters: a target price reached, back in stock, or a big drop.
        """,
        category: .init(en: "Shopping", de: "Shopping"),
        privacy: [.init(en: "Your watchlist and searches are stored on this Mac", de: "Merkliste und Suchen liegen auf diesem Mac"),
                  .init(en: "Your Claude or ChatGPT plan searches the web and the shops for you", de: "Dein Claude- oder ChatGPT-Abo sucht für dich im Web und bei den Shops"),
                  .init(en: "No affiliate links, no tracking, no Mochi server", de: "Keine Affiliate-Links, kein Tracking, kein Mochi-Server"),
                  .init(en: "Mochi is told never to buy or enter payment details", de: "Mochi ist angewiesen, nie zu kaufen oder Zahlungsdaten einzugeben"),
                  .init(en: "Prices are checked only while the alerts are on", de: "Preise werden nur geprüft, solange die Alarme an sind")],
        privacyHeadline: .init(en: "Stored on your Mac. Sent only to your Claude or ChatGPT plan, which looks up shops and prices for you.",
                               de: "Gespeichert auf deinem Mac. Geht nur an dein Claude- oder ChatGPT-Abo, das für dich Shops und Preise nachschaut.")
    )

    static let finance = MochiAppListing(
        id: FinanceStore.appID,
        symbol: "eurosign.circle",
        colors: ("12B886", "0B7A75"),
        name: .init(en: "Finance", de: "Finanzen"),
        tagline: .init(en: "Income, spending and subscriptions at a glance. Drop a receipt, Mochi files it.",
                       de: "Einnahmen, Ausgaben und Abos auf einen Blick. Beleg reinziehen, Mochi sortiert ihn ein."),
        description: .init(
            en: "Mochi keeps your money in view: what came in, what went out, where it went and what is due next. Connect your bank read only (Revolut and most European banks, through Enable Banking with your own free key) or import a statement as CSV. Drop invoices and receipts onto the page: Mochi reads who, when and how much, sorts each into its category, spots subscriptions and names the file so you find it again. Charts show the month, the last year and where the money goes. Ask in the chat: “What did I spend on eating out in November?”",
            de: "Mochi behält dein Geld im Blick: was reinkam, was rausging, wohin es ging und was als Nächstes fällig ist. Verbinde deine Bank nur lesend (Revolut und die meisten europäischen Banken, über Enable Banking mit deinem eigenen kostenlosen Schlüssel) oder importiere einen Kontoauszug als CSV. Zieh Rechnungen und Belege auf die Seite: Mochi liest, von wem, wann und wie viel, sortiert jeden in seine Kategorie, erkennt Abos und benennt die Datei, damit du sie wiederfindest. Diagramme zeigen den Monat, das letzte Jahr und wohin das Geld fließt. Frag im Chat: „Was hab ich im November fürs Essengehen ausgegeben?“"),
        features: [
            .init(symbol: "chart.pie", title: .init(en: "Dashboard", de: "Dashboard"),
                  text: .init(en: "Income, spending, what is left and your fixed costs, month by month.", de: "Einnahmen, Ausgaben, was übrig bleibt und deine Fixkosten, Monat für Monat.")),
            .init(symbol: "doc.viewfinder", title: .init(en: "Receipts", de: "Belege"),
                  text: .init(en: "Drop a PDF or photo; Mochi reads it, files it and names it.", de: "PDF oder Foto reinziehen; Mochi liest, sortiert und benennt es.")),
            .init(symbol: "arrow.triangle.2.circlepath", title: .init(en: "Subscriptions", de: "Abos"),
                  text: .init(en: "Every subscription with its next payment and cancellation deadline.", de: "Jedes Abo mit nächster Zahlung und Kündigungsfrist.")),
            .init(symbol: "building.columns", title: .init(en: "Bank", de: "Bank"),
                  text: .init(en: "Read-only connection or a CSV statement, never counted twice.", de: "Nur lesende Verbindung oder CSV-Auszug, nie doppelt gezählt.")),
        ],
        skill: FinanceSkill.text,
        category: .init(en: "Finance", de: "Finanzen"),
        privacy: [.init(en: "Bookings and receipts are stored on this Mac", de: "Buchungen und Belege liegen auf diesem Mac"),
                  .init(en: "Bank access is read only; it can never pay", de: "Bankzugriff nur lesend, zahlen kann er nie"),
                  .init(en: "Your bank key stays in the macOS keychain", de: "Dein Bankschlüssel bleibt im macOS-Schlüsselbund"),
                  .init(en: "Receipts are read by your own Claude or ChatGPT plan, or on the Mac only if you choose", de: "Belege liest dein eigenes Claude- oder ChatGPT-Abo, oder nur auf dem Mac, wenn du willst"),
                  .init(en: "When you ask about your money, Mochi's plan sees the bookings it needs to answer", de: "Fragst du nach deinem Geld, sieht Mochis Abo die Buchungen, die es für die Antwort braucht"),
                  .init(en: "No Mochi server, no tracking", de: "Kein Mochi-Server, kein Tracking")],
        privacyHeadline: .init(en: "Stored on your Mac. Sent only to your Claude or ChatGPT plan (to read receipts and answer you), and to your bank through Enable Banking if you connect it (read only).",
                               de: "Gespeichert auf deinem Mac. Geht nur an dein Claude- oder ChatGPT-Abo (um Belege zu lesen und dir zu antworten) und, wenn du sie verbindest, über Enable Banking an deine Bank (nur lesend).")
    )

    static let clients = MochiAppListing(
        id: "clients", symbol: "person.2.fill", colors: ("FF8A3D", "E8456B"),
        name: .init(en: "Clients", de: "Kunden"),
        tagline: .init(en: "Every client, every offer, every invoice and what was agreed.", de: "Jeder Kunde, jedes Angebot, jede Rechnung und was abgemacht war."),
        description: .init(en: "", de: ""), features: [], skill: "", category: .init(en: "Sales", de: "Vertrieb"), soon: true)

    static let projects = MochiAppListing(
        id: "projects", symbol: "rectangle.split.3x1.fill", colors: ("7A5CFF", "3D6BFF"),
        name: .init(en: "Projects", de: "Projekte"),
        tagline: .init(en: "A board for your work that Mochi keeps up to date.", de: "Ein Board für deine Arbeit, das Mochi selbst aktuell hält."),
        description: .init(en: "", de: ""), features: [], skill: "", category: .init(en: "Productivity", de: "Produktivität"), soon: true)

    /// Apps that can be installed now.
    static let all: [MochiAppListing] = [.shopping, .finance, .applications]
    /// Everything the store shows, the announced ones last.
    static let shelf: [MochiAppListing] = [.shopping, .finance, .applications]
    /// The newest app, shown large at the top of the store.
    static var featured: MochiAppListing { .shopping }
}

extension MochiAppListing {
    /// Pictures of the app for its store page (made with invented data): file in Marketplace/apps/<id>/ and a caption.
    var screenshots: [(file: String, caption: SkillListing.Words)] {
        if id == FinanceStore.appID {
            return [("1-uebersicht.jpg", .init(en: "Your money at a glance", de: "Dein Geld auf einen Blick")),
                    ("2-analyse.jpg", .init(en: "Where the money goes", de: "Wohin das Geld fließt")),
                    ("3-abos.jpg", .init(en: "Every subscription and its deadline", de: "Jedes Abo und seine Frist")),
                    ("4-belege.jpg", .init(en: "Receipts read and filed", de: "Belege gelesen und abgelegt"))]
        }
        if id == ShoppingStore.appID {
            return [("1-suche.jpg", .init(en: "Three options, the best first", de: "Drei Optionen, die beste zuerst")),
                    ("2-merkliste.jpg", .init(en: "Your watchlist with price history", de: "Deine Merkliste mit Preisverlauf")),
                    ("3-produkt.jpg", .init(en: "Every price, every merchant", de: "Jeder Preis, jeder Händler")),
                    ("4-alarme.jpg", .init(en: "Told when your price is reached", de: "Bescheid, wenn dein Preis erreicht ist"))]
        }
        guard id == "applications" else { return [] }
        return [("1-uebersicht.jpg", .init(en: "Everything at a glance", de: "Alles auf einen Blick")),
                ("2-pipeline.jpg", .init(en: "Every application on its way", de: "Jede Bewerbung auf ihrem Weg")),
                ("3-liste.jpg", .init(en: "The whole list, searchable", de: "Die ganze Liste, durchsuchbar")),
                ("4-versandplan.jpg", .init(en: "Sending on your schedule", de: "Versand nach deinem Plan"))]
    }

    /// The app's logo (icon.png in its folder), if it has one.
    var icon: NSImage? { picture("icon.png") }

    /// A picture from the app's folder in the bundle.
    func picture(_ file: String) -> NSImage? {
        SkillCatalog.packs.flatMap { NSImage(contentsOf: $0.appendingPathComponent("apps").appendingPathComponent(id).appendingPathComponent(file)) }
    }
}

/// Which apps are installed. The list lies in the app data; an app's own data stays when it is removed.
@MainActor final class MochiApps: ObservableObject {
    static let shared = MochiApps()

    @Published private(set) var installed: [String]
    /// Installed apps the user took out of the sidebar; they stay in "All apps".
    @Published private(set) var hidden: [String]
    private let file: URL
    private let hiddenFile: URL
    /// The folder with each app's own data folder (the stores keep theirs in AppPaths.folder("apps")).
    let dataRoot: URL

    init(file: URL = AppPaths.file("apps.json"), hiddenFile: URL = AppPaths.file("apps-hidden.json"),
         dataRoot: URL = AppPaths.support.appendingPathComponent("apps", isDirectory: true)) {
        self.file = file
        self.hiddenFile = hiddenFile
        self.dataRoot = dataRoot
        installed = (JSONFile.load([String].self, from: file) ?? []).filter { id in MochiAppListing.all.contains { $0.id == id } }
        hidden = JSONFile.load([String].self, from: hiddenFile) ?? []
    }

    /// The apps shown in the sidebar.
    var pinned: [MochiAppListing] { apps.filter { !hidden.contains($0.id) } }
    func isPinned(_ id: String) -> Bool { !hidden.contains(id) }

    func setPinned(_ id: String, _ on: Bool) {
        hidden.removeAll { $0 == id }
        if !on { hidden.append(id) }
        try? JSONFile.save(hidden, to: hiddenFile)
    }

    var apps: [MochiAppListing] { installed.compactMap { id in MochiAppListing.all.first { $0.id == id } } }
    func isInstalled(_ id: String) -> Bool { installed.contains(id) }

    /// The market id of an app's skill in the skill library.
    nonisolated static func skillID(_ id: String) -> String { "app-" + id }

    /// Where an app keeps the user's data (its lists, bookings, receipts). Removing the app keeps it unless asked.
    func dataFolder(_ id: String) -> URL { dataRoot.appendingPathComponent(id, isDirectory: true) }

    /// Installs the app: it appears in the rail and Mochi learns its skill.
    func install(_ listing: MochiAppListing, skills: SkillStore) -> Bool {
        guard Self.learnSkill(listing, skills: skills) else { return false }
        if !installed.contains(listing.id) { installed.append(listing.id) }
        try? JSONFile.save(installed, to: file)
        setPinned(listing.id, true)
        return true
    }

    private static func learnSkill(_ listing: MochiAppListing, skills: SkillStore) -> Bool {
        let fm = FileManager.default
        let scratch = fm.temporaryDirectory.appendingPathComponent("mochi-app-" + UUID().uuidString, isDirectory: true)
        defer { try? fm.removeItem(at: scratch) }
        do {
            try fm.createDirectory(at: scratch, withIntermediateDirectories: true)
            try Data(listing.skill.utf8).write(to: scratch.appendingPathComponent("SKILL.md"), options: .atomic)
            _ = try skills.learn(from: scratch, market: skillID(listing.id), version: listing.skillVersion)
            return true
        } catch {
            return false
        }
    }

    private static let log = Logger(subsystem: "dev.mochisquad.app", category: "apps")

    /// At launch: every installed app gets the skill this version of Mochi ships with. A missing skill is learned again
    /// (without it Mochi has no instructions for the app); an older one is replaced, unless the user changed the
    /// installed text: then theirs stays and the skipped update is logged.
    func updateSkills(_ skills: SkillStore) {
        for listing in apps {
            guard let skill = skills.skills.first(where: { $0.market == Self.skillID(listing.id) }) else {
                _ = Self.learnSkill(listing, skills: skills)
                continue
            }
            guard (skill.marketVersion ?? 0) < listing.skillVersion else { continue }
            if skills.changedSinceLearned(skill) {
                Self.log.notice("Kept the user's changed skill of the app \(listing.id, privacy: .public); version \(listing.skillVersion) not applied")
                continue
            }
            _ = Self.learnSkill(listing, skills: skills)
        }
    }

    /// Removes the app: it leaves the sidebar, its tools stop answering (they check `isInstalled`) and Mochi forgets its
    /// skill. Its routines go when the app's plans are followed again (AppState.removeApp does both). The user's data
    /// stays in `dataFolder` unless `deleteData`: then that folder goes to the Trash (`trash`), so it can still be
    /// brought back. False only when the data could not be moved.
    @discardableResult
    func uninstall(_ id: String, skills: SkillStore, deleteData: Bool = false,
                   trash: (URL) throws -> Void = { try FileManager.default.trashItem(at: $0, resultingItemURL: nil) }) -> Bool {
        installed.removeAll { $0 == id }
        try? JSONFile.save(installed, to: file)
        hidden.removeAll { $0 == id }
        try? JSONFile.save(hidden, to: hiddenFile)
        for skill in skills.skills where skill.market == Self.skillID(id) { skills.remove(skill) }
        let folder = dataFolder(id)
        guard deleteData, FileManager.default.fileExists(atPath: folder.path) else { return true }
        do { try trash(folder); return true } catch { return false }
    }
}
