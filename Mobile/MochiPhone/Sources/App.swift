import MochiLink
import SwiftUI
#if os(iOS)
import UIKit

/// Wakes the app when iCloud has a new message from the Mac.
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        application.registerForRemoteNotifications()
        return true
    }

    nonisolated func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable: Any]) async -> UIBackgroundFetchResult {
        await PhoneStore.shared.fetch()
        return .newData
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
            if now == .active { store.wake() } else if now == .background { store.sleep() }
        }
    }
}
