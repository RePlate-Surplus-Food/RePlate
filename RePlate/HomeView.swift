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
    @State private var reportMessage: String?
    @State private var selectedListing: FoodListing?
    @State private var showNotifications = false
    @State private var showAIAssistant = false
    @State private var selectedCategory: String = "All"

    private var openListings: [FoodListing] {
        viewModel.listings.filter { $0.availableQuantity > 0 }
    }

    /// "All" and "Free", then only the categories that have food right now.
    private var categories: [String] {
        var seen: [String] = []
        for listing in openListings where !seen.contains(listing.category.rawValue) {
            seen.append(listing.category.rawValue)
        }
        return ["All", "Free"] + seen
    }

    private var shown: [FoodListing] {
        switch selectedCategory {
        case "All":  return openListings
        case "Free": return openListings.filter(\.isFree)
        default:     return openListings.filter { $0.category.rawValue == selectedCategory }
        }
    }

    private var headerTitle: String {
        if viewModel.isLoading { return "Finding meals…" }
        let count = openListings.count
        return "\(count) \(count == 1 ? "meal" : "meals") to rescue"
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            VStack(spacing: 0) {
                OliveHeader(title: headerTitle, caption: locationService.locationString) {
                    OliveIconButton(icon: "bell", label: "Notifications") { showNotifications = true }
                }

                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 12) {
                        categoriesRow
                        listingsStack
                    }
                    .padding(.bottom, 150)
                }
                .refreshable { await viewModel.refreshListings() }
            }
            .oliveScreen()
            .task { await viewModel.loadListings() }

            AnimatedFAB(
                icon: appState.currentUser?.accountType == .restaurant ? "plus" : "sparkles",
                label: appState.currentUser?.accountType == .restaurant ? "Post surplus" : "AI pick"
            ) {
                hapticFeedback(.medium)
                showAIAssistant = true
            }
            .padding(.trailing, 20)
            .padding(.bottom, 90)
        }
        .alert("Report", isPresented: Binding(get: { reportMessage != nil },
                                              set: { if !$0 { reportMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(reportMessage ?? "")
        }
        .sheet(item: $selectedListing, onDismiss: { Task { await viewModel.loadListings() } }) { ListingDetailView(listing: $0) }
        .sheet(isPresented: $showNotifications) { NotificationsView() }
        .sheet(isPresented: $showAIAssistant) {
            AIAssistantView().environmentObject(appState)
        }
    }

    // MARK: - Categories
    private var categoriesRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(categories, id: \.self) { category in
                    OliveChip(label: category, selected: selectedCategory == category) {
                        withAnimation(Theme.Animation.spring) { selectedCategory = category }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 4)
        }
    }

    // MARK: - Listings
    @ViewBuilder
    private var listingsStack: some View {
        if viewModel.isLoading {
            ForEach(0..<2, id: \.self) { _ in
                ListingCardSkeleton().padding(.horizontal, 20)
            }
        } else if let featured = shown.first {
            card(featured, compact: false)
                .padding(.horizontal, 20)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                ForEach(shown.dropFirst()) { card($0, compact: true) }
            }
            .padding(.horizontal, 20)
        } else {
            OliveEmptyState(
                title: "Nothing here right now",
                message: "New surplus is posted through the day.",
                actionTitle: selectedCategory == "All" ? nil : "Show all meals",
                action: { selectedCategory = "All" }
            )
        }
    }

    private func card(_ listing: FoodListing, compact: Bool) -> some View {
        OliveFoodCard(listing: listing, compact: compact) { selectedListing = listing }
            .contextMenu {
                Button(role: .destructive) { report(listing) } label: {
                    Label("Report Listing", systemImage: "exclamationmark.triangle")
                }
            }
    }

    private func report(_ listing: FoodListing) {
        Task {
            reportMessage = await ReportStore.send(type: "listing", targetId: listing.id, reason: "inappropriate")
                ? "Thanks. Our team will review this listing."
                : "Your report couldn't be sent. Email replateog@gmail.com instead."
        }
    }
}

// MARK: - Skeleton loader
struct ListingCardSkeleton: View {
    @State private var shimmer = false
    var body: some View {
        RoundedRectangle(cornerRadius: 34, style: .continuous)
            .fill(Theme.Colors.creamCard)
            .aspectRatio(4.0 / 3.6, contentMode: .fit)
            .opacity(shimmer ? 0.6 : 1)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { shimmer = true }
            }
    }
}

// MARK: - Listing Detail View (sheet)
struct ListingDetailView: View {
    let listing: FoodListing
    @Environment(\.dismiss) var dismiss
    @State private var rating: Int = 0
    @State private var showClaim = false
    @State private var quantity = 1

    private var address: String { listing.restaurant?.address ?? "" }
    private var soldOut: Bool { listing.availableQuantity < 1 }

