import SwiftUI

struct SearchView: View {
    @StateObject private var listingService = ListingService.shared
    @State private var query = ""
    @State private var selectedCategory: FoodCategory?
    @State private var maxDistance: Double = 5000
    @State private var maxPrice: Double = 50
    @State private var isFreeOnly = false
    @State private var results: [Listing] = []
    @State private var isSearching = false
    @State private var showFilters = false
    @State private var selectedListing: Listing?

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                searchHeader
                if !query.isEmpty {
                    if isSearching {
                        loadingView.padding(.top, 32)
                    } else if results.isEmpty {
                        emptyResultsView.padding(.top, 60)
                    } else {
                        resultsSection.padding(.top, 24)
                    }
                } else {
                    categoriesSection.padding(.top, 28)
                }
            }
            .padding(.bottom, 100)
        }
        .background(Color.rBackground)
        .safeAreaInset(edge: .top, spacing: 0) {
            Color.clear.frame(height: 0).background(Color.rBackground)
        }
        .navigationBarHidden(true)
        .sheet(item: $selectedListing) { listing in ListingDetailView(listing: listing) }
        .sheet(isPresented: $showFilters) {
            FilterSheetView(
                selectedCategory: $selectedCategory,
                maxDistance: $maxDistance,
                maxPrice: $maxPrice,
                isFreeOnly: $isFreeOnly
            ) { Task { await search() } }
        }
    }

    // MARK: - Cream Header (matches HomeView style)
    private var searchHeader: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("DISCOVER")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.rTextSecondary)
                        .tracking(1.4)
                    Text("Find Rescued Food")
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundColor(.rTextPrimary)
                }
                Spacer()
                Button {
                    Haptics.impact(.light)
                    showFilters = true
                } label: {
                    ZStack(alignment: .topTrailing) {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.rCard)
                            .frame(width: 40, height: 40)
                            .rShadow()
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 16))
                            .foregroundColor(.rOlive)
                            .frame(width: 40, height: 40)
                        if selectedCategory != nil || isFreeOnly {
                            Circle().fill(Color.rMauve)
                                .frame(width: 8, height: 8)
                                .offset(x: 1, y: -1)
                        }
                    }
                }
            }

            // Inline search bar
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.rOlive)
                TextField("Search food, restaurants…", text: $query)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(.rTextPrimary)
                    .submitLabel(.search)
                    .onSubmit { Task { await search() } }
                    .onChange(of: query) { if query.isEmpty { results = [] } }
                if !query.isEmpty {
                    Button { query = ""; results = [] } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 15))
                            .foregroundColor(.rTextSecondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(Color.rCard, in: RoundedRectangle(cornerRadius: RRadius.md))
            .shadow(color: Color.black.opacity(0.06), radius: 8, y: 2)
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 16)
    }

    // MARK: - Categories Grid
    private var categoriesSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Browse by Category")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(Color(.label))
                Spacer()
            }
            .padding(.horizontal, 20)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                ForEach(searchCategoryItems, id: \.label) { cat in
                    Button {
                        Haptics.impact(.light)
                        selectedCategory = FoodCategory(rawValue: cat.label)
                        query = cat.label
                        Task { await search() }
                    } label: {
                        VStack(spacing: 8) {
                            Image(systemName: cat.icon)
                                .font(.system(size: 26, weight: .semibold))
                                .foregroundColor(.rOlive)
                                .frame(height: 30)
                            Text(cat.label)
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundColor(Color(.label))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 88)
                        .background(
                            RoundedRectangle(cornerRadius: 20)
                                .fill(Color.rOlive.opacity(0.10))
                                .shadow(color: Color.black.opacity(0.04), radius: 6, y: 3)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
        }
    }

    // MARK: - Loading
    private var loadingView: some View {
        VStack(spacing: 20) {
            ForEach(0..<3, id: \.self) { _ in
                ListingCardSkeleton().padding(.horizontal, 20)
            }
        }
    }

    // MARK: - Empty
    private var emptyResultsView: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle().fill(Color.rOlive.opacity(0.1)).frame(width: 100, height: 100)
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 44, weight: .medium))
                    .foregroundColor(Color.rOlive.opacity(0.5))
            }
            VStack(spacing: 8) {
                Text("No Results Found")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(Color(.label))
                Text("Try adjusting your search or filters")
                    .font(.system(size: 15))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.horizontal, 40)
    }

    // MARK: - Results
    private var resultsSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("\(results.count) Results")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(Color(.label))
                .padding(.horizontal, 20)
                .padding(.bottom, 16)

            VStack(spacing: 28) {
                ForEach(results) { listing in
                    HomeListingCard(listing: listing) { selectedListing = listing }
                }
            }
            .padding(.horizontal, 20)
        }
    }

    private func search() async {
        isSearching = true
        results = await listingService.search(
            query: query, category: selectedCategory,
            maxDistance: maxDistance, maxPrice: isFreeOnly ? 0 : maxPrice
        )
        isSearching = false
    }

    // MARK: - Category data
    private let searchCategoryItems: [(icon: String, label: String)] = [
        ("flame.fill",                        "Indian"),
        ("fork.knife",                        "Italian"),
        ("leaf.fill",                         "Mexican"),
        ("fish.fill",                         "Japanese"),
        ("fork.knife.circle.fill",            "Asian"),
        ("flame.circle.fill",                 "Korean"),
        ("takeoutbag.and.cup.and.straw.fill", "Chinese"),
        ("leaf.circle.fill",                  "Thai"),
        ("sun.horizon.fill",                  "Mediterranean"),
        ("cart.fill",                         "American"),
        ("sunrise.fill",                      "Breakfast"),
        ("sun.max.fill",                      "Lunch"),
        ("moon.stars.fill",                   "Dinner"),
        ("popcorn.fill",                      "Snacks"),
        ("birthday.cake.fill",                "Desserts"),
        ("storefront.fill",                   "Bakery"),
        ("carrot.fill",                       "Produce"),
        ("mug.fill",                          "Beverages"),
        ("bag.fill",                          "Meals"),
    ]
}

