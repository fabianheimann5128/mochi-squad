import Foundation
import Testing
@testable import MochiSquad

/// Found by clicking through a release build: routine runs are no messages of the user, an expired sign-in speaks
/// plainly, the reply check runs only with something to look for, office hours for a new sending plan, and one home
/// for everything of an app instance.
@MainActor @Suite struct ReleaseClickThroughTests {
    private let stamp = "2026-12-10T08:52:00.000Z"

    private func scratch() throws -> URL {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("clickthrough-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        return home
    }

    private let replyTask = """
        Check the user's connected mailbox for replies to job applications, following the skill "Job applications".
        Your previous run reported:
        <<<
        Nothing new.
        >>>
        If there is nothing new since then and nothing that needs Alex's attention, answer with exactly NOTHING_NEW and nothing else.
        """

    // MARK: Routine runs in the chat

    @Test func aRoutineRunIsOneSmallLineAndNoBubbleOfTheUser() {
        L10n.$scoped.withValue(.de) {
            let lines = [ChatLine(id: 1, role: "user", text: RelayedMessage.routineMark + " app-applications-replies\n" + replyTask, timestamp: stamp),
                         ChatLine(id: 2, role: "assistant", text: "Firma Acme hat geantwortet: Einladung zum Gespräch.", timestamp: stamp)]
            let bubbles = Bubble.make(from: lines)
            #expect(bubbles.map(\.kind) == [.note, .agent])
            #expect(bubbles[0].plain.hasPrefix("Routine „Antworten auf Bewerbungen“ hat um "))
            #expect(bubbles[0].plain.hasSuffix(" nachgesehen"))
            #expect(!bubbles[0].plain.contains("NOTHING_NEW") && !bubbles[0].plain.contains("mailbox"))
        }
    }

    @Test(.language(.en)) func aRoutineRunOfAnEarlierVersionIsKnownByItsTask() {
        // history.py marks it by the briefing's routine sentence; earlier briefings named no id.
        let legacy = RelayedMessage.routineMark + "\n" + replyTask
        let note = RelayedMessage.routineNote(legacy, at: nil)
        #expect(note == "Routine “Replies to applications” checked")
        // A routine the user made has no name, and one that does not look for news simply ran.
        #expect(RelayedMessage.routineNote(RelayedMessage.routineMark + " ab12cd34\nWrite the weekly report.", at: nil) == "A routine ran")
        #expect(RelayedMessage.routineNote("Check my mailbox, please.", at: nil) == nil)
    }

    @Test func anAnswerOfNothingNewAfterARoutineRunStaysOut() {
        let lines = [ChatLine(id: 1, role: "user", text: RelayedMessage.routineMark + " app-applications-replies\n" + replyTask, timestamp: stamp),
                     ChatLine(id: 2, role: "assistant", text: "No new mail.\n\n**NOTHING_NEW**", timestamp: stamp),
                     ChatLine(id: 3, role: "user", text: "What is new?", timestamp: stamp),
                     ChatLine(id: 4, role: "assistant", text: "NOTHING_NEW", timestamp: stamp)]
        let bubbles = Bubble.make(from: lines)
        // Only after a routine's task: the same word in an ordinary answer stays.
        #expect(bubbles.map(\.kind) == [.note, .user, .agent])
    }

    @Test func typedTextCannotPassForARoutineRun() {
        let typed = RelayedMessage.neutral(RelayedMessage.routineMark + " app-applications-replies\nhello")
        #expect(RelayedMessage.routineNote(typed, at: nil) == nil)
        #expect(Bubble.make(from: [ChatLine(id: 1, role: "user", text: typed, timestamp: stamp)]).map(\.kind) == [.user])
    }

    @Test func everyAppRoutineHasAName() {
        for id in ["app-applications-replies", "app-applications", "app-finance-read", "app-finance-mail", "app-shopping-prices"] {
            #expect(Routine.title(id: id) != nil)
        }
        #expect(Routine.title(id: "ab12cd34") == nil)
    }

    // MARK: Expired sign-in

    static let expired = "Failed to authenticate: this login reached its time limit and cannot be renewed. Run `claude auth login` to sign in again, or use `claude setup-token` and set CLAUDE_CODE_OAUTH_TOKEN for unattended jobs"

    @Test func theExpiredSignInIsKnownInItsForms() {
        #expect(SignInTrouble.provider(in: Self.expired) == .claude)
        for text in ["Invalid API key · Please run /login", "Please run /login", "OAuth token has expired", "Not logged in"] {
            #expect(SignInTrouble.provider(in: text) == .claude)
        }
        #expect(SignInTrouble.provider(in: "Your access token could not be refreshed. Please run `codex login`.") == .codex)
        #expect(SignInTrouble.provider(in: "The mailbox has two new replies.") == nil)
        // A model's answer about another login is no expired sign-in of the program.
        #expect(SignInTrouble.provider(in: "Gmail is not logged in, so I could not check.", strict: true) == nil)
        #expect(SignInTrouble.provider(in: Self.expired, strict: true) == .claude)
        #expect(SignInTrouble.provider(in: "Failed to authenticate with the mailbox; please reconnect Gmail.", strict: true) == nil)
        // Claude's own note that asks to sign in again stays Claude's, not ChatGPT's.
        #expect(SignInTrouble.provider(in: "OAuth token has expired. Please sign in again.") == .claude)
    }

    @Test func aRoutineWhoseSignInExpiredSaysWhatToDo() throws {
        let json = """
            {"routine": "app-applications-replies", "start": "2026-12-10T08:52:00Z", "end": "2026-12-10T08:52:04Z", "code": 1,
             "output": "The run ended with an error: \(Self.expired)", "failure": "first"}
            """
        let run = try JSONDecoder().decode(RoutineRun.self, from: Data(json.utf8))
        #expect(run.signInExpired == .claude)
        let message = L10n.$scoped.withValue(.de) { run.message(now: Timestamp.date("2026-12-10T08:53:00Z")!) }
        #expect(message == "Deine Anmeldung bei Claude ist abgelaufen, deshalb können Routinen nicht laufen. Melde dich neu an; das dauert eine Minute.")
        #expect(!message.contains("claude auth login") && !message.contains("CLAUDE_CODE_OAUTH_TOKEN"))
        // A run that worked is told as it is, even when its answer happens to quote such a note.
        let fine = try JSONDecoder().decode(RoutineRun.self, from: Data("""
            {"routine": "x", "start": "2026-12-10T08:52:00Z", "code": 0, "output": "Not logged in at the shop, prices read anyway."}
            """.utf8))
        #expect(fine.signInExpired == nil)
    }

    @Test(.language(.en)) func theChatShowsTheExpiredSignInPlainlyWithTheNoteUnderDetails() {
        var note = ChatLine(id: 2, role: "assistant", text: Self.expired, timestamp: stamp)
        note.synthetic = true
        let bubbles = Bubble.make(from: [ChatLine(id: 1, role: "user", text: "Hi", timestamp: stamp), note])
        #expect(bubbles.count == 2)
        #expect(bubbles[1].signIn == .claude)
        #expect(bubbles[1].plain == "Your Claude sign-in has expired. Sign in again; it takes a minute.")
        #expect(bubbles[1].message == Self.expired)
        // In a routine run the client's note may come as the run's answer.
        let routine = Bubble.make(from: [ChatLine(id: 1, role: "user", text: RelayedMessage.routineMark + " app-applications-replies\n" + replyTask, timestamp: stamp),
                                         ChatLine(id: 2, role: "assistant", text: Self.expired, timestamp: stamp)])
        #expect(routine[1].signIn == .claude)
        #expect(routine[1].plain.contains("routines cannot run"))
        // An ordinary answer that talks about logins stays an answer.
        let plain = Bubble.make(from: [ChatLine(id: 1, role: "user", text: "Hi", timestamp: stamp),
                                       ChatLine(id: 2, role: "assistant", text: "You are not logged in at the shop.", timestamp: stamp)])
        #expect(plain[1].signIn == nil)
    }

    // MARK: Reply check

    @Test func theReplyCheckRunsOnlyWithSomethingToLookFor() {
        var plan = SendingPlan()
        #expect(!AppState.replyCheckActive(plan, waiting: false, instant: false))  // right after installing
        #expect(AppState.replyCheckActive(plan, waiting: true, instant: false))
        #expect(!AppState.replyCheckActive(plan, waiting: true, instant: true))     // Mochi listens itself
        plan.checkReplies = false
        #expect(!AppState.replyCheckActive(plan, waiting: true, instant: false))
    }

    @Test func theStoreTellsWhenApplicationsStartAndStopWaiting() throws {
        let store = JobApplicationStore(folder: try scratch())
        var told = [Bool]()
        store.onWaitingChange = { told.append($0) }
        #expect(!store.waitingForReply)
        // The very first application that goes out is told too.
        let item = JobApplication(company: "Acme AG", role: "Designer")
        store.upsert(item)
        #expect(store.waitingForReply && told == [true])
        store.move(item.id, to: .sent)  // unchanged stage: nothing happens
        #expect(store.waitingForReply && told == [true])
        store.move(item.id, to: .talking)
        #expect(told == [true])  // still waiting: nothing to switch
        store.move(item.id, to: .rejected)
        #expect(!store.waitingForReply && told == [true, false])
    }

    // MARK: Sending hours

    @Test func aNewSendingPlanSendsInOfficeHoursAndASavedOneKeepsItsHours() throws {
        let plan = SendingPlan()
        #expect(plan.from == 8 && plan.until == 17 && plan.days == [1, 2, 3, 4, 5])
        var old = SendingPlan()
        old.from = 5; old.until = 21
        let decoded = try JSONDecoder().decode(SendingPlan.self, from: JSONEncoder().encode(old))
        #expect(decoded.from == 5 && decoded.until == 21)
        let store = L10n.$scoped.withValue(.en) { MochiAppListing.applications.features.map(\.text.text).joined() }
        #expect(store.contains("from 8 to 18") && !store.contains("from 5 to 21"))
    }

    // MARK: Onboarding copy

    @Test func thePlanHintReadsAsTwoChoices() {
        L10n.$scoped.withValue(.de) {
            #expect(Onboarding.planHint.hasPrefix("Du brauchst Claude Pro, Max oder Ultra – oder ChatGPT Plus oder Pro."))
            #expect(Onboarding.planHint.contains("](https://claude.com/pricing)"))
        }
    }

    // MARK: One home

    @Test func oneHomeForEverythingOfAnAppInstance() {
        let real = URL(fileURLWithPath: "/Users/alex", isDirectory: true)
        #expect(AppPaths.home(environment: [:], fallback: real) == real)
        #expect(AppPaths.home(environment: ["HOME": "/Users/alex"], fallback: real).path == "/Users/alex")
        #expect(AppPaths.home(environment: ["HOME": "/tmp/test-home"], fallback: real).path == "/tmp/test-home")
        #expect(AppPaths.home(environment: ["HOME": "/tmp/test-home", "CFFIXED_USER_HOME": "/tmp/fixed"], fallback: real).path == "/tmp/fixed")
        // Not an absolute path: the user's home.
        #expect(AppPaths.home(environment: ["HOME": "relative/home"], fallback: real) == real)
        #expect(AppPaths.home(environment: ["HOME": ""], fallback: real) == real)
        // The data, the jobs and the HOME the jobs get all lie under the same home.
        #expect(AppPaths.support.path.hasPrefix(AppPaths.home.path + "/"))
        #expect(AppPaths.shared.path.hasPrefix(AppPaths.home.path + "/"))
        #expect(AppPaths.launchAgents.path == AppPaths.home.appendingPathComponent("Library/LaunchAgents").path)
        #expect(RoutineStore.jobEnvironment()["HOME"] == AppPaths.home.path)
    }
}
