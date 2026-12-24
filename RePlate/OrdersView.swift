//
//  OrdersView.swift
//  RePlate
//
//  Created by Jyotika Sadani on 5/26/26.
//

import SwiftUI
import Combine

struct OrdersView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var viewModel = OrdersViewModel()
    @State private var selectedOrder: Order?

    private var shown: [Order] {
        viewModel.selectedTab == 0 ? viewModel.pendingOrders : viewModel.completedOrders
    }

    var body: some View {
        VStack(spacing: 0) {
            OliveHeader(title: "Orders")

            OliveSegmented(options: ["Active", "Completed"], selection: $viewModel.selectedTab)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)

            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 0) {
                    if viewModel.isLoading {
                        ProgressView().padding(.top, 48)
                    } else if shown.isEmpty {
                        emptyState
                    } else {
                        ForEach(shown) { order in
                            OliveOrderRow(order: order, who: order.restaurant?.name ?? "Restaurant") {
                                selectedOrder = order
                            }
                            .padding(.horizontal, 20)
                            OliveDivider(inset: 88)
                        }
                    }
                }
                .padding(.bottom, 110)
            }
            .refreshable { await viewModel.loadOrders() }
        }
        .oliveScreen()
        .task {
            await viewModel.loadOrders()
        }
        .sheet(item: $selectedOrder) { order in
            OrderDetailView(order: order, viewModel: viewModel)
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        if viewModel.selectedTab == 0 {
            OliveEmptyState(title: "No orders to pick up",
                            message: "Meals you reserve wait here with their pickup code.",
                            actionTitle: "Find a meal") {
                appState.selectedTab = .home
            }
        } else {
            OliveEmptyState(title: "Nothing here yet",
                            message: "Orders move here once they are picked up.")
        }
    }
}

// MARK: - Order Detail View
struct OrderDetailView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var appState: AppState
    let order: Order
    var viewModel: OrdersViewModel? = nil
    @State private var showCancelConfirmation = false
    @State private var isCancelled = false
    @State private var showChat = false
    @State private var now = Date()

    // Tick every second for the countdown timer
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    // SECURITY: this code must be validated server-side; client display is for UX only
    private var isCodeExpired: Bool {
        now > order.pickupWindowEnd
    }

    private var pickupCountdown: String {
        let remaining = order.pickupWindowEnd.timeIntervalSince(now)
        if remaining <= 0 { return "Expired" }
        let minutes = Int(remaining) / 60
        let seconds = Int(remaining) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    private var showsCode: Bool {
        (order.status == .ready || order.status == .confirmed) && !order.pickupCode.isEmpty
    }

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    hero
                    if order.status.isLive || order.status == .completed { steps }
                    orderCard
                    if let restaurant = order.restaurant { restaurantCard(restaurant) }
                    actionRows
                }
                .padding(20)
            }
            .background(Theme.Colors.pageBackground)
            .sheet(isPresented: $showChat) {
                OrderChatView(order: order, title: order.restaurant?.name ?? "Restaurant")
            }
            .navigationTitle("Order")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") { dismiss() }.foregroundColor(Theme.Colors.primaryLight)
                }
            }
            .alert("Cancel Order?", isPresented: $showCancelConfirmation) {
                Button("Keep Order", role: .cancel) {}
                Button("Cancel Order", role: .destructive) {
                    hapticFeedback(.medium)
                    isCancelled = true
                    viewModel?.cancelOrder(order)
                    dismiss()
                }
            } message: {
                Text("Are you sure you want to cancel this order? This action cannot be undone.")
            }
        }
    }

    private var hero: some View {
        VStack(spacing: 8) {
            // SECURITY: this code must be validated server-side; client display is for UX only
            if showsCode && !isCodeExpired {
                Text("Show this code at pickup")
                    .font(.system(size: 15))
                    .foregroundColor(.white.opacity(0.8))
                Text(order.pickupCode)
                    .font(Theme.display(52, .semibold))
                    .tracking(4)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .foregroundColor(.white)
                    .accessibilityLabel("Pickup code \(order.pickupCode.map(String.init).joined(separator: " "))")
                Text("\(order.status.rawValue) · pickup closes in \(pickupCountdown)")
                    .font(.system(size: 15, weight: .semibold))
                    .monospacedDigit()
                    .foregroundColor(.white)
            } else {
                Text(showsCode ? "Code expired" : order.status.rawValue)
                    .font(Theme.display(28, .semibold))
                    .foregroundColor(.white)
                if order.status == .pending {
                    Text("Your pickup code appears once the order is confirmed.")
                        .font(.system(size: 15))
                        .foregroundColor(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 16)
        .padding(.vertical, 32)
        .background(Theme.Colors.band, in: RoundedRectangle(cornerRadius: 34, style: .continuous))
        .onReceive(timer) { _ in now = Date() }
    }

    private var steps: some View {
        let reached: Int
        switch order.status {
        case .confirmed: reached = 1
        case .ready:     reached = 2
        case .completed: reached = 3
        default:         reached = 0
        }
        return HStack(spacing: 0) {
            ForEach(Array(["Placed", "Confirmed", "Ready", "Completed"].enumerated()), id: \.offset) { index, name in
                let done = index <= reached
                VStack(spacing: 4) {
                    Circle()
                        .fill(done ? Theme.Colors.primary : Theme.Colors.sand)
                        .frame(width: 28, height: 28)
                        .overlay {
                            if done {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.white)
                            }
                        }
                    Text(name)
                        .font(.system(size: 13, weight: done ? .semibold : .regular))
                        .foregroundColor(done ? Theme.Colors.label : Theme.Colors.secondaryLabel)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(16)
        .oliveCard()
    }

    private var orderCard: some View {
        HStack(spacing: 12) {
            OlivePhoto(url: order.listing?.imageURLs.first, icon: "bag", iconSize: 22)
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text("\(order.quantity) × \(order.listing?.title ?? "Surplus bag")")
                    .font(Theme.display(17, .semibold))
                    .foregroundColor(Theme.Colors.label)
                Text("\(order.pickupWindowStart.formatted(date: .abbreviated, time: .shortened)) – \(order.pickupWindowEnd.formatted(date: .omitted, time: .shortened))")
                    .font(.system(size: 13))
                    .foregroundColor(Theme.Colors.secondaryLabel)
            }
            Spacer(minLength: 8)
            Text(String(format: "$%.2f", order.totalAmount))
                .font(Theme.display(17, .semibold))
                .foregroundColor(Theme.Colors.label)
        }
        .padding(16)
        .oliveCard()
    }

    private func restaurantCard(_ restaurant: Restaurant) -> some View {
        VStack(spacing: 0) {
            OliveRow(icon: "storefront", label: restaurant.name, detail: restaurant.phoneNumber)
            OliveDivider()
            OliveRow(icon: "mappin", label: "Get directions", detail: restaurant.address) {
                let encoded = restaurant.address.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                if let url = URL(string: "maps://?address=\(encoded)") {
                    UIApplication.shared.open(url)
                }
            }
        }
        .oliveCard()
    }

    private var actionRows: some View {
        VStack(spacing: 0) {
            OliveRow(icon: "message", label: "Message restaurant") { showChat = true }
            if order.status == .pending && !isCancelled {
                OliveDivider()
                OliveRow(icon: "xmark.circle", label: "Cancel order", destructive: true) {
                    hapticFeedback(.warning)
                    showCancelConfirmation = true
                }
            }
        }
        .oliveCard()
    }
}
