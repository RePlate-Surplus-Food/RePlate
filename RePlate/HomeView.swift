//
//  HomeView.swift
//  RePlate
//
//  Created by Jyotika Sadani on 5/26/26.
//  Redesigned: cream/olive palette, no gradient headers, animated search + expandable FAB.
//

import SwiftUI
import MapKit
import UserNotifications
import Supabase

struct HomeView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var viewModel = HomeViewModel()
    @ObservedObject private var locationService = LocationService.shared
    @State private var selectedListing: FoodListing?
    @State private var showNotifications = false
    @State private var showAIAssistant = false
    @State private var selectedCategory: String = "All"
    @Environment(\.colorScheme) var colorScheme

    var filteredListings: [FoodListing] {
        guard selectedCategory != "All" else { return viewModel.listings }
        let wanted = selectedCategory.lowercased()
        return viewModel.listings.filter { listing in
            listing.category.rawValue.lowercased() == wanted
                || listing.dietaryInfo.contains { $0.rawValue.lowercased() == wanted }
        }
    }

    private var headerTitle: String {
        if viewModel.isLoading { return "Finding meals…" }
        let count = filteredListings.count
        return "\(count) \(count == 1 ? "meal" : "meals") available"
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            // Fixed olive header, same structure as Orders and Messages
            VStack(spacing: 0) {
                homeHeader

                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 0) {
                        searchButton
                        categoriesRow
                        listingsStack
                    }
                    .padding(.bottom, 110)
                }
                .refreshable { await viewModel.refreshListings() }
            }
            .ignoresSafeArea(edges: .top)
            .background(Theme.Colors.pageBackground)
            .task { await viewModel.loadListings() }

            AnimatedFAB(
                icon: appState.currentUser?.accountType == .restaurant ? "plus" : "sparkles",
                label: appState.currentUser?.accountType == .restaurant ? "Post surplus" : "AI pick"
            ) {
                hapticFeedback(.medium)
                showAIAssistant = true
            }
            .padding(.trailing, 20)
            .padding(.bottom, 100)
        }
        .sheet(item: $selectedListing, onDismiss: { Task { await viewModel.loadListings() } }) { ListingDetailView(listing: $0) }
        .sheet(isPresented: $showNotifications) { NotificationsView() }
        .sheet(isPresented: $showAIAssistant) {
            AIAssistantView().environmentObject(appState)
        }
    }

    // MARK: - Header
    private var homeHeader: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(headerTitle)
                    .font(.system(size: 30, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .contentTransition(.numericText())
                HStack(spacing: 4) {
                    Image(systemName: "location.fill")
                        .font(.system(size: 11, weight: .semibold))
                    Text(locationService.locationString)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                }
                .foregroundColor(.white.opacity(0.8))
            }
            Spacer()
            Button {
                hapticFeedback(.light)
                showNotifications = true
            } label: {
                ZStack(alignment: .topTrailing) {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(.white.opacity(0.2))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white.opacity(0.3), lineWidth: 1))
                        .frame(width: 48, height: 48)
                    Image(systemName: "bell.fill")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.white)
                        .frame(width: 48, height: 48)
                    Circle()
                        .fill(Theme.Colors.accentMauve)
                        .frame(width: 10, height: 10)
                        .overlay(Circle().stroke(.white, lineWidth: 1.5))
                        .offset(x: 3, y: -3)
                }
            }
            .accessibilityLabel("Notifications")
        }
        .padding(.top, 60)
        .padding(.bottom, 44)
        .padding(.horizontal, 20)
        .background(Theme.Colors.primary)
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 40, bottomTrailingRadius: 40))
    }

    // MARK: - Search (opens the Search tab)
    private var searchButton: some View {
        Button {
            hapticFeedback(.light)
            withAnimation { appState.selectedTab = .search }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(Theme.Colors.primary)
                Text("Search food, restaurants...")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(Theme.Colors.tertiaryLabel)
                Spacer()
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color(.systemBackground))
                    .shadow(color: Color.black.opacity(0.06), radius: 14, y: 4)
            )
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 4)
    }

    // MARK: - Categories
    private var categoriesRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(["All"] + foodCategoryLabels, id: \.self) { cat in
                    Button {
                        hapticFeedback(.light)
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            selectedCategory = cat
                        }
                    } label: {
                        Text(cat)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundColor(selectedCategory == cat ? .white : Theme.Colors.label)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(
                                Capsule()
                                    .fill(selectedCategory == cat ? Theme.Colors.primary : Theme.Colors.creamCard)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
        }
    }

    // MARK: - Listings
    private var listingsStack: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Freshly rescued")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(Theme.Colors.label)
                Spacer()
                HStack(spacing: 4) {
                    Image(systemName: "leaf.fill").font(.system(size: 10, weight: .bold))
                    Text("Near you").font(.system(size: 11, weight: .bold, design: .rounded))
                }
                .foregroundColor(Theme.Colors.primary)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Theme.Colors.primary.opacity(0.1))
                .clipShape(Capsule())
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 14)

            if viewModel.isLoading {
                ForEach(0..<3, id: \.self) { _ in
                    ListingCardSkeleton()
                        .padding(.horizontal, 20)
                        .padding(.bottom, 16)
                }
            } else if filteredListings.isEmpty {
                EmptyListingsView().padding(.top, 40)
            } else {
                ForEach(filteredListings) { listing in
                    ListingCard(listing: listing) { selectedListing = listing }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 16)
                }
            }
        }
    }

    private let foodCategoryLabels = ["Indian", "Italian", "Japanese", "Mexican",
                                       "Asian", "Breakfast", "Lunch", "Dinner",
                                       "Desserts", "Bakery", "Vegan", "Beverages"]
}

