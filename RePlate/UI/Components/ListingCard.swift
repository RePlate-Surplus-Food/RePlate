import SwiftUI

// MARK: - Listing Card (Customer)
struct ListingCard: View {
    let listing: Listing
    var onTap: (() -> Void)? = nil

    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        Button(action: { Haptics.impact(.light); onTap?() }) {
            VStack(alignment: .leading, spacing: 0) {
                // Image area
                ZStack(alignment: .topLeading) {
                    listingImage
                    badgeRow
                }

                // Info
                VStack(alignment: .leading, spacing: RSpace.xxs) {
                    Text(listing.title)
                        .font(RFont.headline)
                        .foregroundColor(.rTextPrimary)
                        .lineLimit(2)

                    HStack(spacing: RSpace.xxs) {
                        Image(systemName: "storefront.fill")
                            .font(.caption)
                        Text(listing.restaurantName)
                            .font(RFont.caption1)
                    }
                    .foregroundColor(.rTextSecondary)

                    HStack(spacing: RSpace.xxs) {
                        Image(systemName: "location.fill")
                            .font(.caption2)
                        Text(listing.distanceFormatted)
                            .font(RFont.caption1)
                        Spacer()
                        Image(systemName: "clock")
                            .font(.caption2)
                        Text(listing.pickupWindowFormatted)
                            .font(RFont.caption1)
                            .lineLimit(1)
                    }
                    .foregroundColor(.rTextSecondary)

                    priceRow
                }
                .padding(RSpace.sm)
            }
            .background(Color.rCard)
            .clipShape(RoundedRectangle(cornerRadius: RRadius.lg))
            .rCardShadow()
        }
        .buttonStyle(.plain)
    }

    // MARK: - Sub-views
    private var listingImage: some View {
        Group {
            if listing.imageURLs.isEmpty {
                ZStack {
                    Color.rOlive
                    Text(listing.category.icon)
                        .font(.system(size: 56))
                }
            } else {
                AsyncImage(url: URL(string: listing.imageURLs[0])) { img in
                    img.resizable().scaledToFill()
                } placeholder: {
                    Color.rSurface.shimmer()
                }
            }
        }
        .frame(height: 160)
        .clipped()
        .cornerRadius(RRadius.lg, corners: [.topLeft, .topRight])
    }

    private var badgeRow: some View {
        HStack(spacing: RSpace.xxs) {
            if listing.isFree {
                badge(text: "FREE", color: .rSuccess)
            } else {
                badge(text: "-\(listing.discountPercentage)%", color: .rPrimaryStart)
            }
            if listing.isAlmostGone {
                badge(text: "Almost Gone", color: .rError)
            }
            Spacer()
            Text(listing.category.icon)
                .font(.title3)
                .padding(6)
                .background(.ultraThinMaterial, in: Circle())
        }
        .padding(RSpace.xs)
    }

    private var priceRow: some View {
        HStack(alignment: .bottom, spacing: RSpace.xxs) {
            if listing.isFree {
                Text("Free")
                    .font(RFont.title3)
                    .foregroundStyle(Color.rOlive)
            } else {
                Text(listing.discountedPrice.currencyFormatted)
                    .font(RFont.title3)
                    .foregroundStyle(Color.rOlive)
                Text(listing.originalPrice.currencyFormatted)
                    .font(RFont.footnote)
                    .foregroundColor(.rTextSecondary)
                    .strikethrough()
            }
            Spacer()
            Text("\(listing.remainingQuantity) left")
                .font(RFont.caption1)
                .foregroundColor(listing.isAlmostGone ? .rError : .rTextSecondary)
        }
    }

    private func badge(text: String, color: Color) -> some View {
        Text(text)
            .font(RFont.caption2.weight(.bold))
            .foregroundColor(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color, in: Capsule())
    }
}

// MARK: - Compact Listing Row
struct ListingRow: View {
    let listing: Listing

    var body: some View {
        HStack(spacing: RSpace.sm) {
            ZStack {
                Color.rOlive
                Text(listing.category.icon).font(.title2)
            }
            .frame(width: 64, height: 64)
            .clipShape(RoundedRectangle(cornerRadius: RRadius.sm))

            VStack(alignment: .leading, spacing: 4) {
                Text(listing.title).font(RFont.headline).lineLimit(1)
                Text(listing.restaurantName).font(RFont.caption1).foregroundColor(.rTextSecondary)
                HStack(spacing: 4) {
                    if listing.isFree {
                        Text("Free").font(RFont.footnote).foregroundStyle(Color.rOlive)
                    } else {
                        Text(listing.discountedPrice.currencyFormatted).font(RFont.footnote).foregroundStyle(Color.rOlive)
                    }
                    Text("·").foregroundColor(.rTextSecondary)
                    Text(listing.distanceFormatted).font(RFont.footnote).foregroundColor(.rTextSecondary)
                }
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.rTextSecondary)
        }
        .padding(RSpace.sm)
        .background(Color.rCard)
        .clipShape(RoundedRectangle(cornerRadius: RRadius.md))
    }
}

// MARK: - Skeleton Card
struct ListingCardSkeleton: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            RoundedRectangle(cornerRadius: RRadius.lg)
                .fill(Color.rSurface)
                .frame(height: 160)
                .shimmer()
            VStack(alignment: .leading, spacing: 8) {
                RoundedRectangle(cornerRadius: 6).fill(Color.rSurface).frame(height: 16).shimmer()
                RoundedRectangle(cornerRadius: 6).fill(Color.rSurface).frame(width: 120, height: 12).shimmer()
                RoundedRectangle(cornerRadius: 6).fill(Color.rSurface).frame(height: 12).shimmer()
            }
            .padding(RSpace.sm)
        }
        .background(Color.rCard)
        .clipShape(RoundedRectangle(cornerRadius: RRadius.lg))
    }
}
