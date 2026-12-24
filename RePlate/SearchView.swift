//
//  SearchView.swift
//  RePlate
//
//  Created by Jyotika Sadani on 5/26/26.
//

import SwiftUI

struct SearchView: View {
    @StateObject private var viewModel = HomeViewModel()
    @State private var selectedListing: FoodListing?
    @State private var query = ""
    @State private var freeOnly = false
    @State private var diet: FoodListing.DietaryInfo?
    @State private var recent: [String] = []

    private var open: [FoodListing] {
        viewModel.listings.filter { $0.availableQuantity > 0 }
    }

    private var categories: [String] {
        var seen: [String] = []
        for listing in open where !seen.contains(listing.category.rawValue) {
            seen.append(listing.category.rawValue)
        }
        return seen
    }

    private var trimmed: String { query.trimmingCharacters(in: .whitespaces).lowercased() }
    private var filtering: Bool { !trimmed.isEmpty || freeOnly || diet != nil }

    private var results: [FoodListing] {
        open.filter { listing in
            if freeOnly && !listing.isFree { return false }
            if let diet, !listing.dietaryInfo.contains(diet) { return false }
            guard !trimmed.isEmpty else { return true }
            return [listing.title, listing.category.rawValue, listing.description, listing.restaurantName]
                .contains { $0.lowercased().contains(trimmed) }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            OliveHeader(title: "Search")
            searchField

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    filterChips

                    if filtering {
                        resultsSection
                    } else {
                        recentSection
                        browseSection
                    }
                }
                .padding(.bottom, 110)
            }
            .scrollDismissesKeyboard(.interactively)
            .refreshable { await viewModel.refreshListings() }
        }
        .oliveScreen()
        .task { await viewModel.loadListings() }
        .sheet(item: $selectedListing, onDismiss: { Task { await viewModel.loadListings() } }) {
            ListingDetailView(listing: $0)
        }
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(Theme.Colors.secondaryLabel)
            TextField("Pizza, bakery, a restaurant…", text: $query)
                .font(.system(size: 17))
                .submitLabel(.search)
                .autocorrectionDisabled()
                .onSubmit { remember(query) }
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(Theme.Colors.tertiaryLabel)
                }
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 48)
        .background(Theme.Colors.creamCard, in: Capsule())
        .padding(.horizontal, 20)
    }

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                OliveChip(label: "Free only", selected: freeOnly) { freeOnly.toggle() }
                ForEach([FoodListing.DietaryInfo.vegetarian, .vegan, .glutenFree, .halal], id: \.self) { info in
                    OliveChip(label: info.rawValue, selected: diet == info) {
                        diet = diet == info ? nil : info
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
        }
    }

    @ViewBuilder
    private var resultsSection: some View {
        if viewModel.isLoading {
            ProgressView().padding(.top, 48)
        } else if results.isEmpty {
            OliveEmptyState(title: "No meals match",
                            message: "Try another word or remove a filter.",
                            actionTitle: "Clear search") {
                query = ""
                freeOnly = false
                diet = nil
            }
        } else {
            OliveSectionTitle("\(results.count) \(results.count == 1 ? "meal" : "meals")")
            ForEach(results) { listing in
                OliveListingRow(listing: listing) {
                    remember(query)
                    selectedListing = listing
                }
                .padding(.horizontal, 20)
                OliveDivider(inset: 88)
            }
        }
    }

    @ViewBuilder
    private var recentSection: some View {
        if !recent.isEmpty {
            HStack(alignment: .lastTextBaseline) {
                OliveSectionTitle("Recent")
                Button("Clear") { recent.removeAll() }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Theme.Colors.primaryLight)
                    .padding(.trailing, 20)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(recent, id: \.self) { term in
                        OliveChip(label: term) { query = term }
                    }
                }
                .padding(.horizontal, 20)
            }
        }
    }

    @ViewBuilder
    private var browseSection: some View {
        if !categories.isEmpty {
            OliveSectionTitle("Browse")
            VStack(spacing: 0) {
                ForEach(categories, id: \.self) { category in
                    if category != categories.first { OliveDivider() }
                    OliveRow(icon: "fork.knife", label: category) {
                        query = category
                        remember(category)
                    }
                }
            }
            .oliveCard()
            .padding(.horizontal, 20)
        }
    }

    private func remember(_ term: String) {
        let term = term.trimmingCharacters(in: .whitespaces)
        guard !term.isEmpty else { return }
        recent.removeAll { $0.caseInsensitiveCompare(term) == .orderedSame }
        recent.insert(term, at: 0)
        if recent.count > 5 { recent.removeLast() }
    }
}