    private var actionTitle: String {
        if soldOut { return "All claimed for today" }
        return listing.isFree ? "Reserve for free" : "Reserve · \(listing.priceText)"
    }

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    Color.clear
                        .aspectRatio(4.0 / 3.0, contentMode: .fit)
                        .overlay { OlivePhoto(url: listing.imageURLs.first, icon: listing.category.icon, iconSize: 56) }
                        .clipped()

                    VStack(alignment: .leading, spacing: 12) {
                        Text(listing.title)
                            .font(Theme.display(28))
                            .foregroundColor(Theme.Colors.label)

                        Text(address.isEmpty ? listing.restaurantName : "\(listing.restaurantName) · \(address)")
                            .font(.system(size: 17))
                            .foregroundColor(Theme.Colors.secondaryLabel)

                        HStack(spacing: 12) {
                            Text(listing.priceText)
                                .font(Theme.display(28, .semibold))
                                .foregroundColor(Theme.Colors.label)
                            if listing.originalPrice > listing.discountedPrice && !listing.isFree {
                                Text(String(format: "$%.2f", listing.originalPrice))
                                    .font(.system(size: 15))
                                    .foregroundColor(Theme.Colors.secondaryLabel)
                                    .strikethrough()
                            }
                            if let off = listing.offText {
                                Text(off)
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(Theme.Colors.onMint)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 4)
                                    .background(Theme.Colors.mint, in: Capsule())
                            }
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Pick up")
                                .font(.system(size: 13))
                                .foregroundColor(Theme.Colors.secondaryLabel)
                            Text(listing.pickupText)
                                .font(Theme.display(17, .semibold))
                                .foregroundColor(Theme.Colors.label)
                            Text("\(listing.availableQuantity) left")
                                .font(.system(size: 15))
                                .foregroundColor(Theme.Colors.secondaryLabel)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .oliveCard()
                        .padding(.top, 8)

                        Text(listing.description)
                            .font(.system(size: 17))
                            .foregroundColor(Theme.Colors.label)

                        if !listing.dietaryInfo.isEmpty {
                            HStack(spacing: 8) {
                                ForEach(listing.dietaryInfo.prefix(3), id: \.self) { tag in
                                    Text(tag.rawValue)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(Theme.Colors.label)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 4)
                                        .background(Theme.Colors.sand, in: Capsule())
                                }
                            }
                        }

                        Text("Rescuing this keeps about 0.8 kg of CO₂ out of the air per meal.")
                            .font(.system(size: 15))
                            .foregroundColor(Theme.Colors.secondaryLabel)

                        HStack {
                            Text("Rate this listing")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(Theme.Colors.label)
                            Spacer()
                            PeekRating(value: $rating, count: 5)
                        }
                        .padding(.top, 8)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 24)
                }
            }
            .safeAreaInset(edge: .bottom) {
                OliveButton(title: actionTitle, enabled: !soldOut) { showClaim = true }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(Theme.Colors.pageBackground)
            }
            .background(Theme.Colors.pageBackground)
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showClaim) {
                ClaimListingSheet(onReserved: { dismiss() }, listing: listing, selectedQuantity: $quantity)
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") { dismiss() }.foregroundColor(Theme.Colors.primaryLight)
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
    @AppStorage("notify.orders")    private var orderUpdates      = true
    @AppStorage("notify.nearby")    private var newListingsNearby = true
    @AppStorage("notify.marketing") private var marketingOffers   = false
    @AppStorage("notify.reminders") private var reminders         = true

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
                    .fill(permissionStatus == .authorized ? Theme.Colors.primary.opacity(0.1) : Theme.Colors.sand.opacity(0.6))
                    .frame(width: 64, height: 64)
                Image(systemName: permissionStatus == .authorized ? "bell.fill" : "bell.slash.fill")
                    .font(.system(size: 26))
                    .foregroundColor(permissionStatus == .authorized ? Theme.Colors.primary : Theme.Colors.secondaryLabel)
            }
            VStack(spacing: 5) {
                Text(permissionStatus == .authorized ? "Notifications are on" : "Turn on notifications")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(Theme.Colors.label)
                Text(permissionStatus == .authorized
                     ? "Olive has permission to notify you."
                     : "Stay updated when your order is ready and new deals drop nearby.")
                    .font(.system(size: 13))
                    .foregroundColor(Theme.Colors.secondaryLabel)
                    .multilineTextAlignment(.center)
            }
            if permissionStatus == .notDetermined {
                Button { Task { await requestPermission() } } label: {
                    Text("Enable notifications")
                        .font(.system(size: 15, weight: .bold))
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
                        .font(.system(size: 15, weight: .bold))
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
                .font(.system(size: 12, weight: .bold))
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

            Text("Olive doesn't send alerts yet. Your choices are saved on this phone for when it does.")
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
                Text(title).font(.system(size: 14, weight: .semibold)).foregroundColor(Theme.Colors.label)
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
