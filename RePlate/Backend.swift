//
//  Backend.swift
//  RePlate
//
//  The reads and writes several screens share.
//

import SwiftUI
import Supabase

enum RestaurantStore {
    /// The id of the restaurant this account runs, or nil if it has none yet.
    static func id(ownedBy userId: String) async throws -> String? {
        struct Row: Decodable { let id: String }
        let rows: [Row] = try await supabase.from("restaurants")
            .select("id")
            .eq("owner_id", value: userId)
            .limit(1)
            .execute()
            .value
        return rows.first?.id
    }

    static func mine() async throws -> String? {
        guard let uid = supabase.auth.currentSession?.user.id.uuidString else {
            throw AccountError.signedOut
        }
        return try await id(ownedBy: uid)
    }
}

enum OrderStore {
    static func setStatus(_ status: String, orderId: String) async throws {
        var fields = ["status": status]
        if status == "completed" { fields["completed_at"] = ISO8601DateFormatter().string(from: Date()) }
        // Asking for the row back turns a silently ignored update into an error.
        struct Row: Decodable { let id: String }
        let rows: [Row] = try await supabase.from("orders")
            .update(fields)
            .eq("id", value: orderId)
            .select("id")
            .execute()
            .value
        if rows.isEmpty { throw BackendError.notSaved }
        await Alerts.refresh()
    }
}

enum BackendError: LocalizedError {
    case notSaved
    var errorDescription: String? { "That change wasn't saved. Please try again." }
}

/// Reports, support messages and verification requests all land in the `reports` table,
/// where they can be read in the Supabase dashboard.
enum ReportStore {
    static func send(type: String, targetId: String, reason: String) async -> Bool {
        guard let uid = supabase.auth.currentSession?.user.id.uuidString else { return false }
        do {
            try await supabase.from("reports")
                .insert(["reporter_id": uid,
                         "target_type": type,
                         "target_id": targetId,
                         "reason": reason])
                .execute()
            return true
        } catch {
            return false
        }
    }
}

enum ImageStore {
    /// Uploads into this account's own folder and returns the public address.
    static func upload(_ jpeg: Data, bucket: String, name: String) async throws -> String {
        guard let uid = supabase.auth.currentSession?.user.id.uuidString.lowercased() else {
            throw AccountError.signedOut
        }
        let path = "\(uid)/\(name)"
        try await supabase.storage.from(bucket)
            .upload(path, data: jpeg, options: FileOptions(contentType: "image/jpeg", upsert: true))
        return try supabase.storage.from(bucket).getPublicURL(path: path).absoluteString
    }

    /// Photos go when the account does. Only run after the account is deleted.
    static func removeAll(ownedBy uid: String) async {
        for bucket in ["avatars", "restaurant-images", "listing-images"] {
            guard let files = try? await supabase.storage.from(bucket).list(path: uid),
                  !files.isEmpty else { continue }
            _ = try? await supabase.storage.from(bucket).remove(paths: files.map { "\(uid)/\($0.name)" })
        }
    }

    static func saveAvatar(_ jpeg: Data) async throws -> String {
        let url = try await upload(jpeg, bucket: "avatars", name: "profile-\(Int(Date().timeIntervalSince1970)).jpg")
        guard let uid = supabase.auth.currentSession?.user.id.uuidString else { throw AccountError.signedOut }
        try await supabase.from("profiles").update(["profile_image_url": url]).eq("id", value: uid).execute()
        RePlateAuthService.shared.currentUser?.profileImageURL = url
        return url
    }

    static func saveLogo(_ jpeg: Data) async throws {
        let url = try await upload(jpeg, bucket: "restaurant-images", name: "logo-\(Int(Date().timeIntervalSince1970)).jpg")
        guard let id = try await RestaurantStore.mine() else { throw BackendError.notSaved }
        try await supabase.from("restaurants").update(["image_url": url]).eq("id", value: id).execute()
    }
}

/// A photo chosen during sign-up can't be uploaded until the email is confirmed, so it
/// waits on the phone until the first sign-in.
enum PendingUploads {
    enum Kind: String, CaseIterable { case avatar, logo }

    private static func file(_ kind: Kind, email: String) -> URL {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("pending-\(kind.rawValue)-\(email.lowercased())")
    }

    static func keep(_ image: UIImage, as kind: Kind, email: String) {
        try? image.jpegData(compressionQuality: 0.8)?.write(to: file(kind, email: email))
    }

    static func upload() async {
        guard let email = supabase.auth.currentSession?.user.email else { return }
        for kind in Kind.allCases {
            let url = file(kind, email: email)
            guard let jpeg = try? Data(contentsOf: url) else { continue }
            do {
                switch kind {
                case .avatar: _ = try await ImageStore.saveAvatar(jpeg)
                case .logo:   try await ImageStore.saveLogo(jpeg)
                }
                try? FileManager.default.removeItem(at: url)
            } catch {
                // Left in place to try again at the next sign-in
            }
        }
    }
}

/// Real totals, worked out from completed orders.
struct Impact {
    var meals = 0
    var pickups = 0
    var money = 0.0          // spent by a customer, or earned by a restaurant
    var saved = 0.0          // what a customer didn't pay
    var co2: Double { Double(meals) * 2.5 }   // estimate: about 2.5 kg CO₂e per meal

    struct Row: Decodable {
        let quantity: Int
        let totalAmount: Double
        let createdAt: Date
        let listings: Price?
        struct Price: Decodable {
            let originalPrice: Double?
            enum CodingKeys: String, CodingKey { case originalPrice = "original_price" }
        }
        enum CodingKeys: String, CodingKey {
            case quantity, listings
            case totalAmount = "total_amount"
            case createdAt = "created_at"
        }
    }

    static func total(_ rows: [Row]) -> Impact {
        var impact = Impact()
        for row in rows {
            impact.meals += row.quantity
            impact.pickups += 1
            impact.money += row.totalAmount
            if let original = row.listings?.originalPrice {
                impact.saved += max(0, original * Double(row.quantity) - row.totalAmount)
            }
        }
        return impact
    }

    private static func completed(_ column: String, _ id: String) async -> [Row] {
        (try? await supabase.from("orders")
            .select("quantity, total_amount, created_at, listings(original_price)")
            .eq(column, value: id)
            .eq("status", value: "completed")
            .execute()
            .value) ?? []
    }

    static func customerRows() async -> [Row] {
        if DemoData.isScreenshotMode { return [] }
        guard let uid = supabase.auth.currentSession?.user.id.uuidString else { return [] }
        return await completed("customer_id", uid)
    }

    static func restaurantRows() async -> [Row] {
        if DemoData.isScreenshotMode { return [] }
        guard let id = try? await RestaurantStore.mine() else { return [] }
        return await completed("restaurant_id", id)
    }
}

/// Camera for taking a photo of the food.
struct CameraPicker: UIViewControllerRepresentable {
    let onPick: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    static var isAvailable: Bool { UIImagePickerController.isSourceTypeAvailable(.camera) }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage { parent.onPick(image) }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.dismiss() }
    }
}
