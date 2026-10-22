#if LETTERS
@preconcurrency import CloudKit
#endif
import UIKit
import UserNotifications

/// Foreground banners for reminders. With `LETTERS` on, also CloudKit pushes and share acceptance.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    @MainActor static weak var app: AppState?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        #if LETTERS
        application.registerForRemoteNotifications()
        #endif
        return true
    }

    #if LETTERS
    /// A CloudKit push: new letters (listener) or a heart (writer).
    func application(_ application: UIApplication,
                     didReceiveRemoteNotification userInfo: [AnyHashable: Any]) async -> UIBackgroundFetchResult {
        await AppDelegate.app?.letterService.refresh()
        return .newData
    }

    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let config = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        config.delegateClass = SceneDelegate.self
        return config
    }
    #endif

    /// Show banners while the app is open too.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}

#if LETTERS
final class SceneDelegate: NSObject, UIWindowSceneDelegate {
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        if let metadata = connectionOptions.cloudKitShareMetadata { accept(metadata) }
    }

    func windowScene(_ windowScene: UIWindowScene, userDidAcceptCloudKitShareWith metadata: CKShare.Metadata) {
        accept(metadata)
    }

    /// The listener tapped the writer's invitation.
    private func accept(_ metadata: CKShare.Metadata) {
        Task { @MainActor in
            do {
                try await CloudLetters().accept(metadata)
                guard let app = AppDelegate.app else { return }
                #if DEBUG
                app.simulatePartner = false
                #endif
                app.settings.role = .listener
                app.show("Paired. Letters will arrive in your mailbox")
                await app.letterService.refresh()
            } catch {
                AppDelegate.app?.show("Couldn't accept the invitation. Try again in a moment")
            }
        }
    }
}
#endif
