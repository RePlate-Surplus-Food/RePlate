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

// MARK: - App Entry Point

@main
struct RePlateApp: App {
    @StateObject private var appState = AppState()
    @UIApplicationDelegateAdaptor(RePlateAppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .onOpenURL { url in
                    Task {
                        // Handle deep links from Supabase auth emails (email confirmation,
                        // magic link, password reset) and OAuth redirects (Google).
                        try? await supabase.auth.session(from: url)
                    }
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
        return true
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
