import Foundation
import Combine

@MainActor
final class ListingService: ObservableObject {
    static let shared = ListingService()

    @Published var nearbyListings: [Listing] = []
    @Published var myListings: [Listing] = []
    @Published var isLoading = false
    @Published var error: String?

    private init() {}

    // MARK: - Supabase row shape (snake_case)

    private struct SBListing: Decodable {
        let id: String
        let restaurant_id: String
        let restaurant_name: String
        let restaurant_logo_url: String?
        let title: String
        let description: String
        let category: String
        let image_urls: [String]
        let original_price: Double
        let discounted_price: Double
        let is_free: Bool
        let quantity: Int
        let quantity_claimed: Int
        let pickup_start: Date
        let pickup_end: Date
        let status: String
        let latitude: Double
        let longitude: Double
        let address: String
        let created_at: Date
        let tags: [String]

        func toListing(userLat: Double = 37.7749, userLon: Double = -122.4194) -> Listing {
            let dlat = latitude - userLat
            let dlon = longitude - userLon
            let distMeters = sqrt(dlat * dlat + dlon * dlon) * 111_000
            return Listing(
                id: id,
                restaurantId: restaurant_id,
                restaurantName: restaurant_name,
                restaurantLogoURL: restaurant_logo_url,
                title: title,
                description: description,
                category: FoodCategory(rawValue: category) ?? .other,
                imageURLs: image_urls,
                originalPrice: original_price,
                discountedPrice: discounted_price,
                isFree: is_free,
                quantity: quantity,
                quantityClaimed: quantity_claimed,
                pickupStart: pickup_start,
                pickupEnd: pickup_end,
                status: ListingStatus(rawValue: status) ?? .active,
                latitude: latitude,
                longitude: longitude,
                address: address,
                distanceMeters: distMeters,
                createdAt: created_at,
                tags: tags
            )
        }
    }

    // MARK: - Fetch

    func fetchNearbyListings(latitude: Double = 37.7749, longitude: Double = -122.4194) async {
        isLoading = true
        error = nil
        defer { isLoading = false }
        do {
            let rows: [SBListing] = try await SupabaseHTTP.get("/listings", query: [
                "status": "eq.active",
                "order": "created_at.desc",
                "limit": "50"
            ])
            nearbyListings = rows
                .map { $0.toListing(userLat: latitude, userLon: longitude) }
                .sorted { ($0.distanceMeters ?? 0) < ($1.distanceMeters ?? 0) }
        } catch {
            self.error = "Could not load listings"
            nearbyListings = []
        }
    }

    func fetchMyListings(restaurantId: String) async {
        isLoading = true
        error = nil
        defer { isLoading = false }
        do {
            let rows: [SBListing] = try await SupabaseHTTP.get("/listings", query: [
                "restaurant_id": "eq.\(restaurantId)",
                "order": "created_at.desc"
            ])
            myListings = rows.map { $0.toListing() }
        } catch {
            self.error = "Could not load your listings"
            myListings = []
        }
    }

    func fetchListing(id: String) async -> Listing? {
        let rows: [SBListing]? = try? await SupabaseHTTP.get("/listings", query: [
            "id": "eq.\(id)",
            "limit": "1"
        ])
        return rows?.first?.toListing()
    }

    // MARK: - Create

    func createListing(_ listing: Listing) async throws {
        isLoading = true
        defer { isLoading = false }
        let iso = ISO8601DateFormatter()
        try await SupabaseHTTP.post("/listings", body: [
            "restaurant_id": listing.restaurantId,
            "restaurant_name": listing.restaurantName,
            "restaurant_logo_url": listing.restaurantLogoURL as Any,
            "title": listing.title,
            "description": listing.description,
            "category": listing.category.rawValue,
            "image_urls": listing.imageURLs,
            "original_price": listing.originalPrice,
            "discounted_price": listing.discountedPrice,
            "is_free": listing.isFree,
            "quantity": listing.quantity,
            "quantity_claimed": 0,
            "pickup_start": iso.string(from: listing.pickupStart),
            "pickup_end": iso.string(from: listing.pickupEnd),
            "status": listing.status.rawValue,
            "latitude": listing.latitude,
            "longitude": listing.longitude,
            "address": listing.address,
            "tags": listing.tags
        ])
        // Refresh my listings so the new one appears immediately
        await fetchMyListings(restaurantId: listing.restaurantId)
    }

    // MARK: - Update

    func updateListing(_ listing: Listing) async throws {
        let iso = ISO8601DateFormatter()
        try await SupabaseHTTP.patch("/listings",
            query: ["id": "eq.\(listing.id)"],
            body: [
                "title": listing.title,
                "description": listing.description,
                "category": listing.category.rawValue,
                "image_urls": listing.imageURLs,
                "original_price": listing.originalPrice,
                "discounted_price": listing.discountedPrice,
                "is_free": listing.isFree,
                "quantity": listing.quantity,
                "pickup_start": iso.string(from: listing.pickupStart),
                "pickup_end": iso.string(from: listing.pickupEnd),
                "status": listing.status.rawValue,
                "tags": listing.tags
            ]
        )
        if let idx = myListings.firstIndex(where: { $0.id == listing.id }) {
            myListings[idx] = listing
        }
    }

    func deleteListing(id: String) async throws {
        try await SupabaseHTTP.delete("/listings", query: ["id": "eq.\(id)"])
        myListings.removeAll { $0.id == id }
    }

    // MARK: - AI Recognition (stub — wire to Vision API in production)

    func recognizeFood(imageData: Data) async -> (title: String, category: FoodCategory)? {
        try? await Task.sleep(nanoseconds: 1_200_000_000)
        return ("Freshly Baked Bread", .bakery)
    }

    func suggestPrice(category: FoodCategory, originalPrice: Double) async -> Double {
        try? await Task.sleep(nanoseconds: 300_000_000)
        return (originalPrice * 0.35).rounded(toPlaces: 2)
    }

    // MARK: - Search (server-side filter)

    func search(query: String, category: FoodCategory?, maxDistance: Double?, maxPrice: Double?) async -> [Listing] {
        var params: [String: String] = ["status": "eq.active", "order": "created_at.desc"]
        if let cat = category {
            params["category"] = "eq.\(cat.rawValue)"
        }
        if let mp = maxPrice, mp > 0 {
            params["discounted_price"] = "lte.\(mp)"
        } else if maxPrice == 0 {
            params["is_free"] = "eq.true"
        }
        let rows: [SBListing] = (try? await SupabaseHTTP.get("/listings", query: params)) ?? []
        return rows
            .map { $0.toListing() }
            .filter { listing in
                query.isEmpty
                    || listing.title.localizedCaseInsensitiveContains(query)
                    || listing.restaurantName.localizedCaseInsensitiveContains(query)
                    || listing.description.localizedCaseInsensitiveContains(query)
            }
    }
}

extension Double {
    func rounded(toPlaces places: Int) -> Double {
        let divisor = pow(10.0, Double(places))
        return (self * divisor).rounded() / divisor
    }
}
