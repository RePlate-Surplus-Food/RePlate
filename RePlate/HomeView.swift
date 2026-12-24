//
//  HomeView.swift
//  RePlate
//
//  Created by Jyotika Sadani on 5/26/26.
//  Redesigned: cream/olive palette, no gradient headers, animated search + expandable FAB.
//

import SwiftUI
import MapKit
import Supabase

struct HomeView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var viewModel = HomeViewModel()
    @ObservedObject private var locationService = LocationService.shared
    @State private var reportMessage: String?
    @State private var selectedListing: FoodListing?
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
                OliveHeader(title: headerTitle,
                            caption: locationService.locationString.isEmpty ? "Today's surplus"
                                                                            : locationService.locationString)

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

            if FeatureFlags.aiAssistant {
                AnimatedFAB(icon: "sparkles", label: "AI pick") {
                    hapticFeedback(.medium)
                    showAIAssistant = true
                }
                .padding(.trailing, 20)
                .padding(.bottom, 90)
            }
        }
        .alert("Report", isPresented: Binding(get: { reportMessage != nil },
                                              set: { if !$0 { reportMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(reportMessage ?? "")
        }
        .sheet(item: $selectedListing, onDismiss: { Task { await viewModel.loadListings() } }) { ListingDetailView(listing: $0) }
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
    /// Set when a visitor without an account is looking.
    let onSignIn: (() -> Void)?

    init(listing: FoodListing, onSignIn: (() -> Void)? = nil) {
        self.listing = listing
        self.onSignIn = onSignIn
    }

    @Environment(\.dismiss) var dismiss
    @State private var reportMessage: String?
    @State private var confirmBlock = false
    @State private var showClaim = false
    @State private var quantity = 1

    private var address: String { listing.restaurant?.address ?? "" }
    private var soldOut: Bool { listing.availableQuantity < 1 }

    private var actionTitle: String {
        if onSignIn != nil { return "Sign in to reserve" }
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

                        Text("Rescuing this keeps about 2.5 kg of CO₂ out of the air per meal.")
                            .font(.system(size: 15))
                            .foregroundColor(Theme.Colors.secondaryLabel)

                        safetyActions
                            .padding(.top, 8)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 24)
                }
            }
            .safeAreaInset(edge: .bottom) {
                OliveButton(title: actionTitle, enabled: !soldOut || onSignIn != nil) {
                    if let onSignIn { onSignIn() } else { showClaim = true }
                }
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
            .alert("Report", isPresented: Binding(get: { reportMessage != nil },
                                                  set: { if !$0 { reportMessage = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(reportMessage ?? "")
            }
            .alert("Block \(listing.restaurantName)?", isPresented: $confirmBlock) {
                Button("Block", role: .destructive) {
                    BlockList.set(listing.restaurantId, blocked: true)
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("You won't see their food any more. You can undo this in Settings.")
            }
        }
    }

    // Guideline 1.2: a visible way to report content and block who posted it
    @ViewBuilder
    private var safetyActions: some View {
        if onSignIn != nil {
            Text("To report this listing, email replateog@gmail.com.")
                .font(.system(size: 13))
                .foregroundColor(Theme.Colors.secondaryLabel)
                .textSelection(.enabled)
        } else {
            HStack(spacing: 20) {
                Button {
                    Task {
                        reportMessage = await ReportStore.send(type: "listing", targetId: listing.id,
                                                               reason: "inappropriate")
                            ? "Thanks. Our team will review this listing."
                            : "Your report couldn't be sent. Email replateog@gmail.com instead."
                    }
                } label: {
                    Label("Report listing", systemImage: "exclamationmark.triangle")
                }
                Button { confirmBlock = true } label: {
                    Label("Block restaurant", systemImage: "hand.raised")
                }
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(Theme.Colors.secondaryLabel)
            .frame(minHeight: 44)
        }
    }
}

