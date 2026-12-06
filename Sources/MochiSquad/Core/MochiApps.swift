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

    static func == (a: Self, b: Self) -> Bool { a.id == b.id }

    static let applications = MochiAppListing(
        id: JobApplicationStore.appID,
        symbol: "briefcase.fill",
        colors: ("2A6BFF", "00BA69"),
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

    static let all: [MochiAppListing] = [.applications]
}

/// Which apps are installed. The list lies in the app data; an app's own data stays when it is removed.
@MainActor final class MochiApps: ObservableObject {
    static let shared = MochiApps()

    @Published private(set) var installed: [String]
    private let file: URL

    init(file: URL = AppPaths.file("apps.json")) {
        self.file = file
        installed = (JSONFile.load([String].self, from: file) ?? []).filter { id in MochiAppListing.all.contains { $0.id == id } }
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
        return true
    }

    func uninstall(_ id: String) {
        installed.removeAll { $0 == id }
        try? JSONFile.save(installed, to: file)
    }
}
