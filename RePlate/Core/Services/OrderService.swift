import Foundation
import Combine

@MainActor
final class OrderService: ObservableObject {
    static let shared = OrderService()

    @Published var customerOrders: [Order] = []
    @Published var restaurantOrders: [Order] = []
    @Published var isLoading = false
    @Published var error: String?

    private init() {}

    // MARK: - Supabase row shape (snake_case)

    private struct SBOrder: Decodable {
        let id: String
        let listing_id: String?
        let customer_id: String
        let customer_name: String
        let restaurant_id: String
        let restaurant_name: String
        let listing_title: String
        let quantity: Int
        let total_amount: Double
        let status: String
        let pickup_deadline: Date?
        let qr_code: String
        let created_at: Date
        let completed_at: Date?
        let payment_intent_id: String?
        let special_instructions: String?

        func toOrder() -> Order {
            Order(
                id: id,
                listingId: listing_id ?? "",
                customerId: customer_id,
                customerName: customer_name,
                restaurantId: restaurant_id,
                restaurantName: restaurant_name,
                listingTitle: listing_title,
                quantity: quantity,
                totalAmount: total_amount,
                status: OrderStatus(rawValue: status) ?? .pending,
                pickupDeadline: pickup_deadline ?? Date().addingTimeInterval(3600),
                qrCode: qr_code,
                createdAt: created_at,
                completedAt: completed_at,
                paymentIntentId: payment_intent_id,
                specialInstructions: special_instructions
            )
        }
    }

    // MARK: - Fetch

    func fetchCustomerOrders(customerId: String) async {
        isLoading = true
        error = nil
        defer { isLoading = false }
        do {
            let rows: [SBOrder] = try await SupabaseHTTP.get("/orders", query: [
                "customer_id": "eq.\(customerId)",
                "order": "created_at.desc"
            ])
            customerOrders = rows.map { $0.toOrder() }
        } catch {
            self.error = "Could not load your orders"
            customerOrders = []
        }
    }

    func fetchRestaurantOrders(restaurantId: String) async {
        isLoading = true
        error = nil
        defer { isLoading = false }
        do {
            let rows: [SBOrder] = try await SupabaseHTTP.get("/orders", query: [
                "restaurant_id": "eq.\(restaurantId)",
                "order": "created_at.desc"
            ])
            restaurantOrders = rows.map { $0.toOrder() }
        } catch {
            self.error = "Could not load restaurant orders"
            restaurantOrders = []
        }
    }

    // MARK: - Place Order
    // Uses the place_order RPC which atomically:
    //  • validates availability
    //  • inserts the order row
    //  • increments listing.quantity_claimed
    //  • writes notifications for both sides

    func placeOrder(listing: Listing, quantity: Int, customerId: String, paymentIntentId: String?) async throws -> Order {
        isLoading = true
        defer { isLoading = false }

        var params: [String: Any] = [
            "p_listing_id": listing.id,
            "p_customer_id": customerId,
            "p_customer_name": AuthService.shared.currentUser?.name ?? "Customer",
            "p_quantity": quantity
        ]
        if let pid = paymentIntentId { params["p_payment_intent_id"] = pid }

        let rows: [SBOrder] = try await SupabaseHTTP.rpc("place_order", params: params)
        guard let row = rows.first else { throw URLError(.cannotParseResponse) }
        let order = row.toOrder()
        customerOrders.insert(order, at: 0)

        // Schedule a local pickup reminder 15 min before deadline
        NotificationService.shared.schedulePickupReminder(order: order)

        return order
    }

    // MARK: - Update Status
    // Also notifies the customer when restaurant changes status.

    func updateOrderStatus(orderId: String, status: OrderStatus) async throws {
        var body: [String: Any] = ["status": status.rawValue]
        if status == .completed { body["completed_at"] = ISO8601DateFormatter().string(from: Date()) }

        try await SupabaseHTTP.patch("/orders",
            query: ["id": "eq.\(orderId)"],
            body: body
        )

        // Optimistic local update
        if let idx = restaurantOrders.firstIndex(where: { $0.id == orderId }) {
            restaurantOrders[idx].status = status
            if status == .completed { restaurantOrders[idx].completedAt = Date() }
        }
        if let idx = customerOrders.firstIndex(where: { $0.id == orderId }) {
            customerOrders[idx].status = status
            if status == .completed { customerOrders[idx].completedAt = Date() }
        }

        // Notify customer when restaurant marks ready/completed
        if (status == .readyForPickup || status == .completed),
           let order = restaurantOrders.first(where: { $0.id == orderId }) {
            let title = status == .readyForPickup ? "Your order is ready! 🛍️" : "Order completed ✅"
            let body = status == .readyForPickup
                ? "Your \(order.listingTitle) is ready for pickup."
                : "Thanks for rescuing food! Check your impact stats."
            try? await SupabaseHTTP.post("/notifications", body: [
                "user_id": order.customerId,
                "type": status == .readyForPickup ? "pickupReminder" : "orderCompleted",
                "title": title,
                "body": body,
                "reference_id": orderId
            ])
        }
    }

    func verifyQRCode(_ code: String) async -> Bool {
        let rows: [SBOrder]? = try? await SupabaseHTTP.get("/orders", query: [
            "qr_code": "eq.\(code)",
            "limit": "1"
        ])
        return rows?.isEmpty == false
    }

    func cancelOrder(orderId: String) async throws {
        try await SupabaseHTTP.patch("/orders",
            query: ["id": "eq.\(orderId)"],
            body: ["status": "cancelled"]
        )
        if let idx = customerOrders.firstIndex(where: { $0.id == orderId }) {
            customerOrders[idx].status = .cancelled
        }
    }
}
