import Foundation
import UserNotifications
import Combine

@MainActor
final class NotificationService: ObservableObject {
    static let shared = NotificationService()

    @Published var notifications: [AppNotification] = []
    @Published var unreadCount: Int = 0
    @Published var permissionGranted = false

    private init() {}

    // MARK: - Supabase row shape (snake_case)

    private struct SBNotification: Decodable {
        let id: String
        let user_id: String
        let type: String
        let title: String
        let body: String
        let is_read: Bool
        let reference_id: String?
        let created_at: Date

        func toAppNotification() -> AppNotification {
            AppNotification(
                id: id,
                type: NotificationType(rawValue: type) ?? .message,
                title: title,
                body: body,
                createdAt: created_at,
                isRead: is_read,
                referenceId: reference_id
            )
        }
    }

    // MARK: - Permission

    func requestPermission() async {
        let center = UNUserNotificationCenter.current()
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            permissionGranted = granted
        } catch {}
    }

    // MARK: - Load from Supabase

    func loadNotifications() async {
        guard let uid = SupabaseHTTP.supabaseUserId else {
            notifications = []
            unreadCount = 0
            return
        }
        do {
            let rows: [SBNotification] = try await SupabaseHTTP.get("/notifications", query: [
                "user_id": "eq.\(uid)",
                "order": "created_at.desc",
                "limit": "50"
            ])
            notifications = rows.map { $0.toAppNotification() }
            unreadCount = notifications.filter { !$0.isRead }.count
        } catch {
            // Keep existing notifications on failure rather than wiping them
        }
    }

    // MARK: - Mark read

    func markRead(id: String) {
        if let idx = notifications.firstIndex(where: { $0.id == id }) {
            notifications[idx].isRead = true
        }
        unreadCount = notifications.filter { !$0.isRead }.count
        Task {
            try? await SupabaseHTTP.patch("/notifications",
                query: ["id": "eq.\(id)"],
                body: ["is_read": true]
            )
        }
    }

    func markAllRead() {
        for i in notifications.indices { notifications[i].isRead = true }
        unreadCount = 0
        guard let uid = SupabaseHTTP.supabaseUserId else { return }
        Task {
            try? await SupabaseHTTP.patch("/notifications",
                query: ["user_id": "eq.\(uid)", "is_read": "eq.false"],
                body: ["is_read": true]
            )
        }
    }

    // MARK: - Local pickup reminder (UNNotificationCenter)
    // Fires 15 minutes before the pickup deadline while app may be backgrounded.

    func schedulePickupReminder(order: Order) {
        let content = UNMutableNotificationContent()
        content.title = "Pickup Reminder"
        content.body = "Your \(order.listingTitle) is ready. Pickup closes soon!"
        content.sound = .default

        let fireDate = order.pickupDeadline.addingTimeInterval(-900)
        guard fireDate > Date() else { return }
        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute], from: fireDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(
            identifier: "pickup_\(order.id)", content: content, trigger: trigger
        )
        UNUserNotificationCenter.current().add(request)
    }

    // MARK: - New-listing local notification
    // Call after fetchNearbyListings if new listings appeared since last fetch.

    func scheduleNewListingAlert(listing: Listing) {
        let content = UNMutableNotificationContent()
        content.title = "New deal near you 🍽️"
        content.body = "\(listing.restaurantName) posted \(listing.title) — \(listing.discountPercentage)% off!"
        content.sound = .default
        let request = UNNotificationRequest(
            identifier: "listing_\(listing.id)",
            content: content,
            trigger: nil  // fire immediately
        )
        UNUserNotificationCenter.current().add(request)
    }
}
