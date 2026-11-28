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

    private init() {
        #if os(iOS)
        // Also on the first launch, which brings no change of the scene phase.
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in
            Task { @MainActor in Glance.shared.appeared() }
        }
        #endif
    }

    func update(team: TeamSnapshot?, approvals: [Approval]) {
        self.team = team
        self.approvals = approvals
        let data = GlanceData(
            paired: team != nil, project: team?.project ?? "", coordinator: team?.coordinator ?? "Mochi",
            coordinatorAvatar: team?.members.first(where: \.coordinator)?.avatar ?? MochiLook.coordinator.key,
            members: (team?.members ?? []).map { .init(name: $0.name, job: $0.job, avatar: $0.avatar, working: $0.working, coordinator: $0.coordinator) },
            waiting: approvals.count, waitingAgent: approvals.first?.agent, time: last?.sameTeam(as: team, approvals) == true ? last!.time : Date(),
            heard: team == nil ? nil : (last?.heard ?? Date()))
        guard data != last else { return refreshActivity() }
        last = data
        data.save()
        #if os(iOS)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
        refreshActivity()
    }

    /// The Mac was heard from. Written at most every five minutes: often enough for the widget to tell a stale state.
    func contact(at now: Date = Date()) {
        guard var data = last, data.paired else { return }
        if let heard = data.heard, now.timeIntervalSince(heard) < 300 { return }
        data.heard = now
        last = data
        data.save()
        #if os(iOS)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }

    /// The app came to the front: a Live Activity that could not start in the background starts now.
    func appeared() { refreshActivity() }

    private func refreshActivity() {
        #if os(iOS)
        guard let data = last else { return }
        let busy = !data.working.isEmpty || data.waiting > 0
        let state = TeamActivity.ContentState(working: data.working.map(\.name), avatars: data.working.map(\.avatar),
                                              waiting: data.waiting, waitingAgent: data.waitingAgent, since: data.time)
        // If the Mac stops reporting (asleep, out of reach), the system greys the activity out after a while.
        let content = ActivityContent(state: state, staleDate: Date().addingTimeInterval(30 * 60))
        var running = Activity<TeamActivity>.activities
        // Another project now: its name is fixed in the activity, so that one ends and a new one starts.
        let other = running.filter { $0.attributes.project != data.project || $0.attributes.coordinator != data.coordinator }
        if !other.isEmpty {
            for activity in other { Task { await activity.end(nil, dismissalPolicy: .immediate) } }
            running.removeAll { activity in other.contains { $0.id == activity.id } }
        }
        if busy {
            if running.isEmpty {
                guard UIApplication.shared.applicationState == .active, ActivityAuthorizationInfo().areActivitiesEnabled,
                      UserDefaults.standard.object(forKey: Self.enabledKey) as? Bool ?? true else { return }
                _ = try? Activity.request(attributes: TeamActivity(project: data.project, coordinator: data.coordinator,
                                                                   coordinatorAvatar: data.coordinatorAvatar),
                                          content: content, pushType: nil)
            } else {
                for activity in running where activity.content.state != state { Task { await activity.update(content) } }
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
    func sameTeam(as team: TeamSnapshot?, _ approvals: [Approval]) -> Bool {
        working.map(\.name) == (team?.members ?? []).filter(\.working).map(\.name) && waiting == approvals.count
    }
}
