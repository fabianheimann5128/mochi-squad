import Foundation
import MochiLink
#if os(iOS)
import ActivityKit
import UIKit
import WidgetKit
#endif

/// Keeps the widget and the Live Activity in step with what the Mac reports.
/// A Live Activity can only be started while the app is in front (there is no server to start it by push);
/// once it runs, every update that reaches the phone keeps it current, also in the background.
@MainActor final class Glance {
    static let shared = Glance()
    private var last: GlanceData?
    private var team: TeamSnapshot?
    private var approvals = [Approval]()
    /// When the Live Activity was last really updated: also an unchanged one is renewed now and then, so its stale
    /// date moves on while the Mac is still in touch.
    private var pushed = Date.distantPast
    /// The last real contact, kept apart from the widget's state: a contact before the first report of the team
    /// (no state to write it into yet) is not lost, it goes into the state the report builds (finding I06).
    private var heard: Date?
    /// A Mac is paired (also before its first report of the team): the widget waits for it instead of asking for one.
    var paired = false
    /// The app shows its demo: the widget shows the made-up team as such, never "no contact" with a Mac there is not.
    var demo = false

    private init() {
        #if os(iOS)
        // Also on the first launch, which brings no change of the scene phase.
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in
            Task { @MainActor in Glance.shared.appeared() }
        }
        #endif
    }

    /// At the app's start: what the widget showed so far. The questions waiting are not known before the Mac's next
    /// list, so their number stays as it was instead of turning to zero.
    func restore() {
        if last == nil { last = GlanceData.load() }
    }

    /// `approvals` nil: unknown yet, the last known number stays.
    func update(team: TeamSnapshot?, approvals list: [Approval]?) {
        self.team = team
        if let list { approvals = list }
        let waiting = list.map(\.count) ?? (team == nil ? 0 : last?.waiting ?? 0)
        let waitingAgent = list.map { $0.first?.agent } ?? last?.waitingAgent
        let data = GlanceData(
            paired: team != nil || paired, project: team?.project ?? "", coordinator: team?.coordinator ?? "Mochi",
            coordinatorAvatar: team?.members.first(where: \.coordinator)?.avatar ?? MochiLook.coordinator.key,
            members: (team?.members ?? []).map { .init(name: $0.name, job: $0.job, avatar: $0.avatar, working: $0.working, coordinator: $0.coordinator) },
            waiting: waiting, waitingAgent: team == nil ? nil : waitingAgent,
            time: last?.sameTeam(as: team, waiting: waiting) == true ? last!.time : Date(),
            // Only a real contact counts (Glance.contact); a fresh start of the app proves nothing.
            heard: team == nil ? nil : Self.latest(last?.heard, heard), demo: demo ? true : nil)
        guard data != last else { return refreshActivity() }
        last = data
        data.save()
        #if os(iOS)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
        refreshActivity()
    }

    /// The Mac was heard from (the time it wrote its frame). Written at most every five minutes: often enough for the
    /// widget to tell a stale state.
    func contact(at now: Date = Date()) {
        heard = Self.latest(heard, now)
        guard var data = last, data.paired else { return }
        if let heard = data.heard, now.timeIntervalSince(heard) < 300 { return }
        data.heard = now
        last = data
        data.save()
        #if os(iOS)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
        refreshActivity()
    }

    private static func latest(_ a: Date?, _ b: Date?) -> Date? {
        switch (a, b) {
        case let (a?, b?): return max(a, b)
        default: return a ?? b
        }
    }

    /// Another Mac or no Mac any more: nothing of the previous pairing stays in the widget or on the lock screen.
    func reset() {
        heard = nil
        last = nil
        team = nil
        approvals = []
        update(team: nil, approvals: [])
        #if os(iOS)
        for activity in Activity<TeamActivity>.activities { Task { await activity.end(nil, dismissalPolicy: .immediate) } }
        #endif
    }

    /// For tests: what the widget would show now.
    var current: GlanceData? { last }

    /// The app came to the front: a Live Activity that could not start in the background starts now.
    func appeared() { refreshActivity() }

    private func refreshActivity() {
        #if os(iOS)
        guard let data = last else { return }
        let busy = !data.working.isEmpty || data.waiting > 0
        let state = TeamActivity.ContentState(working: data.working.map(\.name), avatars: data.working.map(\.avatar),
                                              waiting: data.waiting, waitingAgent: data.waitingAgent, since: data.time)
        // If the Mac stops reporting (asleep, out of reach), the system greys the activity out: half an hour after the
        // last real contact, not after the app's start.
        let now = Date()
        let content = ActivityContent(state: state, staleDate: LiveTiming.staleDate(heard: data.heard, now: now))
        var running = Activity<TeamActivity>.activities
        // Another project now: its name is fixed in the activity, so that one ends and a new one starts.
        let other = running.filter { $0.attributes.project != data.project || $0.attributes.coordinator != data.coordinator }
        if !other.isEmpty {
            for activity in other { Task { await activity.end(nil, dismissalPolicy: .immediate) } }
            running.removeAll { activity in other.contains { $0.id == activity.id } }
        }
        if busy {
            if running.isEmpty {
                // Only from a fresh report: yesterday's working agents are not put on the lock screen as news.
                guard UIApplication.shared.applicationState == .active, ActivityAuthorizationInfo().areActivitiesEnabled,
                      UserDefaults.standard.object(forKey: Self.enabledKey) as? Bool ?? true,
                      LiveTiming.mayStart(heard: data.heard, now: now) else { return }
                if (try? Activity.request(attributes: TeamActivity(project: data.project, coordinator: data.coordinator,
                                                                   coordinatorAvatar: data.coordinatorAvatar),
                                          content: content, pushType: nil)) != nil { pushed = now }
            } else {
                // Renewed now and then also without a change, so the stale date follows the contact; the time of the
                // last push moves only when an update really went out.
                let due = running.filter { LiveTiming.push(changed: $0.content.state != state, pushed: pushed, now: now) }
                for activity in due { Task { await activity.update(content) } }
                if !due.isEmpty { pushed = now }
            }
        } else {
            // Everyone is done: the activity says so for a few minutes, then leaves the lock screen.
            for activity in running { Task { await activity.end(content, dismissalPolicy: .after(Date().addingTimeInterval(300))) } }
        }
        #endif
    }

    /// Whether the user wants the Live Activity at all (a switch in the app's settings).
    static let enabledKey = "liveActivityEnabled"

    func setEnabled(_ on: Bool) {
        UserDefaults.standard.set(on, forKey: Self.enabledKey)
        #if os(iOS)
        if !on { for activity in Activity<TeamActivity>.activities { Task { await activity.end(nil, dismissalPolicy: .immediate) } } }
        #endif
        refreshActivity()
    }
}

private extension GlanceData {
    /// Same people working and same questions: the "since" time stays.
    func sameTeam(as team: TeamSnapshot?, waiting count: Int) -> Bool {
        working.map(\.name) == (team?.members ?? []).filter(\.working).map(\.name) && waiting == count
    }
}
