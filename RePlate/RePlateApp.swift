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
        // Wrap the SwiftUI hosting controller in a container that enforces
        // white (light-content) status bar icons on all screens.
        // The green gradient headers cover the status-bar area on every main
        // tab; the brief white-background auth screens accept white icons as
        // an acceptable trade-off vs. a per-screen dynamic approach.
        DispatchQueue.main.async { [weak self] in
            self?.installStatusBarContainer()
        }

        STPAPIClient.shared.publishableKey = StripeConfig.publishableKey

        // Global UIKit appearance config
        configureAppearance()
        return true
    }

    // MARK: - Status bar container

    private func installStatusBarContainer() {
        guard
            let scene  = UIApplication.shared.connectedScenes.first as? UIWindowScene,
            let window = scene.windows.first,
            let hosting = window.rootViewController
        else { return }

        // Only wrap once
        guard !(hosting is LightStatusBarContainerVC) else { return }

        let container = LightStatusBarContainerVC(child: hosting)
        window.rootViewController = container
        window.setNeedsLayout()
    }

    // MARK: - Global UIKit appearance

    private func configureAppearance() {
        // Navigation bars: tint and transparent background so views
        // that extend behind them look seamless.
        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithTransparentBackground()
        navAppearance.titleTextAttributes = [
            .foregroundColor: UIColor.white,
            .font: UIFont.systemFont(ofSize: 17, weight: .bold)
        ]
        navAppearance.largeTitleTextAttributes = [
            .foregroundColor: UIColor.white
        ]
        UINavigationBar.appearance().standardAppearance   = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
        UINavigationBar.appearance().compactAppearance    = navAppearance
        UINavigationBar.appearance().tintColor            = UIColor(Color(hex: "5db996"))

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

// MARK: - Light-Content Status Bar Container

/// A thin UIViewController wrapper whose sole purpose is to return
/// `.lightContent` (white clock / battery / signal icons) for the status bar.
/// It fills the window with its single child view controller so layout
/// is completely transparent to the SwiftUI content beneath.
final class LightStatusBarContainerVC: UIViewController {

    private let child: UIViewController

    init(child: UIViewController) {
        self.child = child
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not supported") }

    override func viewDidLoad() {
        super.viewDidLoad()
        addChild(child)
        child.view.frame = view.bounds
        child.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(child.view)
        child.didMove(toParent: self)
    }

    // ── Status bar ──────────────────────────────────────────────────────────
    /// Number of visible screens with a light background (see `readableStatusBar`).
    private static var lightBackgrounds = 0

    static func lightBackground(appeared: Bool) {
        lightBackgrounds = max(0, lightBackgrounds + (appeared ? 1 : -1))
        refreshStatusBar()
    }

    /// The signed-in tabs all have olive headers, so always use white icons there.
    static func resetLightBackgrounds() {
        lightBackgrounds = 0
        refreshStatusBar()
    }

    private static func refreshStatusBar() {
        UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.windows.first?.rootViewController }
            .forEach { $0.setNeedsStatusBarAppearanceUpdate() }
    }

    override var preferredStatusBarStyle: UIStatusBarStyle {
        // `.default` is dark icons in light mode and white icons in dark mode.
        Self.lightBackgrounds > 0 ? .default : .lightContent
    }
    override var prefersStatusBarHidden:   Bool             { false }

    // Do NOT defer to children — we own the style globally.
    override var childForStatusBarStyle:   UIViewController? { nil }
    override var childForStatusBarHidden:  UIViewController? { nil }
}

extension View {
    /// Use on cream or white screens, where white status bar icons disappear.
    func readableStatusBar() -> some View {
        onAppear { LightStatusBarContainerVC.lightBackground(appeared: true) }
            .onDisappear { LightStatusBarContainerVC.lightBackground(appeared: false) }
    }
}
