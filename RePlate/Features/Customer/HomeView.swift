import SwiftUI

struct HomeView: View {
    var onSearch: () -> Void = {}
    @StateObject private var listingService = ListingService.shared
    @StateObject private var auth           = AuthService.shared
    @State private var selectedListing: Listing?
    @State private var showNotifications    = false
    @State private var selectedCategory: String?

    var filteredListings: [Listing] {
        guard let cat = selectedCategory else { return listingService.nearbyListings }
        return listingService.nearbyListings.filter {
            $0.category.rawValue.lowercased() == cat.lowercased()
        }
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 0) {
                    topBar
                    statRow
                    categoriesRow
                    listingsSection
                }
                .padding(.bottom, 110)
            }
            .background(Color.rBackground)
            .safeAreaInset(edge: .top, spacing: 0) {
                Color.clear.frame(height: 0).background(Color.rBackground)
            }
            .refreshable { await listingService.fetchNearbyListings() }
            .task { await listingService.fetchNearbyListings() }

            AnimatedFAB(icon: "sparkles", label: "AI Pick") {
                Haptics.impact(.medium)
            }
            .padding(.trailing, 20)
            .padding(.bottom, 100)
        }
        .sheet(item: $selectedListing) { ListingDetailView(listing: $0) }
        .sheet(isPresented: $showNotifications) { NotificationsView() }
    }

    // MARK: - Top Bar
    private var topBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("YOUR LOCATION")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(.rTextSecondary)
                    .tracking(1.4)
                HStack(spacing: 4) {
                    Image(systemName: "location.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.rOlive)
                    Text("San Francisco, CA")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(.rTextPrimary)
                }
            }
            Spacer()
            Button { Haptics.impact(.light); showNotifications = true } label: {
                ZStack(alignment: .topTrailing) {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.rCard)
                        .frame(width: 40, height: 40)
                        .rShadow()
                    Image(systemName: "bell.fill")
                        .font(.system(size: 16))
                        .foregroundColor(.rTextPrimary)
                        .frame(width: 40, height: 40)
                    Circle()
                        .fill(Color.rMauve)
                        .frame(width: 8, height: 8)
                        .offset(x: 1, y: -1)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 20)
    }

    // MARK: - Stat + Search
    private var statRow: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(listingService.isLoading ? "--" : "\(filteredListings.count)")
                    .font(.system(size: 40, weight: .heavy, design: .rounded))
                    .foregroundColor(.rOlive)
                    .contentTransition(.numericText())
                Text("meals available near you")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(.rTextSecondary)
                    .padding(.leading, 2)
                    .padding(.bottom, 4)
            }
            Button { Haptics.impact(.light); onSearch() } label: {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.rOlive)
                    Text("Search restaurants or dishes…")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundColor(.rTextSecondary)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .frame(height: 48)
                .background(Color.rCard, in: Capsule())
                .rShadow()
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }

    // MARK: - Categories
    private var categoriesRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(["All"] + homeCategoryLabels, id: \.self) { cat in
                    let isSelected = (cat == "All") ? selectedCategory == nil : selectedCategory == cat
                    Button {
                        Haptics.selection()
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            selectedCategory = (cat == "All") ? nil : (isSelected ? nil : cat)
                        }
                    } label: {
                        Text(cat)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundColor(isSelected ? .white : .rTextPrimary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(isSelected ? Color.rOlive : Color.rCard))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
        }
    }

    // MARK: - Listings
    private var listingsSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Freshly rescued")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(.rTextPrimary)
                Spacer()
                HStack(spacing: 4) {
                    Image(systemName: "leaf.fill").font(.system(size: 10, weight: .bold))
                    Text("Near you").font(.system(size: 11, weight: .bold, design: .rounded))
                }
                .foregroundColor(.rOlive)
                .padding(.horizontal, 9).padding(.vertical, 4)
                .background(Color.rOlive.opacity(0.1), in: Capsule())
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 14)

            if listingService.isLoading {
                ForEach(0..<3, id: \.self) { _ in
                    ListingCardSkeleton()
                        .padding(.horizontal, 20)
                        .padding(.bottom, 16)
                }
            } else if filteredListings.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "leaf.circle")
                        .font(.system(size: 56, weight: .light))
                        .foregroundColor(.rOlive.opacity(0.4))
                    Text("No listings right now")
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .foregroundColor(.rTextPrimary)
                    Text("Check back soon — restaurants post surplus food throughout the day.")
                        .font(.system(size: 13))
                        .foregroundColor(.rTextSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 40)
            } else {
                VStack(spacing: 16) {
                    ForEach(filteredListings) { listing in
                        HomeListingCard(listing: listing) { selectedListing = listing }
                            .padding(.horizontal, 20)
                    }
                }
                .padding(.bottom, 12)
            }
        }
    }

    private let homeCategoryLabels = [
        "Bakery", "Pizza", "Sushi", "Salads", "Burgers",
        "Asian", "Italian", "Mexican", "Vegan", "Desserts", "Beverages"
    ]
}

