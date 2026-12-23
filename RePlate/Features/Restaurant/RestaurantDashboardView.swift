import SwiftUI

struct RestaurantDashboardView: View {
    @StateObject private var listingService = ListingService.shared
    @StateObject private var orderService = OrderService.shared
    @StateObject private var auth = AuthService.shared
    @State private var showPostSurplus = false
    @State private var showOrders = false
    @State private var showAnalytics = false
    @State private var showSettings = false
    @State private var selectedListing: Listing?

    private var restaurantId: String { auth.currentUser?.id ?? "" }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: RSpace.lg) {
                    headerSection
                        .padding(.horizontal, RSpace.lg)

                    statsGrid
                        .padding(.horizontal, RSpace.lg)

                    quickActionsSection
                        .padding(.horizontal, RSpace.lg)

                    if !pendingOrders.isEmpty {
                        pendingOrdersBanner
                            .padding(.horizontal, RSpace.lg)
                    }

                    activeListingsSection
                        .padding(.horizontal, RSpace.lg)

                    Spacer().frame(height: 100)
                }
                .padding(.top, RSpace.sm)
            }
            .refreshable {
                async let _ = listingService.fetchMyListings(restaurantId: restaurantId)
                async let _ = orderService.fetchRestaurantOrders(restaurantId: restaurantId)
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                Color.clear.frame(height: 0).background(Color.rBackground)
            }
            .background(
                Color.rBackground
                    .ignoresSafeArea()
            )
            .navigationBarHidden(true)
            .navigationDestination(isPresented: $showOrders) { RestaurantOrdersView() }
            .task {
                async let _ = listingService.fetchMyListings(restaurantId: restaurantId)
                async let _ = orderService.fetchRestaurantOrders(restaurantId: restaurantId)
            }
            .sheet(isPresented: $showPostSurplus) {
                PostSurplusView()
            }
            .sheet(isPresented: $showAnalytics) {
                NavigationStack { ImpactDashboardView() }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
            .sheet(item: $selectedListing) { listing in
                ManageListingView(listing: listing)
            }
        }
    }

    // MARK: - Computed
    private var pendingOrders: [Order] {
        orderService.restaurantOrders.filter { $0.status == .pending || $0.status == .confirmed }
    }
    private var activeListings: [Listing] {
        listingService.myListings.filter { $0.status == .active }
    }

    // MARK: - Header
    private var headerSection: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Good \(timeOfDay),")
                    .font(RFont.body)
                    .foregroundColor(.rTextSecondary)
                Text(auth.currentUser?.name ?? "Restaurant")
                    .font(RFont.title1)
                    .foregroundColor(.rTextPrimary)
            }
            Spacer()
            NavigationLink(destination: NotificationsView()) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "bell.fill")
                        .font(.title3)
                        .foregroundStyle(Color.rOlive)
                        .padding(10)
                        .background(Color.rCard)
                        .clipShape(Circle())
                        .rShadow()
                    Circle().fill(Color.rError).frame(width: 10, height: 10).offset(x: 2, y: -2)
                }
            }
        }
    }

    private var timeOfDay: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 0..<12: return "morning"
        case 12..<17: return "afternoon"
        default: return "evening"
        }
    }

    // MARK: - Stats
    private var statsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: RSpace.sm) {
            StatCard(icon: "tag.fill", value: "\(activeListings.count)", label: "Active Listings", accent: .rOlive)
            StatCard(icon: "cart.fill", value: "\(pendingOrders.count)", label: "Pending Orders", accent: .rWarning)
            StatCard(icon: "leaf.fill", value: "312", label: "Meals Saved", accent: .rSuccess)
            StatCard(icon: "dollarsign.circle.fill", value: "$1,840", label: "Revenue Earned", accent: .rMauve)
        }
    }

    // MARK: - Pending orders banner
    private var pendingOrdersBanner: some View {
        NavigationLink(destination: RestaurantOrdersView()) {
            HStack(spacing: RSpace.sm) {
                ZStack {
                    Circle().fill(Color.white.opacity(0.2)).frame(width: 44, height: 44)
                    Text("\(pendingOrders.count)")
                        .font(RFont.title3)
                        .foregroundColor(.white)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(pendingOrders.count) orders need attention")
                        .font(RFont.headline)
                        .foregroundColor(.white)
                    Text("Tap to view and manage")
                        .font(RFont.caption1)
                        .foregroundColor(.white.opacity(0.8))
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundColor(.white.opacity(0.7))
            }
            .padding(RSpace.md)
            .background(Color.rOlive, in: RoundedRectangle(cornerRadius: RRadius.lg))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Active Listings
    private var activeListingsSection: some View {
        VStack(alignment: .leading, spacing: RSpace.sm) {
            SectionHeader(title: "Active Listings")
            if listingService.isLoading {
                ForEach(0..<2, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: RRadius.md)
                        .fill(Color.rCard).frame(height: 80).shimmer()
                }
            } else if activeListings.isEmpty {
                EmptyStateView(
                    icon: "plus.circle",
                    title: "No active listings",
                    subtitle: "Post your first surplus item to get started.",
                    action: "Post Now"
                ) { showPostSurplus = true }
            } else {
                ForEach(activeListings) { listing in
                    RestaurantListingRow(listing: listing) {
                        selectedListing = listing
                    }
                }
            }
        }
    }

    // MARK: - Quick Actions
    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: RSpace.sm) {
            Text("Quick Actions").font(RFont.headline).foregroundColor(.rTextPrimary)
            HStack(spacing: RSpace.sm) {
                quickAction(icon: "plus.circle.fill", label: "Post Surplus") { showPostSurplus = true }
                quickAction(icon: "cart.fill", label: "Orders") { showOrders = true }
                quickAction(icon: "chart.bar.fill", label: "Analytics") { showAnalytics = true }
                quickAction(icon: "gear", label: "Settings") { showSettings = true }
            }
        }
    }

    private func quickAction(icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: { Haptics.impact(.light); action() }) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(Color.rOlive)
                    .frame(width: 44, height: 44)
                    .background(Color.rSurface)
                    .clipShape(Circle())
                Text(label)
                    .font(RFont.caption2)
                    .foregroundColor(.rTextSecondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, RSpace.sm)
            .background(Color.rCard)
            .clipShape(RoundedRectangle(cornerRadius: RRadius.sm))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Restaurant Listing Row