// MARK: - Listing Card
struct ListingCard: View {
    let listing: FoodListing
    let onTap: () -> Void
    @State private var pressed = false

    var body: some View {
        Button {
            hapticFeedback(.light)
            onTap()
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                // Food photo
                ZStack(alignment: .bottom) {
                    AsyncImage(url: URL(string: listing.imageURLs.first ?? "")) { phase in
                        switch phase {
                        case .success(let img):
                            img.resizable().aspectRatio(contentMode: .fill)
                        default:
                            ZStack {
                                Theme.Colors.primary.opacity(0.08)
                                Image(systemName: listing.category.icon)
                                    .font(.system(size: 42, weight: .light))
                                    .foregroundColor(Theme.Colors.primary.opacity(0.4))
                            }
                        }
                    }
                    .frame(height: 190)
                    .clipped()

                    HStack(alignment: .bottom) {
                        DietaryTagsRow(tags: Array(listing.dietaryInfo.prefix(2)))
                        Spacer()
                        DiscountBadge(pct: Int(listing.savingsPercentage))
                    }
                    .padding(12)
                }
                .clipShape(RoundedRectangle(cornerRadius: 16))

                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(listing.restaurantName)
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundColor(Theme.Colors.accentMauve)
                            Text(listing.title)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Theme.Colors.secondaryLabel)
                                .lineLimit(1)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 1) {
                            Text("$\(String(format: "%.2f", listing.discountedPrice))")
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                                .foregroundColor(Theme.Colors.primary)
                            Text("$\(String(format: "%.2f", listing.originalPrice))")
                                .font(.system(size: 11))
                                .foregroundColor(Theme.Colors.tertiaryLabel)
                                .strikethrough()
                        }
                    }

                    HStack(spacing: 10) {
                        HStack(spacing: 3) {
                            Image(systemName: "clock").font(.system(size: 10))
                            Text("Pickup \(listing.pickupStartTime.formatted(date: .omitted, time: .shortened))–\(listing.pickupEndTime.formatted(date: .omitted, time: .shortened))").font(.system(size: 11, weight: .medium, design: .rounded))
                        }
                        HStack(spacing: 3) {
                            Image(systemName: "location").font(.system(size: 10))
                            Text("0.5 mi").font(.system(size: 11, weight: .medium, design: .rounded))
                        }
                        Spacer()
                        if listing.quantity <= 3 {
                            HStack(spacing: 3) {
                                Image(systemName: "flame.fill").font(.system(size: 9)).foregroundColor(Theme.Colors.accentMauve)
                                Text("\(listing.quantity) left")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundColor(Theme.Colors.accentMauve)
                            }
                        }
                    }
                    .foregroundColor(Theme.Colors.secondaryLabel)
                }
                .padding(.top, 10)
                .padding(.horizontal, 2)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Theme.Colors.creamCard)
                    .shadow(color: Color.black.opacity(0.07), radius: 10, x: 0, y: 3)
            )
        }
        .buttonStyle(.plain)
        .scaleEffect(pressed ? 0.97 : 1.0)
        .animation(.spring(response: 0.25, dampingFraction: 0.75), value: pressed)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in pressed = true }
                .onEnded   { _ in pressed = false }
        )
        .contextMenu {
            Button(role: .destructive) {
                Task {
                    guard let uid = supabase.auth.currentSession?.user.id.uuidString else { return }
                    try? await supabase.from("reports")
                        .insert([
                            "reporter_id": uid,
                            "listing_id": listing.id,
                            "reason": "inappropriate",
                            "created_at": ISO8601DateFormatter().string(from: Date())
                        ])
                        .execute()
                }
            } label: {
                Label("Report Listing", systemImage: "exclamationmark.triangle")
            }
        }
    }
}