// MARK: - Home Listing Card
struct HomeListingCard: View {
    let listing: Listing
    let onTap: () -> Void
    @State private var pressed = false

    var body: some View {
        Button { Haptics.impact(.light); onTap() } label: {
            VStack(alignment: .leading, spacing: 0) {
                // Food photo
                ZStack(alignment: .bottom) {
                    listingPhoto
                    HStack(alignment: .bottom) {
                        HomeDietaryTags(tags: listing.tags)
                        Spacer()
                        HomeDiscountBadge(pct: listing.discountPercentage, isFree: listing.isFree)
                    }
                    .padding(12)
                }
                .clipShape(RoundedRectangle(cornerRadius: 16))

                // Info
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(listing.restaurantName)
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundColor(.rMauve)
                            Text(listing.title)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.rTextSecondary)
                                .lineLimit(1)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 1) {
                            Text(listing.isFree ? "Free" : listing.discountedPrice.currencyFormatted)
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                                .foregroundColor(.rOlive)
                            if !listing.isFree {
                                Text(listing.originalPrice.currencyFormatted)
                                    .font(.system(size: 11))
                                    .foregroundColor(.rTextSecondary)
                                    .strikethrough()
                            }
                        }
                    }
                    HStack(spacing: 10) {
                        HStack(spacing: 3) {
                            Image(systemName: "clock").font(.system(size: 10))
                            Text(listing.pickupWindowFormatted)
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .lineLimit(1)
                        }
                        HStack(spacing: 3) {
                            Image(systemName: "location").font(.system(size: 10))
                            Text(listing.distanceFormatted)
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                        }
                        Spacer()
                        if listing.isAlmostGone {
                            HStack(spacing: 3) {
                                Image(systemName: "flame.fill").font(.system(size: 9))
                                Text("\(listing.remainingQuantity) left")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                            }
                            .foregroundColor(.rMauve)
                        }
                    }
                    .foregroundColor(.rTextSecondary)
                }
                .padding(.top, 10)
                .padding(.horizontal, 2)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.rCard)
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
    }

    private var listingPhoto: some View {
        Group {
            if listing.imageURLs.isEmpty {
                ZStack {
                    LinearGradient(colors: [Color.rOlive.opacity(0.22), Color.rMauve.opacity(0.12)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                    Text(listing.category.icon).font(.system(size: 52))
                }
            } else {
                AsyncImage(url: URL(string: listing.imageURLs[0])) { phase in
                    switch phase {
                    case .success(let img): img.resizable().scaledToFill()
                    default: Color.rSurface.shimmer()
                    }
                }
            }
        }
        .frame(height: 170)
        .clipped()
    }
}

// Extracted sub-views to aid Swift type-checker
private struct HomeDietaryTags: View {
    let tags: [String]
    var body: some View {
        HStack(spacing: 5) {
            ForEach(tags.prefix(2), id: \.self) { tag in
                Text(tag)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(.black.opacity(0.40), in: Capsule())
            }
        }
    }
}

private struct HomeDiscountBadge: View {
    let pct: Int
    let isFree: Bool
    var body: some View {
        Text(isFree ? "FREE" : "\(pct)% off")
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .foregroundColor(.white)
            .padding(.horizontal, 9).padding(.vertical, 4)
            .background(Color.rOlive, in: Capsule())
    }
}