struct RestaurantListingRow: View {
    let listing: Listing
    let onTap: () -> Void

    var body: some View {
        Button(action: { Haptics.impact(.light); onTap() }) {
            HStack(spacing: RSpace.sm) {
                ZStack {
                    Color.rOlive
                    Text(listing.category.icon).font(.title3)
                }
                .frame(width: 52, height: 52)
                .clipShape(RoundedRectangle(cornerRadius: RRadius.sm))

                VStack(alignment: .leading, spacing: 4) {
                    Text(listing.title).font(RFont.headline).lineLimit(1).foregroundColor(.rTextPrimary)
                    HStack(spacing: 6) {
                        Text("\(listing.remainingQuantity)/\(listing.quantity) left")
                            .font(RFont.caption1).foregroundColor(.rTextSecondary)
                        Text("·")
                        CountdownView(deadline: listing.pickupEnd)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text(listing.isFree ? "Free" : listing.discountedPrice.currencyFormatted)
                        .font(RFont.headline).foregroundStyle(Color.rOlive)
                    statusDot(listing.status)
                }
            }
            .padding(RSpace.sm)
            .background(Color.rCard)
            .clipShape(RoundedRectangle(cornerRadius: RRadius.md))
            .rShadow()
        }
        .buttonStyle(.plain)
    }

    private func statusDot(_ status: ListingStatus) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(status == .active ? Color.rSuccess : Color.rTextSecondary)
                .frame(width: 6, height: 6)
            Text(status.rawValue.capitalized)
                .font(RFont.caption2)
                .foregroundColor(.rTextSecondary)
        }
    }
}
