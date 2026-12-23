import SwiftUI
import UIKit

@main
struct RePlateApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var auth = AuthService.shared
    @StateObject private var notifService = NotificationService.shared
    @AppStorage("appColorScheme") private var colorSchemePreference: String = "system"

    var preferredColorScheme: ColorScheme? {
        switch colorSchemePreference {
        case "light": return .light
        case "dark":  return .dark
        default:      return nil
        }
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if auth.isAuthenticated {
                    RootTabView()
                        .task {
                            await notifService.requestPermission()
                            await notifService.loadNotifications()
                            LocationService.shared.requestPermission()
                        }
                } else {
                    WelcomeView()
                        .ignoresSafeArea()
                }
            }
            .preferredColorScheme(preferredColorScheme)
            .environmentObject(auth)
            .environmentObject(notifService)
        }
    }
}

class AppDelegate: NSObject, UIApplicationDelegate, UIWindowSceneDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        return true
    }

}