// MARK: - Dietary tag row (extracted to aid type-checking)
private struct DietaryTagsRow: View {
    let tags: [FoodListing.DietaryInfo]
    var body: some View {
        HStack(spacing: 5) {
            ForEach(tags, id: \.self) { tag in
                Text(tag.rawValue)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.black.opacity(0.45), in: Capsule())
            }
        }
    }
}

// MARK: - Discount badge
private struct DiscountBadge: View {
    let pct: Int
    var body: some View {
        Text("\(pct)% off")
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .foregroundColor(.white)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(Theme.Colors.primary, in: Capsule())
    }
}

// MARK: - Skeleton loader
struct ListingCardSkeleton: View {
    @State private var shimmer = false
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            RoundedRectangle(cornerRadius: 16)
                .fill(Theme.Colors.creamCard)
                .frame(height: 190)
            VStack(alignment: .leading, spacing: 8) {
                RoundedRectangle(cornerRadius: 4).fill(Theme.Colors.creamCard).frame(width: 140, height: 14)
                RoundedRectangle(cornerRadius: 4).fill(Theme.Colors.creamCard).frame(width: 100, height: 11)
            }
            .padding(.top, 10)
            .padding(.horizontal, 2)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(shimmer ? Theme.Colors.secondaryBackground.opacity(0.6) : Theme.Colors.creamCard)
        )
        .onAppear {
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { shimmer = true }
        }
    }
}

// MARK: - Empty state
struct EmptyListingsView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "leaf.circle")
                .font(.system(size: 56, weight: .light))
                .foregroundColor(Theme.Colors.primary.opacity(0.4))
            Text("No listings right now")
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .foregroundColor(Theme.Colors.label)
            Text("Check back soon — restaurants post surplus food throughout the day.")
                .font(.system(size: 13))
                .foregroundColor(Theme.Colors.secondaryLabel)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Listing Detail View (sheet)
