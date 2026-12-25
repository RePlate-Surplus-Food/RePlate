//
//  RePlateApp.swift
//  RePlate
//
//  Created by Jyotika Sadani on 5/26/26.
//

import SwiftUI
import UIKit
import Supabase
import StripePaymentSheet
import UserNotifications

// MARK: - App Entry Point

@main
struct RePlateApp: App {
    @StateObject private var appState = AppState()
    @UIApplicationDelegateAdaptor(RePlateAppDelegate.self) var appDelegate
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .onOpenURL { url in
                    // Links from the confirmation and password reset emails
                    Task { await RePlateAuthService.shared.handle(url) }
                }
                .onChange(of: scenePhase) { _, phase in
                    // Orders may have changed on the other side since we last looked
                    if phase == .active { Task { await Alerts.refresh() } }
                }
        }
    }
}

// MARK: - App Delegate

class RePlateAppDelegate: NSObject, UIApplicationDelegate {

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        STPAPIClient.shared.publishableKey = StripeConfig.publishableKey

        // Global UIKit appearance config
        configureAppearance()
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func application(_ application: UIApplication,
                     didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        Task { await Alerts.save(deviceToken: deviceToken) }
    }

    // MARK: - Global UIKit appearance

    private func configureAppearance() {
        // Navigation bars: tint and transparent background so views
        // that extend behind them look seamless.
        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithTransparentBackground()
        navAppearance.titleTextAttributes = [
            .foregroundColor: UIColor.label,
            .font: UIFont.systemFont(ofSize: 17, weight: .bold)
        ]
        navAppearance.largeTitleTextAttributes = [
            .foregroundColor: UIColor.label
        ]
        UINavigationBar.appearance().standardAppearance   = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
        UINavigationBar.appearance().compactAppearance    = navAppearance
        UINavigationBar.appearance().tintColor            = UIColor(Theme.Colors.primary)

        // Tab bar: we use a custom floating CustomTabBar so the system UITabBar
        // must be fully hidden. .page TabView style suppresses the bar's UI but on
        // iOS 26 its background layer can still paint a grey strip at the bottom.
        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithTransparentBackground()
        tabAppearance.backgroundEffect = nil
        tabAppearance.backgroundColor  = .clear
        tabAppearance.shadowColor      = .clear
        UITabBar.appearance().standardAppearance = tabAppearance
        if #available(iOS 15, *) {
            UITabBar.appearance().scrollEdgeAppearance = tabAppearance
        }
        UITabBar.appearance().isHidden = true
    }
}

// MARK: - Alerts

extension RePlateAppDelegate: UNUserNotificationCenterDelegate {
    // Show alerts even while the app is open
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping @Sendable (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping @Sendable () -> Void
    ) {
        let info = response.notification.request.content.userInfo
        let tab = info["tab"] as? String
        let conversationId = info["conversation_id"] as? String
        Task { @MainActor in AlertRouter.shared.open(tab: tab, conversationId: conversationId) }
        completionHandler()
    }
}
