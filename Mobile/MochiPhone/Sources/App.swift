import MochiLink
import SwiftUI
import UserNotifications
#if os(iOS)
import UIKit

/// Wakes the app when iCloud has a new message from the Mac, and answers questions from a notification.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        application.registerForRemoteNotifications()
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        // Allowing needs the unlocked phone; nobody can approve something from a locked screen in passing.
        let allow = UNNotificationAction(identifier: "allow", title: t("Allow", "Erlauben"), options: [.authenticationRequired])
        let deny = UNNotificationAction(identifier: "deny", title: t("Deny", "Ablehnen"), options: [.destructive, .authenticationRequired])
        // A suggestion uses the same answers under its own words; "Do it" also needs the unlocked phone.
        let doIt = UNNotificationAction(identifier: "allow", title: t("Do it", "Mach"), options: [.authenticationRequired])
        let no = UNNotificationAction(identifier: "deny", title: t("No", "Nein"), options: [.authenticationRequired])
        center.setNotificationCategories([
            UNNotificationCategory(identifier: PhoneStore.approvalCategory, actions: [allow, deny], intentIdentifiers: [], options: []),
            UNNotificationCategory(identifier: PhoneStore.ideaCategory, actions: [doIt, no], intentIdentifiers: [], options: []),
        ])
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completion: @escaping () -> Void) {
        let info = response.notification.request.content.userInfo
        guard let approval = info["approval"] as? String,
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
        completion(notification.request.identifier.hasPrefix("approval-") ? [] : [.banner, .sound])
    }

    func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable: Any],
                     fetchCompletionHandler completion: @escaping (UIBackgroundFetchResult) -> Void) {
        Task { @MainActor in
            guard PhoneStore.shared.paired else { completion(.noData); return }
            await PhoneStore.shared.fetch()
            completion(.newData)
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

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
                .tint(Desk.accent)
                // A pairing link opened from elsewhere (the camera app reads the QR code too).
                .onOpenURL { store.pair(url: $0) }
        }
        .onChange(of: phase) { _, now in
            if now == .active { store.wake(); Glance.shared.appeared() } else if now == .background { store.sleep() }
        }
    }
}
