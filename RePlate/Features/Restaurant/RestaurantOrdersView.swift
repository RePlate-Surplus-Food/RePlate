import SwiftUI

struct RestaurantOrdersView: View {
    @StateObject private var orderService = OrderService.shared
    @State private var selectedTab = 0
    @State private var selectedOrder: Order?
    @State private var showQRScanner = false

    private var pending: [Order] { orderService.restaurantOrders.filter { $0.status == .pending || $0.status == .confirmed } }
    private var completed: [Order] { orderService.restaurantOrders.filter { $0.status == .completed } }
    private var expired: [Order] { orderService.restaurantOrders.filter { $0.status == .expired || $0.status == .noShow || $0.status == .cancelled } }

    var body: some View {
        VStack(spacing: 0) {
            customTabBar
            Group {
                if selectedTab == 0 { orderList(pending, tab: 0) }
                else if selectedTab == 1 { orderList(completed, tab: 1) }
                else { orderList(expired, tab: 2) }
            }
            .animation(.easeInOut(duration: 0.2), value: selectedTab)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.rBackground.ignoresSafeArea())
        .navigationTitle("Orders")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showQRScanner = true }) {
                    Label("Scan QR", systemImage: "qrcode.viewfinder")
                        .foregroundStyle(Color.rOlive)
                }
            }
        }
        .sheet(item: $selectedOrder) { order in
            RestaurantOrderDetailView(order: order)
        }
        .sheet(isPresented: $showQRScanner) {
            QRScannerPlaceholderView()
        }
    }

    private var customTabBar: some View {
        HStack {
            tabBtn("Pending", count: pending.count, idx: 0)
            tabBtn("Completed", count: nil, idx: 1)
            tabBtn("Expired", count: nil, idx: 2)
        }
        .padding(.horizontal, RSpace.lg)
        .padding(.bottom, RSpace.xs)
    }

    private func tabBtn(_ title: String, count: Int?, idx: Int) -> some View {
        Button(action: { withAnimation(.spring(response: 0.3)) { selectedTab = idx } }) {
            VStack(spacing: 4) {
                HStack(spacing: 4) {
                    Text(title).font(RFont.subheadline)
                    if let c = count, c > 0 {
                        Text("\(c)").font(RFont.caption2.weight(.bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(Color.rOlive, in: Capsule())
                    }
                }
                .foregroundColor(selectedTab == idx ? .rOlive : .rTextSecondary)
                Rectangle().fill(selectedTab == idx ? Color.rOlive : Color.clear)
                    .frame(height: 2).clipShape(Capsule())
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func orderList(_ orders: [Order], tab: Int) -> some View {
        Group {
            if orders.isEmpty {
                let (icon, title, subtitle): (String, String, String) = {
                    switch tab {
                    case 0: return ("hourglass", "No pending orders", "Orders will appear here when customers claim your listings.")
                    case 1: return ("checkmark.circle", "No completed orders yet", "Completed pickups will show here.")
                    default: return ("xmark.circle", "All clear!", "No expired or cancelled orders.")
                    }
                }()
                EmptyStateView(icon: icon, title: title, subtitle: subtitle)
            } else {
                ScrollView {
                    LazyVStack(spacing: RSpace.sm) {
                        ForEach(orders) { order in
                            RestaurantOrderCard(order: order) {
                                selectedOrder = order
                            }
                            .padding(.horizontal, RSpace.lg)
                        }
                    }
                    .padding(.vertical, RSpace.sm)
                    .padding(.bottom, 100)
                }
            }
        }
    }
}

// MARK: - Restaurant Order Card
struct RestaurantOrderCard: View {
    let order: Order
    let onTap: () -> Void
    @StateObject private var orderService = OrderService.shared

    var body: some View {
        VStack(spacing: 0) {
            Button(action: { Haptics.impact(.light); onTap() }) {
                HStack(spacing: RSpace.sm) {
                    // Avatar placeholder
                    ZStack {
                        Circle().fill(Color.rOlive)
                        Text(order.customerName.prefix(1))
                            .font(RFont.headline)
                            .foregroundColor(.white)
                    }
                    .frame(width: 44, height: 44)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(order.customerName).font(RFont.headline).foregroundColor(.rTextPrimary)
                        Text(order.listingTitle).font(RFont.subheadline).foregroundColor(.rTextSecondary).lineLimit(1)
                        HStack(spacing: 4) {
                            StatusBadge(status: order.status)
                            if order.status == .confirmed || order.status == .pending {
                                CountdownView(deadline: order.pickupDeadline)
                            }
                        }
                    }
                    Spacer()
                    VStack(alignment: .trailing) {
                        Text(order.totalAmount == 0 ? "Free" : order.totalAmount.currencyFormatted)
                            .font(RFont.headline).foregroundStyle(Color.rOlive)
                        Text("×\(order.quantity)")
                            .font(RFont.caption1).foregroundColor(.rTextSecondary)
                    }
                }
                .padding(RSpace.sm)
            }
            .buttonStyle(.plain)

            // Quick actions for pending orders
            if order.status == .pending || order.status == .confirmed {
                Divider().background(Color.rDivider).padding(.horizontal, RSpace.sm)
                HStack(spacing: RSpace.sm) {
                    actionButton("Ready", icon: "checkmark.circle.fill", color: .rSuccess) {
                        Task { try? await orderService.updateOrderStatus(orderId: order.id, status: .readyForPickup) }
                    }
                    actionButton("Complete", icon: "star.fill", color: .rOlive) {
                        Task { try? await orderService.updateOrderStatus(orderId: order.id, status: .completed) }
                    }
                    actionButton("No Show", icon: "person.fill.xmark", color: .rError) {
                        Task { try? await orderService.updateOrderStatus(orderId: order.id, status: .noShow) }
                    }
                }
                .padding(.horizontal, RSpace.sm)
                .padding(.vertical, RSpace.xs)
            }
        }
        .background(Color.rCard)
        .clipShape(RoundedRectangle(cornerRadius: RRadius.md))
        .rShadow()
    }

    private func actionButton(_ label: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: { Haptics.impact(.medium); action() }) {
            HStack(spacing: 4) {
                Image(systemName: icon).font(.caption)
                Text(label).font(RFont.caption1.weight(.semibold))
            }
            .foregroundColor(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(color.opacity(0.1), in: Capsule())
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Restaurant Order Detail
struct RestaurantOrderDetailView: View {
    let order: Order
    @StateObject private var orderService = OrderService.shared
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: RSpace.lg) {
                    // Customer info
                    HStack(spacing: RSpace.sm) {
                        ZStack {
                            Circle().fill(Color.rOlive)
                            Text(order.customerName.prefix(1)).font(RFont.title2).foregroundColor(.white)
                        }
                        .frame(width: 64, height: 64)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(order.customerName).font(RFont.title3)
                            Text(order.createdAt.relativeFormatted()).font(RFont.caption1).foregroundColor(.rTextSecondary)
                        }
                        Spacer()
                        StatusBadge(status: order.status)
                    }
                    .padding(RSpace.md)
                    .background(Color.rCard)
                    .clipShape(RoundedRectangle(cornerRadius: RRadius.md))

                    // Order info
                    VStack(alignment: .leading, spacing: RSpace.xs) {
                        Text("Order Details").font(RFont.headline)
                        VStack(spacing: 1) {
                            orderRow("Item", order.listingTitle)
                            orderRow("Quantity", "×\(order.quantity)")
                            orderRow("Total", order.totalAmount == 0 ? "Free" : order.totalAmount.currencyFormatted)
                            orderRow("Pickup by", order.pickupDeadline.timeRemainingFormatted())
                        }
                        .background(Color.rCard)
                        .clipShape(RoundedRectangle(cornerRadius: RRadius.md))
                    }

                    // QR verification display
                    VStack(spacing: RSpace.sm) {
                        Text("Verification Code").font(RFont.headline)
                        Text(order.qrCode.prefix(8).uppercased())
                            .font(.system(size: 24, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color.rOlive)
                            .padding(RSpace.md)
                            .background(Color.rCard)
                            .clipShape(RoundedRectangle(cornerRadius: RRadius.sm))
                    }

                    if order.status == .confirmed || order.status == .readyForPickup {
                        VStack(spacing: RSpace.sm) {
                            RPrimaryButton("Mark as Completed", icon: "checkmark") {
                                Task {
                                    try? await orderService.updateOrderStatus(orderId: order.id, status: .completed)
                                    Haptics.notification(.success)
                                    dismiss()
                                }
                            }
                            RSecondaryButton("Mark No Show", icon: "person.fill.xmark") {
                                Task {
                                    try? await orderService.updateOrderStatus(orderId: order.id, status: .noShow)
                                    dismiss()
                                }
                            }
                        }
                    }
                }
                .padding(RSpace.lg)
            }
            .navigationTitle("Order #\(order.id.prefix(6).uppercased())")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
        }
    }

    private func orderRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(RFont.subheadline).foregroundColor(.rTextSecondary)
            Spacer()
            Text(value).font(RFont.subheadline).foregroundColor(.rTextPrimary)
        }
        .padding(.horizontal, RSpace.sm)
        .padding(.vertical, 10)
    }
}

// MARK: - QR Scanner Placeholder
struct QRScannerPlaceholderView: View {
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: RSpace.lg) {
                Spacer()
                Image(systemName: "qrcode.viewfinder")
                    .font(.system(size: 80))
                    .foregroundStyle(Color.rOlive)
                Text("QR Scanner")
                    .font(RFont.title2)
                Text("Wire up AVFoundation camera feed to scan customer QR codes and verify pickups.")
                    .font(RFont.body)
                    .foregroundColor(.rTextSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, RSpace.xl)
                Spacer()
                RPrimaryButton("Close", action: { dismiss() }).padding(.horizontal, RSpace.lg)
            }
            .navigationTitle("Scan QR Code")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
    }
}
