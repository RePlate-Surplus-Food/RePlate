//
//  GuestBrowseView.swift
//  RePlate
//
//  Today's food without an account (App Store guideline 5.1.1(v)).
//  Reserving, messaging and reporting in the app still need one.
//

import SwiftUI

struct GuestBrowseView: View {
    /// Called when a visitor wants to do something that needs an account.
    let onSignIn: () -> Void

    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = HomeViewModel()
    @State private var selected: FoodListing?

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                OliveIconButton(icon: "chevron.left", label: "Back") { dismiss() }
                Spacer()
                Button("Sign in", action: onSignIn)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Theme.Colors.primaryLight)
                    .frame(minHeight: 44)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)

            ScrollView(showsIndicators: false) {
                LazyVStack(alignment: .leading, spacing: 12) {
                    Text("Today's surplus")
                        .font(Theme.display(34))
                        .foregroundColor(Theme.Colors.label)
                        .accessibilityAddTraits(.isHeader)

                    if viewModel.isLoading {
                        ProgressView().frame(maxWidth: .infinity).padding(.top, 48)
                    } else if viewModel.listings.isEmpty {
                        OliveEmptyState(
                            title: "Nothing here right now",
                            message: "New surplus is posted through the day.",
                            actionTitle: "Check again",
                            action: { Task { await viewModel.loadListings() } }
                        )
                    } else {
                        ForEach(viewModel.listings) { listing in
                            OliveFoodCard(listing: listing, compact: false) { selected = listing }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
            .refreshable { await viewModel.refreshListings() }
        }
        .background(Theme.Colors.pageBackground.ignoresSafeArea())
        .task { await viewModel.loadListings() }
        .sheet(item: $selected) { ListingDetailView(listing: $0, onSignIn: onSignIn) }
    }
}
