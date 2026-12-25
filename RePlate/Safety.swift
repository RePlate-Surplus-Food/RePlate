//
//  Safety.swift
//  RePlate
//
//  What the App Store asks of apps with user-written content (guideline 1.2),
//  plus switches for features that aren't ready to ship.
//

import Foundation

enum FeatureFlags {
    /// Off until the ai-food-assistant function in Supabase has been redeployed.
    /// The assistant asks permission before anything is sent to Anthropic.
    static let aiAssistant = false

    /// Order and message alerts. Needs the Push Notifications capability in Xcode and
    /// the send-push function (docs/NOTIFICATIONS.md). Pickup reminders work without it.
    static let pushAlerts = false
}

/// Stops abusive wording before it is posted or sent.
enum ContentFilter {
    private static let banned = [
        "fuck", "fucking", "fucker", "motherfucker", "shit", "bitch", "cunt",
        "asshole", "dickhead", "whore", "slut", "nigger", "nigga", "faggot",
        "retard", "kike", "chink", "spic", "tranny", "kys", "kill yourself",
        "rape", "porn"
    ]

    private static let pattern = "\\b(" + banned.joined(separator: "|") + ")s?\\b"

    static let message = "That wording isn't allowed on Olive. Please change it and try again."

    static func isObjectionable(_ texts: String...) -> Bool {
        texts.contains {
            $0.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
        }
    }
}

/// Restaurants this person has blocked. Kept on the phone.
enum BlockList {
    private static let key = "blocked.restaurants"

    static var restaurants: Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: key) ?? [])
    }

    static func set(_ id: String, blocked: Bool) {
        var all = restaurants
        if blocked { all.insert(id.lowercased()) } else { all.remove(id.lowercased()) }
        UserDefaults.standard.set(Array(all), forKey: key)
    }

    static func contains(_ id: String) -> Bool { restaurants.contains(id.lowercased()) }

    static func clear() { UserDefaults.standard.removeObject(forKey: key) }
}
