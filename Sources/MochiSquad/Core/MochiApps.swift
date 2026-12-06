import AppKit
import Foundation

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
    /// What kind of app it is, for the store ("Office", "Sales").
    var category: SkillListing.Words = .init(en: "Office", de: "Büro")
    /// Announced, not yet ready: shown in the store without a button.
    var soon = false

    static func == (a: Self, b: Self) -> Bool { a.id == b.id }

    static let applications = MochiAppListing(
        id: JobApplicationStore.appID,
        symbol: "paperplane",
        colors: ("2A6BFF", "7A5CFF"),
        name: .init(en: "Job applications", de: "Bewerbungen"),
        tagline: .init(en: "Every application in one place: who, when, which job, and who replied.",
                       de: "Jede Bewerbung an einem Ort: wer, wann, welche Stelle, und wer geantwortet hat."),
        description: .init(
            en: "Mochi keeps track of your job applications: company, job posting, contact, the CV version that went out and every reply. A dashboard shows what is happening this week, a board shows where each application stands. Mochi can also send applications for you on a schedule you set: how often, from when to when, and how many a day. Nothing is sent before you switch the plan on.",
            de: "Mochi behält deine Bewerbungen im Blick: Firma, Stellenanzeige, Ansprechpartner, welche Lebenslauf-Version rausging und jede Antwort. Ein Dashboard zeigt, was diese Woche passiert, eine Pinnwand zeigt, wo jede Bewerbung steht. Mochi kann auch für dich Bewerbungen verschicken, nach deinem Plan: wie oft, von wann bis wann und wie viele am Tag. Gesendet wird erst, wenn du den Plan einschaltest."),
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
        - `applications_plan`: change the sending plan when the user asks ("every 30 minutes from 6 to 20", "pause", "at most 20 a day"). Say in one sentence what changed.

        Helpers and routines without these tools write one JSON file per application into `.mochi/apps/applications/inbox/`
        in the project folder, with the same fields as `applications_record`; Mochi picks it up.

        ## Stages

        draft, sent, received (receipt confirmed / under review), talking (invitation, interview), offer, rejected, bounced, withdrawn.

        ## Sending

        When the plan sends an application: find one fitting job posting from the brief, check it is real and still open,
        write a specific application in the user's voice with the CV version named in Mochi Memory, send it through the user's
        connected mail, then record it. Never invent experience, never send twice to the same company in 30 days, never pay
        for anything, and stop and tell the user when something is unclear.
        """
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
        category: .init(en: "Finance", de: "Finanzen")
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
    static let all: [MochiAppListing] = [.finance, .applications]
    /// Everything the store shows, the announced ones last.
    static let shelf: [MochiAppListing] = [.finance, .applications]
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

    init(file: URL = AppPaths.file("apps.json"), hiddenFile: URL = AppPaths.file("apps-hidden.json")) {
        self.file = file
        self.hiddenFile = hiddenFile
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

    /// Installs the app: it appears in the rail and Mochi learns its skill.
    func install(_ listing: MochiAppListing, skills: SkillStore) -> Bool {
        let fm = FileManager.default
        let scratch = fm.temporaryDirectory.appendingPathComponent("mochi-app-" + UUID().uuidString, isDirectory: true)
        defer { try? fm.removeItem(at: scratch) }
        do {
            try fm.createDirectory(at: scratch, withIntermediateDirectories: true)
            try Data(listing.skill.utf8).write(to: scratch.appendingPathComponent("SKILL.md"), options: .atomic)
            _ = try skills.learn(from: scratch, market: "app-" + listing.id, version: 1)
        } catch {
            return false
        }
        if !installed.contains(listing.id) { installed.append(listing.id) }
        try? JSONFile.save(installed, to: file)
        setPinned(listing.id, true)
        return true
    }

    func uninstall(_ id: String) {
        installed.removeAll { $0 == id }
        try? JSONFile.save(installed, to: file)
    }
}