struct ListingDetailView: View {
    let listing: FoodListing
    @Environment(\.dismiss) var dismiss
    @State private var rating: Int = 0
    @State private var showClaim = false
    @State private var quantity = 1

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    // Hero image
                    ZStack {
                        AsyncImage(url: URL(string: listing.imageURLs.first ?? "")) { phase in
                            switch phase {
                            case .success(let img): img.resizable().aspectRatio(contentMode: .fill)
                            default:
                                ZStack {
                                    Theme.Colors.creamCard
                                    Image(systemName: listing.category.icon)
                                        .font(.system(size: 56, weight: .light))
                                        .foregroundColor(Theme.Colors.primary.opacity(0.4))
                                }
                            }
                        }
                        .frame(height: 240)
                        .clipped()
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .padding(.horizontal, 20)
                    .padding(.top, 16)

                    VStack(alignment: .leading, spacing: 0) {
                        Text(listing.restaurantName)
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundColor(Theme.Colors.accentMauve)
                            .padding(.top, 18)

                        Text(listing.title)
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundColor(Theme.Colors.label)
                            .padding(.top, 4)

                        HStack(spacing: 6) {
                            ForEach(listing.dietaryInfo.prefix(3), id: \.self) { tag in
                                Text(tag.rawValue)
                                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                                    .foregroundColor(Theme.Colors.primary)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(Theme.Colors.primary.opacity(0.1)))
                            }
                        }
                        .padding(.top, 10)

                        Text(listing.description)
                            .font(.system(size: 14))
                            .foregroundColor(Theme.Colors.secondaryLabel)
                            .lineSpacing(3)
                            .padding(.top, 12)

                        HStack(alignment: .firstTextBaseline) {
                            Text(listing.isFree ? "Free" : "$\(String(format: "%.2f", listing.discountedPrice))")
                                .font(.system(size: 32, weight: .bold, design: .rounded))
                                .foregroundColor(Theme.Colors.primary)
                            if listing.originalPrice > listing.discountedPrice && !listing.isFree {
                                Text("$\(String(format: "%.2f", listing.originalPrice))")
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundColor(Theme.Colors.tertiaryLabel)
                                    .strikethrough()
                                    .padding(.leading, 4)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("Pickup by").font(.system(size: 11)).foregroundColor(Theme.Colors.secondaryLabel)
                                Text(listing.pickupEndTime.formatted(date: .omitted, time: .shortened)).font(.system(size: 14, weight: .bold, design: .rounded)).foregroundColor(Theme.Colors.label)
                            }
                        }
                        .padding(.top, 16)

                        HStack(spacing: 10) {
                            Image(systemName: "leaf.fill").font(.system(size: 16)).foregroundColor(Theme.Colors.accentMauve)
                            Text("Saves ~0.8 kg CO₂ and keeps this meal out of landfill.")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(Theme.Colors.accentMauve)
                        }
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Theme.Colors.accentMauve.opacity(0.08)))
                        .padding(.top, 14)

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Rate this listing")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(Theme.Colors.secondaryLabel)
                            PeekRating(value: $rating, count: 5)
                        }
                        .padding(.top, 18)

                        PrimaryButton(listing.isFree ? "Claim for free" : "Reserve now · $\(String(format: "%.2f", listing.discountedPrice))") {
                            hapticFeedback(.light)
                            showClaim = true
                        }
                        .disabled(listing.availableQuantity < 1)
                        .padding(.top, 20)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 40)
                }
            }
            .background(Theme.Colors.pageBackground)
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showClaim) {
                ClaimListingSheet(onReserved: { dismiss() }, listing: listing, selectedQuantity: $quantity)
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") { dismiss() }.foregroundColor(Theme.Colors.primary)
                }
            }
        }
    }
}

