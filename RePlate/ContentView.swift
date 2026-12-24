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
            OliveBranch(whole: true)
                .frame(width: 280, height: 320)
            Text("RePlate")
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

                // Search / Insights
                if appState.currentUser?.accountType == .restaurant {
                    RestaurantInsightsView()
                        .tag(AppState.Tab.search)
                } else {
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
            CustomTabBar(selectedTab: $appState.selectedTab)
        }
        .ignoresSafeArea(.keyboard)
    }
}

// MARK: - Custom Tab Bar
struct CustomTabBar: View {
    @Binding var selectedTab: AppState.Tab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppState.Tab.allCases, id: \.self) { tab in
                let isSelected = selectedTab == tab
                Button {
                    withAnimation(.spring(response: 0.3)) {
                        selectedTab = tab
                    }
                    hapticFeedback(.light)
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: isSelected ? tab.iconFilled : tab.icon)
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(isSelected ? Theme.Colors.primary : Theme.Colors.secondaryLabel)
                            .frame(width: 52, height: 30)
                            .background(
                                Capsule().fill(Theme.Colors.primary.opacity(isSelected ? 0.14 : 0))
                            )

                        Text(tab.rawValue)
                            .font(.system(size: 10, weight: isSelected ? .bold : .medium))
                            .foregroundColor(isSelected ? Theme.Colors.primary : Theme.Colors.secondaryLabel)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 10)
        .modifier(GlassCapsule())
        .padding(.horizontal, 16)
        .padding(.bottom, 24)
        // Measure from the screen edge, not the home-indicator inset.
        .frame(maxHeight: .infinity, alignment: .bottom)
        .ignoresSafeArea(.container, edges: .bottom)
    }
}

/// Liquid Glass on iOS 26, frosted blur on earlier versions.
private struct GlassCapsule: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular.interactive(), in: .capsule)
        } else {
            content
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.35), lineWidth: 1))
                .shadow(color: Color.black.opacity(0.14), radius: 18, y: 8)
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
}
