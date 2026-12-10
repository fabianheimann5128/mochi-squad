import MochiLink
import SwiftUI
import UserNotifications
#if os(iOS)
import BackgroundTasks
import UIKit

/// Wakes the app when iCloud has a new message from the Mac, and answers questions from a notification.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        #if DEBUG
        PhoneStore.mark("delegate")
        defer { PhoneStore.mark("delegateDone") }
        #endif
        application.registerForRemoteNotifications()
        // Registered before the launch ends, as iOS requires: a background refresh reads iCloud, so a waiting
        // question becomes a notification also when no silent push came.
        BGTaskScheduler.shared.register(forTaskWithIdentifier: PhoneStore.refreshTask, using: .main) { task in
            MainActor.assumeIsolated {
                PhoneStore.shared.scheduleRefresh()
                let work = Task { @MainActor in
                    let result = PhoneStore.shared.paired ? await PhoneStore.shared.fetch() : .noData
                    // Out of time meanwhile: iOS has heard already.
                    guard !Task.isCancelled else { return }
                    task.setTaskCompleted(success: result != .failed)
                }
                task.expirationHandler = { work.cancel(); task.setTaskCompleted(success: false) }
            }
        }
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        // The categories and the clean-up of old notifications wait until the first screen is up (finding B32).
        DispatchQueue.main.async { Self.setUpNotifications(center) }
        return true
    }

    private static func setUpNotifications(_ center: UNUserNotificationCenter) {
        // Allowing needs the unlocked phone; nobody can approve something from a locked screen in passing.
        let allow = UNNotificationAction(identifier: "allow", title: t("Allow", "Erlauben"), options: [.authenticationRequired])
        let deny = UNNotificationAction(identifier: "deny", title: t("Deny", "Ablehnen"), options: [.destructive, .authenticationRequired])
        // Only everyday approvals have quick actions. Suggestions are answered in the app, where their whole task is
        // shown: setting the categories replaces the old one for suggestions, so its buttons are gone also on
        // notifications delivered before this update, and those notifications are removed.
        center.setNotificationCategories([
            UNNotificationCategory(identifier: PhoneStore.approvalCategory, actions: [allow, deny], intentIdentifiers: [], options: []),
        ])
        center.getDeliveredNotifications { delivered in
            let ideas = delivered.filter { $0.request.content.categoryIdentifier == PhoneStore.oldIdeaCategory
                || $0.request.identifier.hasPrefix("approval-idea-") }.map(\.request.identifier)
            if !ideas.isEmpty { center.removeDeliveredNotifications(withIdentifiers: ideas) }
        }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completion: @escaping () -> Void) {
        let info = response.notification.request.content.userInfo
        // A suggestion is never decided from a notification (an old one may still carry its buttons): the app opens.
        guard let approval = info["approval"] as? String, !approval.hasPrefix("idea-"),
              let option = info[response.actionIdentifier == "allow" ? "allow" : response.actionIdentifier == "deny" ? "deny" : ""] as? String else {
            return completion()
        }
        Task { @MainActor in
            let ok = await PhoneStore.shared.answer(approval, option: option)
            if !ok {
                // The Mac was not reached: say so, the question stays open in the app.
                let content = UNMutableNotificationContent()
                content.title = t("Mac not reached", "Mac nicht erreicht")
                content.body = t("Your answer did not arrive. Open Mochi and try again.", "Deine Antwort kam nicht an. Öffne Mochi und versuch es nochmal.")
                try? await center.add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
            }
            completion()
        }
    }

    /// In the open app the chat shows the question as a card; other news shows as usual.
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completion: @escaping (UNNotificationPresentationOptions) -> Void) {
        let question = notification.request.identifier.hasPrefix("approval-") || CloudLink.isQuestionAlert(notification.request.content.userInfo)
        completion(question ? [] : [.banner, .sound])
    }

    func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable: Any],
                     fetchCompletionHandler completion: @escaping (UIBackgroundFetchResult) -> Void) {
        Task { @MainActor in
            guard PhoneStore.shared.paired else { completion(.noData); return }
            // The real outcome: new frames kept on this iPhone, nothing new, or the read failed (iOS budgets the
            // background time by it). A look already under way is waited for, not reported before it ends.
            switch await PhoneStore.shared.fetch() {
            case .newData: completion(.newData)
            case .noData: completion(.noData)
            case .failed: completion(.failed)
            }
        }
    }
}
#endif

@main
struct MochiPhoneApp: App {
    #if os(iOS)
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    #endif
    @StateObject private var store = PhoneStore.shared
    @Environment(\.scenePhase) private var phase

    init() {
        #if DEBUG
        // The speed test measures from here.
        _ = PhoneStore.started
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
                .tint(Desk.accent)
                // A pairing link opened from elsewhere (the camera app reads the QR code too).
                // While paired, a code of another Mac only proposes the switch; the user confirms it (RootView).
                .onOpenURL { store.pair(url: $0) }
        }
        // The store follows the app's state itself (also on the first launch, which brings no change of the phase).
        .onChange(of: phase) { _, now in
            if now == .active { Glance.shared.appeared() } else if now == .background {
                // A recording does not run on unseen: it stops, and its text waits in the input field.
                Voice.shared.suspend()
            }
        }
    }
}