// MARK: - Notifications View
// §4.5.4: Push notification preferences — explicit opt-in required.
struct NotificationsView: View {
    @Environment(\.dismiss) var dismiss
    @State private var permissionStatus: UNAuthorizationStatus = .notDetermined
    @State private var orderUpdates    = true
    @State private var newListingsNearby = true
    @State private var marketingOffers  = false
    @State private var reminders        = true

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    permissionCard.padding(.top, 16)
                    if permissionStatus == .authorized || permissionStatus == .provisional {
                        preferencesSection
                    }
                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
            .background(Theme.Colors.pageBackground)
            .navigationTitle("Notifications")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }.foregroundColor(Theme.Colors.primary)
                }
            }
            .task { await refreshPermissionStatus() }
        }
    }

    private var permissionCard: some View {
        VStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(permissionStatus == .authorized ? Theme.Colors.primary.opacity(0.1) : Color(.systemGray5))
                    .frame(width: 64, height: 64)
                Image(systemName: permissionStatus == .authorized ? "bell.fill" : "bell.slash.fill")
                    .font(.system(size: 26))
                    .foregroundColor(permissionStatus == .authorized ? Theme.Colors.primary : Theme.Colors.secondaryLabel)
            }
            VStack(spacing: 5) {
                Text(permissionStatus == .authorized ? "Notifications are on" : "Turn on notifications")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(Theme.Colors.label)
                Text(permissionStatus == .authorized
                     ? "You'll be notified about order updates and listings near you."
                     : "Stay updated when your order is ready and new deals drop nearby.")
                    .font(.system(size: 13))
                    .foregroundColor(Theme.Colors.secondaryLabel)
                    .multilineTextAlignment(.center)
            }
            if permissionStatus == .notDetermined {
                Button { Task { await requestPermission() } } label: {
                    Text("Enable notifications")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity).frame(height: 48)
                        .background(Theme.Colors.primary)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            } else if permissionStatus == .denied {
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                } label: {
                    Text("Open settings")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(Theme.Colors.primary)
                        .frame(maxWidth: .infinity).frame(height: 48)
                        .background(Theme.Colors.primary.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }
        }
        .padding(18)
        .background(Theme.Colors.creamCard)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: Color.black.opacity(0.05), radius: 8, y: 2)
    }

    private var preferencesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("What to notify me about")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(Theme.Colors.secondaryLabel)
                .tracking(0.5)
                .padding(.horizontal, 2)
            VStack(spacing: 0) {
                notifRow(icon: "bag.fill", iconColor: Theme.Colors.primary,
                         title: "Order updates", subtitle: "Ready for pickup, confirmed", value: $orderUpdates)
                Divider().padding(.leading, 60)
                notifRow(icon: "location.fill", iconColor: Theme.Colors.accentMauve,
                         title: "Nearby listings", subtitle: "New surplus food posted close to you", value: $newListingsNearby)
                Divider().padding(.leading, 60)
                notifRow(icon: "clock.fill", iconColor: Color(hex: "5856D6"),
                         title: "Pickup reminders", subtitle: "Reminded before your window closes", value: $reminders)
                Divider().padding(.leading, 60)
                notifRow(icon: "tag.fill", iconColor: Color(hex: "FF9500"),
                         title: "Deals & promotions", subtitle: "Special offers from restaurants", value: $marketingOffers)
            }
            .background(Theme.Colors.creamCard)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: Color.black.opacity(0.05), radius: 8, y: 2)

            Text("Manage these in Settings → Notifications → RePlate.")
                .font(.system(size: 11))
                .foregroundColor(Theme.Colors.tertiaryLabel)
                .padding(.horizontal, 2)
        }
    }

    private func notifRow(icon: String, iconColor: Color, title: String, subtitle: String, value: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 9)
                    .fill(iconColor.opacity(0.1))
                    .frame(width: 36, height: 36)
                Image(systemName: icon).font(.system(size: 15)).foregroundColor(iconColor)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 14, weight: .semibold, design: .rounded)).foregroundColor(Theme.Colors.label)
                Text(subtitle).font(.system(size: 11)).foregroundColor(Theme.Colors.secondaryLabel)
            }
            Spacer()
            Toggle("", isOn: value).labelsHidden().tint(Theme.Colors.primary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private func refreshPermissionStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        permissionStatus = settings.authorizationStatus
    }
    private func requestPermission() async {
        do {
            let granted = try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
            permissionStatus = granted ? .authorized : .denied
        } catch { permissionStatus = .denied }
    }
}
