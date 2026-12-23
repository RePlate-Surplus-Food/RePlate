import SwiftUI

struct ListingDetailView: View {
    let listing: Listing
    @StateObject private var orderService = OrderService.shared
    @StateObject private var auth = AuthService.shared
    @State private var quantity = 1
    @State private var showPayment = false
    @State private var showOrderConfirmed = false
    @State private var isLoading = false
    @State private var scrollOffset: CGFloat = 0
    @Environment(\.dismiss) var dismiss

    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollView {
                VStack(spacing: 0) {
                    // Hero image
                    heroImage
                        .frame(height: 300)
                        .clipped()

                    // Content
                    VStack(alignment: .leading, spacing: RSpace.lg) {
                        // Title & badges
                        VStack(alignment: .leading, spacing: RSpace.xs) {
                            HStack {
                                Text(listing.category.icon).font(.title2)
                                Text(listing.category.rawValue)
                                    .font(RFont.footnote)
                                    .foregroundColor(.rTextSecondary)
                                Spacer()
                                if listing.isAlmostGone {
                                    Label("Almost gone!", systemImage: "flame.fill")
                                        .font(RFont.caption1.weight(.semibold))
                                        .foregroundColor(.rError)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.rError.opacity(0.12), in: Capsule())
                                }
                            }
                            Text(listing.title)
                                .font(RFont.title1)
                                .foregroundColor(.rTextPrimary)
                            Text(listing.description)
                                .font(RFont.body)
                                .foregroundColor(.rTextSecondary)
                        }

                        // Price
                        priceSection

                        Divider().background(Color.rDivider)

                        // Restaurant
                        restaurantSection

                        Divider().background(Color.rDivider)

                        // Pickup details
                        pickupSection

                        Divider().background(Color.rDivider)

                        // Quantity picker
                        quantitySection

                        Spacer().frame(height: 120)
                    }
                    .padding(RSpace.lg)
                }
            }
            .background(Color.rBackground)
            .ignoresSafeArea(edges: .top)

            // Sticky claim bar
            claimBar
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button(action: { dismiss() }) {
                    Image(systemName: "chevron.left")
                        .foregroundColor(.white)
                        .padding(8)
                        .background(.ultraThinMaterial, in: Circle())
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: shareListing) {
                    Image(systemName: "square.and.arrow.up")
                        .foregroundColor(.white)
                        .padding(8)
                        .background(.ultraThinMaterial, in: Circle())
                }
            }
        }
        .sheet(isPresented: $showPayment) {
            CheckoutView(listing: listing, quantity: quantity) { order in
                showPayment = false
                showOrderConfirmed = true
            }
        }
        .sheet(isPresented: $showOrderConfirmed) {
            OrderConfirmedView()
        }
    }

    // MARK: - Sub views
    private var heroImage: some View {
        ZStack {
            if listing.imageURLs.isEmpty {
                Color.rBackground
                Text(listing.category.icon).font(.system(size: 100))
            } else {
                AsyncImage(url: URL(string: listing.imageURLs[0])) { img in
                    img.resizable().scaledToFill()
                } placeholder: {
                    Color.rSurface.shimmer()
                }
            }
        }
        .overlay(
            LinearGradient(
                colors: [.clear, .clear, Color.rBackground.opacity(0.6)],
                startPoint: .top, endPoint: .bottom
            )
        )
    }

    private var priceSection: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                if listing.isFree {
                    Text("Free")
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.rOlive)
                } else {
                    HStack(alignment: .lastTextBaseline, spacing: RSpace.xs) {
                        Text(listing.discountedPrice.currencyFormatted)
                            .font(.system(size: 40, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.rOlive)
                        Text(listing.originalPrice.currencyFormatted)
                            .font(RFont.body)
                            .foregroundColor(.rTextSecondary)
                            .strikethrough()
                    }
                    Text("You save \((listing.originalPrice - listing.discountedPrice).currencyFormatted)")
                        .font(RFont.footnote)
                        .foregroundColor(.rSuccess)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(listing.remainingQuantity)")
                    .font(RFont.title2)
                    .foregroundColor(listing.isAlmostGone ? .rError : .rTextPrimary)
                Text("remaining")
                    .font(RFont.caption1)
                    .foregroundColor(.rTextSecondary)
            }
        }
    }

    private var restaurantSection: some View {
        HStack(spacing: RSpace.sm) {
            ZStack {
                Color.rOlive
                Text("🍽️").font(.title2)
            }
            .frame(width: 50, height: 50)
            .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(listing.restaurantName)
                    .font(RFont.headline)
                    .foregroundColor(.rTextPrimary)
                HStack(spacing: 4) {
                    Image(systemName: "location.fill").font(.caption2)
                    Text(listing.address)
                        .font(RFont.caption1)
                        .lineLimit(1)
                }
                .foregroundColor(.rTextSecondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.rTextSecondary)
        }
    }

    private var pickupSection: some View {
        VStack(alignment: .leading, spacing: RSpace.sm) {
            Text("Pickup Details")
                .font(RFont.headline)
                .foregroundColor(.rTextPrimary)

            infoRow(icon: "clock.fill", title: "Pickup Window", value: listing.pickupWindowFormatted)
            infoRow(icon: "location.fill", title: "Address", value: listing.address)
            infoRow(icon: "exclamationmark.circle.fill", title: "Instructions", value: "Show your QR code at the front desk")

            CountdownView(deadline: listing.pickupEnd)
                .padding(.top, RSpace.xxs)
        }
    }

    private var quantitySection: some View {
        VStack(alignment: .leading, spacing: RSpace.sm) {
            Text("Quantity")
                .font(RFont.headline)
                .foregroundColor(.rTextPrimary)

            HStack {
                Button(action: { Haptics.selection(); if quantity > 1 { quantity -= 1 } }) {
                    Image(systemName: "minus.circle.fill")
                        .font(.title2)
                        .foregroundColor(quantity <= 1 ? .rTextSecondary : .rOlive)
                }

                Text("\(quantity)")
                    .font(RFont.title2)
                    .foregroundColor(.rTextPrimary)
                    .frame(width: 44)

                Button(action: { Haptics.selection(); if quantity < listing.remainingQuantity { quantity += 1 } }) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundColor(quantity >= listing.remainingQuantity ? .rTextSecondary : .rOlive)
                }
                Spacer()

                let total = listing.isFree ? 0 : listing.discountedPrice * Double(quantity)
                Text(listing.isFree ? "Free" : total.currencyFormatted)
                    .font(RFont.title3)
                    .foregroundStyle(Color.rOlive)
            }
        }
    }

    private var claimBar: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: RSpace.md) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Total")
                        .font(RFont.caption1)
                        .foregroundColor(.rTextSecondary)
                    let total = listing.isFree ? 0 : listing.discountedPrice * Double(quantity)
                    Text(listing.isFree ? "Free" : total.currencyFormatted)
                        .font(RFont.title3)
                        .foregroundStyle(Color.rOlive)
                }
                RPrimaryButton(
                    listing.isFree ? "Claim for Free" : "Claim Now",
                    icon: "bolt.fill",
                    isLoading: isLoading,
                    isDisabled: listing.remainingQuantity == 0
                ) {
                    if listing.isFree { Task { await claimFree() } }
                    else { showPayment = true }
                }
            }
            .padding(.horizontal, RSpace.lg)
            .padding(.vertical, RSpace.sm)
            .background(Color.rBackground)
        }
    }

    private func infoRow(icon: String, title: String, value: String) -> some View {
        HStack(alignment: .top, spacing: RSpace.sm) {
            Image(systemName: icon)
                .font(.body)
                .foregroundColor(.rOlive)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(RFont.footnote).foregroundColor(.rTextSecondary)
                Text(value).font(RFont.subheadline).foregroundColor(.rTextPrimary)
            }
        }
    }

    private func claimFree() async {
        guard let user = auth.currentUser else { return }
        isLoading = true
        _ = try? await orderService.placeOrder(listing: listing, quantity: quantity, customerId: user.id, paymentIntentId: nil)
        isLoading = false
        Haptics.notification(.success)
        showOrderConfirmed = true
    }

    private func shareListing() {
        let text = "Check out \(listing.title) at \(listing.restaurantName) on RePlate! \(listing.discountedPrice.currencyFormatted)"
        let av = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.windows.first?.rootViewController?
            .present(av, animated: true)
    }
}

