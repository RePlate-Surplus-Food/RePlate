//
//  Alerts.swift
//  RePlate
//
//  Notifications. iOS puts the app icon on every one of them.
//    • Pickup reminders are scheduled by the phone itself.
//    • Order and message alerts come from the send-push function, once
//      FeatureFlags.pushAlerts is on (see docs/NOTIFICATIONS.md).
//

import UIKit
import UserNotifications
import Combine
import Supabase

/// Where a tapped alert leads.
final class AlertRouter: ObservableObject {
    static let shared = AlertRouter()
    @Published var tab: AppState.Tab?
    @Published var conversationId: String?

    func open(tab name: String?, conversationId id: String?) {
        conversationId = id
        tab = name == "messages" ? .messages : .orders
    }
}

enum Alerts {
    /// How long before a pickup window closes the reminder arrives.
    private static let lead: TimeInterval = 30 * 60
    private static let prefix = "pickup."
    private static let tokenKey = "push.token"

    private static var center: UNUserNotificationCenter { .current() }

    private static func allowed() async -> Bool {
        let status = await center.notificationSettings().authorizationStatus
        return status == .authorized || status == .provisional
    }

    /// Called after a first reservation or listing, when the reason to allow alerts is obvious.
    static func askIfNeeded() async {
        if await center.notificationSettings().authorizationStatus == .notDetermined {
            _ = try? await center.requestAuthorization(options: [.alert, .sound])
        }
        await refresh()
    }

    /// Brings reminders in line with the orders that are still open.
    static func refresh() async {
        guard await allowed(),
              let userId = supabase.auth.currentSession?.user.id.uuidString.lowercased() else { return }
        if FeatureFlags.pushAlerts { UIApplication.shared.registerForRemoteNotifications() }

        do {
            // The database only returns orders this person is part of
            let orders: [OpenOrder] = try await supabase.from("orders")
                .select("id, customer_id, pickup_window_end, restaurants(name)")
                .in("status", values: ["confirmed", "ready"])
                .gt("pickup_window_end", value: ISO8601DateFormatter().string(from: Date()))
                .execute()
                .value
            await removePending()
            for reminder in reminders(for: orders, userId: userId, now: Date()) {
                await schedule(reminder)
            }
        } catch {
            // Offline: keep the reminders already scheduled
        }
    }

    struct OpenOrder: Decodable {
        let id: String
        let customerId: String
        let pickupWindowEnd: Date
        let restaurants: Place?
        struct Place: Decodable { let name: String }

        enum CodingKeys: String, CodingKey {
            case id, restaurants
            case customerId = "customer_id"
            case pickupWindowEnd = "pickup_window_end"
        }
    }

    struct Reminder {
        let id: String
        let title: String
        let body: String
        let date: Date
    }

    /// A customer gets one reminder per order; a restaurant one per closing time.
    static func reminders(for orders: [OpenOrder], userId: String, now: Date) -> [Reminder] {
        func clock(_ date: Date) -> String { date.formatted(date: .omitted, time: .shortened) }

        let mine = orders.filter { $0.customerId.lowercased() == userId }
        var result = mine.map { order in
            Reminder(id: prefix + order.id,
                     title: "30 minutes left",
                     body: "Pick up from \(order.restaurants?.name ?? "the restaurant") before \(clock(order.pickupWindowEnd)).",
                     date: order.pickupWindowEnd.addingTimeInterval(-lead))
        }

        let waiting = orders.filter { $0.customerId.lowercased() != userId }
        for (end, group) in Dictionary(grouping: waiting, by: \.pickupWindowEnd) {
            let count = group.count
            result.append(Reminder(
                id: prefix + "window.\(Int(end.timeIntervalSince1970))",
                title: "\(count) \(count == 1 ? "order" : "orders") still waiting",
                body: "The pickup window closes at \(clock(end)).",
                date: end.addingTimeInterval(-lead)))
        }
        return result.filter { $0.date > now }
    }

    static func schedule(_ reminder: Reminder) async {
        let content = UNMutableNotificationContent()
        content.title = reminder.title
        content.body = reminder.body
        content.sound = .default
        content.userInfo = ["tab": "orders"]
        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: max(1, reminder.date.timeIntervalSinceNow), repeats: false)
        try? await center.add(UNNotificationRequest(identifier: reminder.id, content: content, trigger: trigger))
    }

    private static func removePending() async {
        let ids = await center.pendingNotificationRequests().map(\.identifier)
            .filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    // MARK: - Push

    static func save(deviceToken: Data) async {
        let token = deviceToken.map { String(format: "%02x", $0) }.joined()
        #if DEBUG
        let environment = "sandbox"
        #else
        let environment = "production"
        #endif
        do {
            try await supabase.rpc("register_device",
                                   params: ["p_token": token, "p_environment": environment]).execute()
            UserDefaults.standard.set(token, forKey: tokenKey)
        } catch {
            // Tried again the next time the app opens
        }
    }

    /// Run before signing out, so this phone stops getting that account's alerts.
    static func forget() async {
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
        if let token = UserDefaults.standard.string(forKey: tokenKey) {
            _ = try? await supabase.from("device_tokens").delete().eq("token", value: token).execute()
            UserDefaults.standard.removeObject(forKey: tokenKey)
        }
    }
}
