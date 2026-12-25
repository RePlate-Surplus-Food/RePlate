//
//  ContentView.swift
//  RePlate
//
//  Created by Jyotika Sadani on 5/26/26.
//

import SwiftUI
import UIKit

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @State private var showSplash = true
    @ObservedObject private var auth = RePlateAuthService.shared

    var body: some View {
        ZStack {
            if showSplash {
                SplashScreenView()
                    .transition(.opacity)
            } else {
                Group {
                    if DemoData.isScreenshotMode {
                        MainTabView()
                            .onAppear {
                                if appState.currentUser == nil {
                                    appState.currentUser = DemoData.user
                                }
                            }
                    } else if !appState.hasCompletedOnboarding {
                        OnboardingView()
                            .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)))
                    } else if !appState.isAuthenticated {
                        AuthenticationView()
                            .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)))
                    } else {
                        MainTabView()
                            .transition(.opacity.combined(with: .scale(scale: 0.97)))
                    }
                }
                .animation(.easeInOut(duration: 0.35), value: appState.isAuthenticated)
                .animation(.easeInOut(duration: 0.35), value: appState.hasCompletedOnboarding)
            }
        }
        .preferredColorScheme(appState.colorScheme.colorScheme)
        .sheet(isPresented: Binding(get: { auth.needsNewPassword },
                                    set: { auth.needsNewPassword = $0 })) { NewPasswordView() }
        .alert("Link", isPresented: Binding(get: { auth.linkError != nil },
                                            set: { if !$0 { auth.linkError = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(auth.linkError ?? "")
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                withAnimation(.easeOut(duration: 0.5)) { showSplash = false }
            }
        }
    }
}

// MARK: - Splash Screen
struct SplashScreenView: View {
    @State private var shown = false

    var body: some View {
        VStack(spacing: 24) {
            RePlateIconView(size: 220)
                .accessibilityHidden(true)
            Text("Olive")
                .font(Theme.display(34, .semibold))
                .foregroundColor(Theme.Colors.label)
        }
        .opacity(shown ? 1 : 0)
        .scaleEffect(shown ? 1 : 0.96)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.Colors.pageBackground.ignoresSafeArea())
        .onAppear { withAnimation(.easeOut(duration: 0.6)) { shown = true } }
    }
}

// MARK: - Liquid Glass helper
extension View {
    @ViewBuilder
    func liquidGlass(cornerRadius: CGFloat = 16) -> some View {
        if #available(iOS 26.0, *) {
            self
                .background(
                    Color.clear
                        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: cornerRadius))
                        .allowsHitTesting(false)
                )
        } else {
            self.background(
                RoundedRectangle(cornerRadius: cornerRadius).fill(.ultraThinMaterial)
            )
        }
    }
}

// MARK: - Main Tab View
struct MainTabView: View {
    @EnvironmentObject var appState: AppState
    @State private var showPostListing = false
    @State private var showVerificationGate = false

    private var isRestaurant: Bool { appState.currentUser?.accountType == .restaurant }

