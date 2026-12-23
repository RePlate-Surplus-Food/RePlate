import Foundation
import CoreLocation

// MARK: - User
enum AccountType: String, Codable, CaseIterable {
    case customer   = "customer"
    case restaurant = "restaurant"
}

struct RUser: Identifiable, Codable {
    var id: String
    var name: String
    var email: String
    var phone: String?
    var avatarURL: String?
    var accountType: AccountType
    var createdAt: Date
    var mealsSaved: Int
    var co2Reduced: Double
    var isVerified: Bool

    static let preview = RUser(
        id: UUID().uuidString,
        name: "Alex Johnson",
        email: "alex@example.com",
        phone: "+1 555 0100",
        avatarURL: nil,
        accountType: .customer,
        createdAt: Date(),
        mealsSaved: 47,
        co2Reduced: 23.5,
        isVerified: true
    )
}

// MARK: - Restaurant Profile
struct RestaurantProfile: Identifiable, Codable {
    var id: String
    var ownerId: String
    var name: String
    var logoURL: String?
    var coverURL: String?
    var cuisineType: String
    var address: String
    var latitude: Double
    var longitude: Double
    var isVerified: Bool
    var totalMealsSaved: Int
    var totalRevenue: Double
    var co2Reduced: Double
    var rating: Double
    var reviewCount: Int
    var pickupInstructions: String

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    static let preview = RestaurantProfile(
        id: UUID().uuidString,
        ownerId: UUID().uuidString,
        name: "The Green Table",
        logoURL: nil,
        coverURL: nil,
        cuisineType: "Mediterranean",
        address: "123 Main St, San Francisco, CA",
        latitude: 37.7749,
        longitude: -122.4194,
        isVerified: true,
        totalMealsSaved: 312,
        totalRevenue: 1840.50,
        co2Reduced: 156.0,
        rating: 4.8,
        reviewCount: 94,
        pickupInstructions: "Come to the front desk and show your QR code."
    )
}

// MARK: - Listing
enum FoodCategory: String, Codable, CaseIterable {
    case bakery     = "Bakery"
    case pizza      = "Pizza"
    case sushi      = "Sushi"
    case salads     = "Salads"
    case burgers    = "Burgers"
    case asian      = "Asian"
    case italian    = "Italian"
    case mexican    = "Mexican"
    case vegan      = "Vegan"
    case desserts   = "Desserts"
    case beverages  = "Beverages"
    case other      = "Other"

    var icon: String {
        switch self {
        case .bakery:    return "🥐"
        case .pizza:     return "🍕"
        case .sushi:     return "🍱"
        case .salads:    return "🥗"
        case .burgers:   return "🍔"
        case .asian:     return "🍜"
        case .italian:   return "🍝"
        case .mexican:   return "🌮"
        case .vegan:     return "🌱"
        case .desserts:  return "🍰"
        case .beverages: return "☕"
        case .other:     return "🍽️"
        }
    }
}

enum ListingStatus: String, Codable {
    case active   = "active"
    case claimed  = "claimed"
    case expired  = "expired"
    case draft    = "draft"
}

struct Listing: Identifiable, Codable {
    var id: String
    var restaurantId: String
    var restaurantName: String
    var restaurantLogoURL: String?
    var title: String
    var description: String
    var category: FoodCategory
    var imageURLs: [String]
    var originalPrice: Double
    var discountedPrice: Double
    var isFree: Bool
    var quantity: Int
    var quantityClaimed: Int
    var pickupStart: Date
    var pickupEnd: Date
    var status: ListingStatus
    var latitude: Double
    var longitude: Double
    var address: String
    var distanceMeters: Double?
    var createdAt: Date
    var tags: [String]

    var discountPercentage: Int {
        guard originalPrice > 0 else { return 100 }
        return Int(((originalPrice - discountedPrice) / originalPrice) * 100)
    }

    var isAlmostGone: Bool {
        quantityClaimed >= (quantity - 1) && quantity > 0
    }

    var remainingQuantity: Int {
        max(0, quantity - quantityClaimed)
    }

    var pickupWindowFormatted: String {
        let fmt = DateFormatter()
        fmt.dateFormat = "h:mm a"
        return "\(fmt.string(from: pickupStart)) – \(fmt.string(from: pickupEnd))"
    }

    var distanceFormatted: String {
        guard let d = distanceMeters else { return "Nearby" }
        if d < 1000 { return "\(Int(d))m" }
        return String(format: "%.1fkm", d / 1000)
    }

    static let preview = Listing(
        id: UUID().uuidString,
        restaurantId: UUID().uuidString,
        restaurantName: "The Green Table",
        restaurantLogoURL: nil,
        title: "Sourdough & Pastry Box",
        description: "Fresh-baked sourdough loaves and assorted pastries from today's batch.",
        category: .bakery,
        imageURLs: [],
        originalPrice: 28.00,
        discountedPrice: 9.00,
        isFree: false,
        quantity: 5,
        quantityClaimed: 3,
        pickupStart: Date().addingTimeInterval(3600),
        pickupEnd: Date().addingTimeInterval(7200),
        status: .active,
        latitude: 37.7749,
        longitude: -122.4194,
        address: "123 Main St, San Francisco",
        distanceMeters: 450,
        createdAt: Date(),
        tags: ["fresh", "vegan-friendly"]
    )