// MARK: - Order Confirmed
struct OrderConfirmedView: View {
    @Environment(\.dismiss) var dismiss
    @State private var scale = 0.5
    @State private var opacity = 0.0

    var body: some View {
        VStack(spacing: RSpace.xl) {
            Spacer()
            ZStack {
                Circle()
                    .fill(Color.rOlive)
                    .frame(width: 120, height: 120)
                Image(systemName: "checkmark")
                    .font(.system(size: 56, weight: .bold))
                    .foregroundColor(.white)
            }
            .scaleEffect(scale)
            .opacity(opacity)

            VStack(spacing: RSpace.xs) {
                Text("Order Confirmed!")
                    .font(RFont.largeTitle)
                    .foregroundColor(.rTextPrimary)
                Text("Show your QR code at pickup.\nYou'll get a reminder 15 minutes before.")
                    .font(RFont.body)
                    .foregroundColor(.rTextSecondary)
                    .multilineTextAlignment(.center)
            }
            .opacity(opacity)

            RPrimaryButton("View My Orders", icon: "list.bullet") { dismiss() }
                .padding(.horizontal, RSpace.lg)
                .opacity(opacity)

            Spacer()
        }
        .background(Color.rBackground.ignoresSafeArea())
        .onAppear {
            Haptics.notification(.success)
            withAnimation(.spring(response: 0.5, dampingFraction: 0.65)) {
                scale = 1; opacity = 1
            }
        }
    }
}
