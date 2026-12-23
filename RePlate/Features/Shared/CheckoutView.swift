import SwiftUI
import PassKit

struct CheckoutView: View {
    let listing: Listing
    let quantity: Int
    let onComplete: (Order) -> Void

    @StateObject private var orderService = OrderService.shared
    @StateObject private var auth = AuthService.shared
    @State private var selectedMethod: PaymentMethod = .applePay
    @State private var isProcessing = false
    @State private var errorMessage: String?
    @Environment(\.dismiss) var dismiss

    enum PaymentMethod: String, CaseIterable {
        case applePay = "Apple Pay"
        case card     = "Card"

        var icon: String {
            switch self {
            case .applePay: return "apple.logo"
            case .card:     return "creditcard.fill"
            }
        }
    }

    var total: Double { listing.discountedPrice * Double(quantity) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: RSpace.lg) {
                    // Order summary
                    orderSummaryCard

                    // Payment methods
                    paymentMethodsSection

                    // Breakdown
                    pricingBreakdown

                    if let err = errorMessage {
                        Text(err)
                            .font(RFont.footnote)
                            .foregroundColor(.rError)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    // Pay button
                    payButton

                    // Trust badges
                    trustBadges
                }
                .padding(RSpace.lg)
                .padding(.bottom, RSpace.xxl)
            }
            .background(Color.rBackground)
            .navigationTitle("Checkout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    // MARK: - Order Summary
    private var orderSummaryCard: some View {
        HStack(spacing: RSpace.sm) {
            ZStack {
                Color.rOlive
                Text(listing.category.icon).font(.title)
            }
            .frame(width: 60, height: 60)
            .clipShape(RoundedRectangle(cornerRadius: RRadius.sm))

            VStack(alignment: .leading, spacing: 4) {
                Text(listing.title).font(RFont.headline).lineLimit(2)
                Text(listing.restaurantName).font(RFont.caption1).foregroundColor(.rTextSecondary)
                Text("Qty: \(quantity)").font(RFont.caption1).foregroundColor(.rTextSecondary)
            }
            Spacer()
            Text(total.currencyFormatted)
                .font(RFont.title3)
                .foregroundStyle(Color.rOlive)
        }
        .padding(RSpace.md)
        .background(Color.rCard)
        .clipShape(RoundedRectangle(cornerRadius: RRadius.md))
        .rShadow()
    }

    // MARK: - Payment Methods
    private var paymentMethodsSection: some View {
        VStack(alignment: .leading, spacing: RSpace.sm) {
            Text("Payment Method").font(RFont.headline)

            ForEach(PaymentMethod.allCases, id: \.self) { method in
                Button(action: { Haptics.selection(); selectedMethod = method }) {
                    HStack(spacing: RSpace.sm) {
                        Image(systemName: method.icon)
                            .font(.body)
                            .foregroundStyle(Color.rOlive)
                            .frame(width: 24)
                        Text(method.rawValue).font(RFont.subheadline).foregroundColor(.rTextPrimary)
                        Spacer()
                        Image(systemName: selectedMethod == method ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(selectedMethod == method ? .rOlive : .rDivider)
                    }
                    .padding(RSpace.sm)
                    .background(Color.rCard)
                    .clipShape(RoundedRectangle(cornerRadius: RRadius.sm))
                    .overlay(
                        RoundedRectangle(cornerRadius: RRadius.sm)
                            .stroke(selectedMethod == method ? Color.rOlive : Color.rDivider, lineWidth: selectedMethod == method ? 2 : 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Pricing Breakdown
    private var pricingBreakdown: some View {
        VStack(spacing: 0) {
            priceRow("Subtotal", listing.discountedPrice.currencyFormatted)
            priceRow("Service Fee", "$0.49")
            Divider().background(Color.rDivider).padding(.vertical, 8)
            HStack {
                Text("Total").font(RFont.headline).foregroundColor(.rTextPrimary)
                Spacer()
                Text((total + 0.49).currencyFormatted)
                    .font(RFont.title3)
                    .foregroundStyle(Color.rOlive)
            }
            .padding(.vertical, 4)
        }
        .padding(RSpace.md)
        .background(Color.rCard)
        .clipShape(RoundedRectangle(cornerRadius: RRadius.md))
    }

    private func priceRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(RFont.subheadline).foregroundColor(.rTextSecondary)
            Spacer()
            Text(value).font(RFont.subheadline).foregroundColor(.rTextPrimary)
        }
        .padding(.vertical, 4)
    }

    // MARK: - Pay Button
    @ViewBuilder
    private var payButton: some View {
        if selectedMethod == .applePay {
            // Native Apple Pay button wrapper
            ApplePayButton(total: total + 0.49) { Task { await processPayment() } }
        } else {
            RPrimaryButton(
                "Pay \((total + 0.49).currencyFormatted)",
                icon: "lock.fill",
                isLoading: isProcessing
            ) {
                Task { await processPayment() }
            }
        }
    }

    private var trustBadges: some View {
        HStack(spacing: RSpace.md) {
            Label("Secure", systemImage: "lock.shield.fill")
            Divider().frame(height: 16)
            Label("PCI-DSS", systemImage: "checkmark.seal.fill")
            Divider().frame(height: 16)
            Label("Encrypted", systemImage: "key.fill")
        }
        .font(RFont.caption2)
        .foregroundColor(.rTextSecondary)
        .frame(maxWidth: .infinity)
    }

    // MARK: - Process Payment
    private func processPayment() async {
        guard let user = auth.currentUser else { return }
        isProcessing = true
        errorMessage = nil
        do {
            // In production: create PaymentIntent via Stripe backend, confirm with selected method
            let order = try await orderService.placeOrder(
                listing: listing,
                quantity: quantity,
                customerId: user.id,
                paymentIntentId: UUID().uuidString
            )
            isProcessing = false
            Haptics.notification(.success)
            onComplete(order)
        } catch {
            errorMessage = error.localizedDescription
            isProcessing = false
        }
    }
}

// MARK: - Apple Pay Button Wrapper
struct ApplePayButton: View {
    let total: Double
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: "apple.logo")
                    .font(.title3)
                Text("Pay")
                    .font(.title3.weight(.semibold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color.black)
            .clipShape(RoundedRectangle(cornerRadius: RRadius.md))
        }
    }
}
