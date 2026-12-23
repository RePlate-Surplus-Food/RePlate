import SwiftUI

struct CustomerOrdersView: View {
    @StateObject private var orderService = OrderService.shared
    @StateObject private var auth = AuthService.shared
    @State private var selectedTab = 0
    @State private var selectedOrder: Order?

    private var pendingOrders: [Order] { orderService.customerOrders.filter { $0.status == .pending || $0.status == .confirmed || $0.status == .readyForPickup } }
    private var completedOrders: [Order] { orderService.customerOrders.filter { $0.status == .completed } }
    private var expiredOrders: [Order] { orderService.customerOrders.filter { $0.status == .expired || $0.status == .cancelled || $0.status == .noShow } }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("My Orders")
                        .font(RFont.largeTitle)
                        .foregroundColor(.rTextPrimary)
                    Spacer()
                }
                .padding(.horizontal, RSpace.lg)
                .padding(.top, RSpace.sm)
                .padding(.bottom, RSpace.xs)

                // Tabs
                customTabBar

                // Use conditional content instead of paging TabView to avoid zero-size layout frames
                Group {
                    if selectedTab == 0 {
                        orderList(pendingOrders, emptyIcon: "clock", emptyTitle: "No active orders", emptySubtitle: "Claim some food to get started!")
                    } else if selectedTab == 1 {
                        orderList(completedOrders, emptyIcon: "checkmark.circle", emptyTitle: "No completed orders", emptySubtitle: "Your completed pickups will appear here.")
                    } else {
                        orderList(expiredOrders, emptyIcon: "xmark.circle", emptyTitle: "All clear!", emptySubtitle: "No expired or cancelled orders.")
                    }
                }
                .animation(.easeInOut(duration: 0.2), value: selectedTab)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(Color.rBackground.ignoresSafeArea())
            .navigationBarHidden(true)
            .task {
                if let user = auth.currentUser {
                    await orderService.fetchCustomerOrders(customerId: user.id)
                }
            }
            .sheet(item: $selectedOrder) { order in
                OrderDetailView(order: order)
            }
        }
    }

    private var customTabBar: some View {
        HStack(spacing: 0) {
            tabButton("Active", count: pendingOrders.count, index: 0)
            tabButton("Completed", count: nil, index: 1)
            tabButton("Expired", count: nil, index: 2)
        }
        .padding(.horizontal, RSpace.lg)
        .padding(.bottom, RSpace.sm)
    }

    private func tabButton(_ title: String, count: Int?, index: Int) -> some View {
        Button(action: { withAnimation(.spring(response: 0.3)) { selectedTab = index } }) {
            VStack(spacing: 4) {
                HStack(spacing: 4) {
                    Text(title).font(RFont.subheadline)
                    if let count, count > 0 {
                        Text("\(count)")
                            .font(RFont.caption2.weight(.bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.rOlive, in: Capsule())
                    }
                }
                .foregroundColor(selectedTab == index ? .rOlive : .rTextSecondary)

                Rectangle()
                    .fill(selectedTab == index ? Color.rOlive : Color.clear)
                    .frame(height: 2)
                    .clipShape(Capsule())
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func orderList(_ orders: [Order], emptyIcon: String, emptyTitle: String, emptySubtitle: String) -> some View {
        Group {
            if orderService.isLoading {
                LazyVStack(spacing: RSpace.sm) {
                    ForEach(0..<3, id: \.self) { _ in orderSkeleton }
                }
                .padding(RSpace.lg)
            } else if orders.isEmpty {
                EmptyStateView(icon: emptyIcon, title: emptyTitle, subtitle: emptySubtitle)
            } else {
                ScrollView {
                    LazyVStack(spacing: RSpace.sm) {
                        ForEach(orders) { order in
                            CustomerOrderCard(order: order) {
                                selectedOrder = order
                            }
                            .padding(.horizontal, RSpace.lg)
                        }
                    }
                    .padding(.vertical, RSpace.sm)
                    .padding(.bottom, 100)
                }
                .refreshable {
                    if let user = auth.currentUser {
                        await orderService.fetchCustomerOrders(customerId: user.id)
                    }
                }
            }
        }
    }

    private var orderSkeleton: some View {
        RoundedRectangle(cornerRadius: RRadius.md)
            .fill(Color.rCard)
            .frame(height: 100)
            .shimmer()
    }
}

// MARK: - Customer Order Card
struct CustomerOrderCard: View {
    let order: Order
    let onTap: () -> Void

    var body: some View {
        Button(action: { Haptics.impact(.light); onTap() }) {
            HStack(spacing: RSpace.sm) {
                ZStack {
                    Color.rOlive
                    Image(systemName: statusIcon)
                        .font(.title3)
                        .foregroundColor(.white)
                }
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: RRadius.sm))

                VStack(alignment: .leading, spacing: 4) {
                    Text(order.listingTitle)
                        .font(RFont.headline)
                        .lineLimit(1)
                        .foregroundColor(.rTextPrimary)
                    Text(order.restaurantName)
                        .font(RFont.caption1)
                        .foregroundColor(.rTextSecondary)
                    HStack(spacing: 4) {
                        StatusBadge(status: order.status)
                        if order.status == .confirmed || order.status == .readyForPickup {
                            CountdownView(deadline: order.pickupDeadline)
                        }
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text(order.totalAmount == 0 ? "Free" : order.totalAmount.currencyFormatted)
                        .font(RFont.headline)
                        .foregroundStyle(Color.rOlive)
                    Text(order.createdAt.relativeFormatted())
                        .font(RFont.caption2)
                        .foregroundColor(.rTextSecondary)
                }
            }
            .padding(RSpace.sm)
            .background(Color.rCard)
            .clipShape(RoundedRectangle(cornerRadius: RRadius.md))
            .rShadow()
        }
        .buttonStyle(.plain)
    }

    private var statusIcon: String {
        switch order.status {
        case .pending:        return "hourglass"
        case .confirmed:      return "checkmark.circle"
        case .readyForPickup: return "bag.fill"
        case .completed:      return "star.fill"
        case .cancelled:      return "xmark.circle"
        case .noShow:         return "person.fill.xmark"
        case .expired:        return "clock.badge.xmark"
        }
    }
}

// MARK: - Order Detail
struct OrderDetailView: View {
    let order: Order
    @Environment(\.dismiss) var dismiss
    @State private var showQR = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: RSpace.lg) {
                    // Status banner
                    statusBanner

                    // QR Code
                    if order.status == .confirmed || order.status == .readyForPickup {
                        qrSection
                    }

                    // Order info
                    VStack(alignment: .leading, spacing: RSpace.sm) {
                        infoCard(title: "Order Details") {
                            infoRow("Item", order.listingTitle)
                            infoRow("Restaurant", order.restaurantName)
                            infoRow("Quantity", "\(order.quantity)")
                            infoRow("Total", order.totalAmount == 0 ? "Free" : order.totalAmount.currencyFormatted)
                            infoRow("Order ID", "#\(order.id.prefix(8).uppercased())")
                        }
                        infoCard(title: "Pickup") {
                            infoRow("Deadline", order.pickupDeadline.timeRemainingFormatted())
                        }
                    }
                    .padding(.horizontal, RSpace.lg)
                }
                .padding(.bottom, 100)
            }
            .background(Color.rBackground)
            .navigationTitle("Order Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }

    private var statusBanner: some View {
        HStack {
            Image(systemName: "checkmark.seal.fill")
                .font(.title)
            VStack(alignment: .leading) {
                Text(order.listingTitle).font(RFont.headline).foregroundColor(.white)
                Text(order.status.displayName).font(RFont.footnote).foregroundColor(.white.opacity(0.8))
            }
            Spacer()
        }
        .padding(RSpace.md)
        .background(Color.rOlive, in: RoundedRectangle(cornerRadius: RRadius.lg))
        .padding(.horizontal, RSpace.lg)
    }

    private var qrSection: some View {
        VStack(spacing: RSpace.sm) {
            Text("Show this at pickup")
                .font(RFont.headline)
                .foregroundColor(.rTextPrimary)
            ZStack {
                RoundedRectangle(cornerRadius: RRadius.lg)
                    .fill(Color.rCard)
                    .frame(width: 200, height: 200)
                    .rShadow()
                VStack(spacing: 8) {
                    Image(systemName: "qrcode")
                        .font(.system(size: 80))
                        .foregroundStyle(Color.rOlive)
                    Text(order.qrCode.prefix(8).uppercased())
                        .font(RFont.caption1)
                        .foregroundColor(.rTextSecondary)
                        .monospaced()
                }
            }
        }
    }

    private func infoCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: RSpace.sm) {
            Text(title).font(RFont.headline).foregroundColor(.rTextPrimary)
            VStack(spacing: 0) { content() }
                .padding(RSpace.sm)
                .background(Color.rCard)
                .clipShape(RoundedRectangle(cornerRadius: RRadius.md))
        }
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(RFont.subheadline).foregroundColor(.rTextSecondary)
            Spacer()
            Text(value).font(RFont.subheadline).foregroundColor(.rTextPrimary)
        }
        .padding(.vertical, 6)
    }
}