    static let previews: [Listing] = [
        preview,
        Listing(
            id: UUID().uuidString,
            restaurantId: UUID().uuidString,
            restaurantName: "Sakura Sushi",
            restaurantLogoURL: nil,
            title: "Premium Sushi Platter",
            description: "Chef's selection of nigiri and maki rolls.",
            category: .sushi,
            imageURLs: [],
            originalPrice: 45.00,
            discountedPrice: 15.00,
            isFree: false,
            quantity: 3,
            quantityClaimed: 1,
            pickupStart: Date().addingTimeInterval(1800),
            pickupEnd: Date().addingTimeInterval(5400),
            status: .active,
            latitude: 37.776,
            longitude: -122.418,
            address: "456 Oak Ave, San Francisco",
            distanceMeters: 820,
            createdAt: Date(),
            tags: ["premium", "seafood"]
        ),
        Listing(
            id: UUID().uuidString,
            restaurantId: UUID().uuidString,
            restaurantName: "Verde Kitchen",
            restaurantLogoURL: nil,
            title: "Farm Salad Bundle",
            description: "Three large farm-fresh salads with dressing.",
            category: .salads,
            imageURLs: [],
            originalPrice: 18.00,
            discountedPrice: 0,
            isFree: true,
            quantity: 3,
            quantityClaimed: 0,
            pickupStart: Date().addingTimeInterval(900),
            pickupEnd: Date().addingTimeInterval(3600),
            status: .active,
            latitude: 37.773,
            longitude: -122.421,
            address: "789 Elm St, San Francisco",
            distanceMeters: 1200,
            createdAt: Date(),
            tags: ["free", "vegan", "organic"]
        )
    ]
}

// MARK: - Order
enum OrderStatus: String, Codable {
    case pending    = "pending"
    case confirmed  = "confirmed"
    case readyForPickup = "readyForPickup"
    case completed  = "completed"
    case cancelled  = "cancelled"
    case noShow     = "noShow"
    case expired    = "expired"

    var displayName: String {
        switch self {
        case .pending:        return "Pending"
        case .confirmed:      return "Confirmed"
        case .readyForPickup: return "Ready for Pickup"
        case .completed:      return "Completed"
        case .cancelled:      return "Cancelled"
        case .noShow:         return "No Show"
        case .expired:        return "Expired"
        }
    }
}

struct Order: Identifiable, Codable {
    var id: String
    var listingId: String
    var customerId: String
    var customerName: String
    var restaurantId: String
    var restaurantName: String
    var listingTitle: String
    var quantity: Int
    var totalAmount: Double
    var status: OrderStatus
    var pickupDeadline: Date
    var qrCode: String
    var createdAt: Date
    var completedAt: Date?
    var paymentIntentId: String?
    var specialInstructions: String?

    var isExpiringSoon: Bool {
        pickupDeadline.timeIntervalSinceNow < 900
    }

    static let preview = Order(
        id: UUID().uuidString,
        listingId: UUID().uuidString,
        customerId: UUID().uuidString,
        customerName: "Alex Johnson",
        restaurantId: UUID().uuidString,
        restaurantName: "The Green Table",
        listingTitle: "Sourdough & Pastry Box",
        quantity: 1,
        totalAmount: 9.00,
        status: .confirmed,
        pickupDeadline: Date().addingTimeInterval(3600),
        qrCode: UUID().uuidString,
        createdAt: Date(),
        completedAt: nil,
        paymentIntentId: nil,
        specialInstructions: nil
    )
}

// MARK: - Message
struct Message: Identifiable, Codable {
    var id: String
    var conversationId: String
    var senderId: String
    var senderName: String
    var text: String
    var createdAt: Date
    var isRead: Bool

    static let preview = Message(
        id: UUID().uuidString,
        conversationId: UUID().uuidString,
        senderId: UUID().uuidString,
        senderName: "The Green Table",
        text: "Your order is ready for pickup! Please come to the front entrance.",
        createdAt: Date().addingTimeInterval(-120),
        isRead: false
    )
}

struct Conversation: Identifiable, Codable, Hashable {
    var id: String
    var participantIds: [String]
    var participantNames: [String]
    var lastMessage: String
    var lastMessageAt: Date
    var unreadCount: Int
    var orderId: String?
}

// MARK: - Notification
enum NotificationType: String, Codable {
    case orderConfirmed   = "orderConfirmed"
    case pickupReminder   = "pickupReminder"
    case newListing       = "newListing"
    case impactMilestone  = "impactMilestone"
    case orderCompleted   = "orderCompleted"
    case message          = "message"
    case noShow           = "noShow"
}

struct AppNotification: Identifiable, Codable {
    var id: String
    var type: NotificationType
    var title: String
    var body: String
    var createdAt: Date
    var isRead: Bool
    var referenceId: String?

    var icon: String {
        switch type {
        case .orderConfirmed:   return "checkmark.circle.fill"
        case .pickupReminder:   return "clock.fill"
        case .newListing:       return "tag.fill"
        case .impactMilestone:  return "leaf.fill"
        case .orderCompleted:   return "star.fill"
        case .message:          return "message.fill"
        case .noShow:           return "exclamationmark.triangle.fill"
        }
    }
}

// MARK: - Impact Stats
struct ImpactStats: Codable {
    var totalMealsSaved: Int
    var totalCO2Reduced: Double
    var totalFoodRescued: Double
    var totalUsers: Int
    var totalRestaurants: Int

    static let community = ImpactStats(
        totalMealsSaved: 14_820,
        totalCO2Reduced: 7_410.0,
        totalFoodRescued: 22_230.0,
        totalUsers: 8_340,
        totalRestaurants: 284
    )
}
