import SwiftUI

final class TabBarState: ObservableObject {
    static let shared = TabBarState()
    @Published var isHidden = false
}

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

// MARK: - Root Tab Navigation
struct RootTabView: View {
    @StateObject private var auth = AuthService.shared
    @StateObject private var notifService = NotificationService.shared
    @StateObject private var tabBar = TabBarState.shared
    @State private var selectedTab = 0

    var isRestaurant: Bool { auth.currentUser?.accountType == .restaurant }

    @ViewBuilder
    private var tabContent: some View {
        if selectedTab == 0 {
            if isRestaurant { RestaurantDashboardView() } else { HomeView(onSearch: { selectedTab = 1 }) }
        } else if selectedTab == 1 {
            SearchView()
        } else if selectedTab == 2 {
            if isRestaurant { NavigationStack { RestaurantOrdersView() } } else { CustomerOrdersView() }
        } else if selectedTab == 3 {
            MessagingView()
        } else {
            ProfileView()
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.rBackground.ignoresSafeArea()

            tabContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            if !tabBar.isHidden {
                floatingTabBar
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .ignoresSafeArea(edges: .bottom)
    }

    // MARK: - Floating Tab Bar
    private var floatingTabBar: some View {
        HStack(spacing: 0) {
            tabItem(icon: "house.fill",        label: isRestaurant ? "Dashboard" : "Home",     tag: 0)
            tabItem(icon: "magnifyingglass",   label: "Search",                                tag: 1)
            tabItem(icon: "bag.fill",          label: "Orders",                                tag: 2)
            tabItem(icon: "message.fill",      label: "Messages",                              tag: 3) {
                notifService.notifications.filter { $0.type == .message && !$0.isRead }.count
            }
            tabItem(icon: "person.fill",       label: "Profile",                               tag: 4)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 10)
        .modifier(GlassCapsule())
        .padding(.horizontal, 16)
        .padding(.bottom, 24)
    }

    private func tabItem(icon: String, label: String, tag: Int, badge: (() -> Int)? = nil) -> some View {
        Button(action: {
            if selectedTab == tag { return }
            Haptics.selection()
            withAnimation(.spring(response: 0.3)) { selectedTab = tag }
        }) {
            VStack(spacing: 4) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(selectedTab == tag ? .rOlive : .rTextSecondary)
                        .frame(width: 52, height: 30)
                        .background(
                            Capsule().fill(Color.rOlive.opacity(selectedTab == tag ? 0.14 : 0))
                        )
                        .animation(.spring(response: 0.3), value: selectedTab)

                    if let badgeCount = badge?(), badgeCount > 0 {
                        Text("\(badgeCount)")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.white)
                            .padding(3)
                            .background(Color.rError, in: Circle())
                            .offset(x: -6, y: -2)
                    }
                }
                Text(label)
                    .font(.system(size: 10, weight: selectedTab == tag ? .bold : .medium, design: .rounded))
                    .foregroundColor(selectedTab == tag ? .rOlive : .rTextSecondary)
            }
            .frame(maxWidth: .infinity)
        }
    }
}