    var body: some View {
        ZStack(alignment: .bottom) {
            // Base background fills entire screen including safe areas, eliminating white bands
            Theme.Colors.pageBackground
                .ignoresSafeArea()

            TabView(selection: $appState.selectedTab) {
                // Home
                if appState.currentUser?.accountType == .restaurant {
                    RestaurantDashboardView()
                        .tag(AppState.Tab.home)
                } else {
                    HomeView()
                        .tag(AppState.Tab.home)
                }

                // Search (restaurants open Insights from their dashboard)
                if !isRestaurant {
                    SearchView()
                        .tag(AppState.Tab.search)
                }

                // Orders
                if appState.currentUser?.accountType == .restaurant {
                    RestaurantOrdersView()
                        .tag(AppState.Tab.orders)
                } else {
                    OrdersView()
                        .tag(AppState.Tab.orders)
                }

                // Messages
                MessagesView()
                    .tag(AppState.Tab.messages)

                // Profile
                if appState.currentUser?.accountType == .restaurant {
                    RestaurantProfileView()
                        .tag(AppState.Tab.profile)
                } else {
                    ProfileView()
                        .tag(AppState.Tab.profile)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            // Extend TabView edge-to-edge so its frame doesn't leave grey strips
            // at the top (status bar) or bottom (home indicator) safe-area margins.
            .ignoresSafeArea()
            .background(Theme.Colors.pageBackground)

            // Custom Tab Bar
            CustomTabBar(
                selectedTab: $appState.selectedTab,
                centerIcon: isRestaurant ? "plus" : "magnifyingglass",
                centerLabel: isRestaurant ? "Post surplus food" : "Search",
                centerSelected: !isRestaurant && appState.selectedTab == .search,
                centerAction: centerTapped
            )
        }
        .ignoresSafeArea(.keyboard)
        .onReceive(AlertRouter.shared.$tab) { tab in
            guard let tab else { return }
            appState.selectedTab = tab
            AlertRouter.shared.tab = nil
        }
        .sheet(isPresented: $showPostListing) { PostSurplusView() }
        .sheet(isPresented: $showVerificationGate) { VerificationGateView() }
    }

    private func centerTapped() {
        if !isRestaurant {
            withAnimation(.spring(response: 0.3)) { appState.selectedTab = .search }
        } else if appState.currentUser?.verifiedRestaurant ?? false {
            // SECURITY: server must check verified flag before accepting listing
            showPostListing = true
        } else {
            showVerificationGate = true
        }
    }
}



// MARK: - Custom Tab Bar
/// Floating pill with a dip in the middle that cradles a round button.
struct CustomTabBar: View {
    @Binding var selectedTab: AppState.Tab
    let centerIcon: String
    let centerLabel: String
    let centerSelected: Bool
    let centerAction: () -> Void

    private let barHeight: CGFloat = 72
    private let buttonSize: CGFloat = 60

    var body: some View {
        ZStack(alignment: .top) {
            HStack(spacing: 0) {
                item(.home)
                item(.orders)
                Color.clear.frame(width: 112)
                item(.messages)
                item(.profile)
            }
            .padding(.horizontal, 8)
            .frame(height: barHeight)
            .background(
                NotchedCapsule()
                    .fill(Theme.Colors.creamCard)
                    .shadow(color: Color.black.opacity(0.14), radius: 16, y: 8)
            )

            Button {
                hapticFeedback(.medium)
                centerAction()
            } label: {
                Image(systemName: centerIcon)
                    .font(.system(size: 24, weight: .medium))
                    .foregroundColor(.white)
                    .frame(width: buttonSize, height: buttonSize)
                    .background(Theme.Colors.primary, in: Circle())
                    .overlay(
                        Circle()
                            .stroke(Theme.Colors.primary.opacity(centerSelected ? 0.35 : 0), lineWidth: 4)
                            .padding(-3)
                    )
                    .shadow(color: Theme.Colors.primary.opacity(0.4), radius: 12, y: 8)
            }
            .offset(y: -buttonSize / 2)
            .accessibilityLabel(centerLabel)
            .accessibilityAddTraits(centerSelected ? .isSelected : [])
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 24)
        // Measure from the screen edge, not the home-indicator inset.
        .frame(maxHeight: .infinity, alignment: .bottom)
        .ignoresSafeArea(.container, edges: .bottom)
    }

    private func item(_ tab: AppState.Tab) -> some View {
        let isSelected = selectedTab == tab
        return Button {
            withAnimation(.spring(response: 0.3)) { selectedTab = tab }
            hapticFeedback(.light)
        } label: {
            Image(systemName: isSelected ? tab.iconFilled : tab.icon)
                .font(.system(size: 21, weight: .semibold))
                .foregroundColor(isSelected ? Theme.Colors.primary : Theme.Colors.secondaryLabel.opacity(0.6))
                .frame(width: 48, height: 48)
                .background(Circle().fill(Theme.Colors.sand.opacity(isSelected ? 0.45 : 0)))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(tab.rawValue)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct NotchedCapsule: Shape {
    func path(in rect: CGRect) -> Path {
        let radius = rect.height / 2
        let mid = rect.midX
        let top = rect.minY
        let halfWidth: CGFloat = 69
        let depth: CGFloat = 36

        var path = Path()
        path.move(to: CGPoint(x: rect.minX + radius, y: top))
        path.addLine(to: CGPoint(x: mid - halfWidth, y: top))
        path.addCurve(to: CGPoint(x: mid, y: top + depth),
                      control1: CGPoint(x: mid - 44, y: top),
                      control2: CGPoint(x: mid - 34, y: top + depth))
        path.addCurve(to: CGPoint(x: mid + halfWidth, y: top),
                      control1: CGPoint(x: mid + 34, y: top + depth),
                      control2: CGPoint(x: mid + 44, y: top))
        path.addLine(to: CGPoint(x: rect.maxX - radius, y: top))
        path.addArc(center: CGPoint(x: rect.maxX - radius, y: rect.midY), radius: radius,
                    startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false)
        path.addLine(to: CGPoint(x: rect.minX + radius, y: rect.maxY))
        path.addArc(center: CGPoint(x: rect.minX + radius, y: rect.midY), radius: radius,
                    startAngle: .degrees(90), endAngle: .degrees(270), clockwise: false)
        path.closeSubpath()
        return path
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
}