// MARK: - Filter Sheet (shared with HomeView)
struct FilterSheetView: View {
    @Binding var selectedCategory: FoodCategory?
    @Binding var maxDistance: Double
    @Binding var maxPrice: Double
    @Binding var isFreeOnly: Bool
    let onApply: () -> Void
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: RSpace.lg) {
                    VStack(alignment: .leading, spacing: RSpace.sm) {
                        Text("Category").font(RFont.headline).foregroundColor(Color(.label))
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: RSpace.xs) {
                            ForEach(FoodCategory.allCases, id: \.self) { cat in
                                let sel = selectedCategory == cat
                                Button(action: { selectedCategory = sel ? nil : cat }) {
                                    VStack(spacing: 4) {
                                        Image(systemName: sfSymbol(cat))
                                            .font(.system(size: 18, weight: .semibold))
                                            .foregroundColor(sel ? .white : .rPrimaryStart)
                                        Text(cat.rawValue).font(RFont.caption2)
                                            .foregroundColor(sel ? .white : Color(.label))
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(sel ? AnyShapeStyle(Color.rOlive) : AnyShapeStyle(Color.rOlive.opacity(0.10)))
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Divider()

                    VStack(alignment: .leading, spacing: RSpace.xs) {
                        HStack {
                            Text("Distance").font(RFont.headline).foregroundColor(Color(.label))
                            Spacer()
                            Text(maxDistance < 1000 ? "\(Int(maxDistance))m" : String(format: "%.1fkm", maxDistance/1000))
                                .font(RFont.footnote).foregroundColor(.rOlive)
                        }
                        Slider(value: $maxDistance, in: 500...10000, step: 500).tint(.rOlive)
                    }

                    Divider()

                    VStack(alignment: .leading, spacing: RSpace.xs) {
                        HStack {
                            Text("Max Price").font(RFont.headline).foregroundColor(Color(.label))
                            Spacer()
                            Text(isFreeOnly ? "Free only" : "Up to \(maxPrice.currencyFormatted)")
                                .font(RFont.footnote).foregroundColor(.rOlive)
                        }
                        Toggle("Free items only", isOn: $isFreeOnly).tint(.rOlive)
                        if !isFreeOnly {
                            Slider(value: $maxPrice, in: 1...100, step: 1).tint(.rOlive)
                        }
                    }

                    RPrimaryButton("Apply Filters") { onApply(); dismiss() }
                }
                .padding(RSpace.lg)
            }
            .background(Color.rBackground)
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Reset") { selectedCategory = nil; maxDistance = 5000; maxPrice = 50; isFreeOnly = false }
                        .foregroundColor(.rOlive)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }.foregroundColor(.rOlive)
                }
            }
        }
    }

    private func sfSymbol(_ category: FoodCategory) -> String {
        switch category {
        case .bakery:    return "birthday.cake.fill"
        case .pizza:     return "flame.fill"
        case .sushi:     return "fish.fill"
        case .salads:    return "leaf.circle.fill"
        case .burgers:   return "takeoutbag.and.cup.and.straw.fill"
        case .asian:     return "bowl.fill"
        case .italian:   return "fork.knife.circle.fill"
        case .mexican:   return "leaf.arrow.circlepath"
        case .vegan:     return "carrot"
        case .desserts:  return "birthday.cake"
        case .beverages: return "cup.and.saucer"
        case .other:     return "fork.knife"
        }
    }
}
