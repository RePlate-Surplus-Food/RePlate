//
//  Conversations.swift
//  RePlate
//

import SwiftUI
import Supabase

enum ConversationStore {
    private struct Row: Decodable { let id: String }

    private struct NewConversation: Encodable {
        let orderId: String
        let customerId: String
        let restaurantId: String
        enum CodingKeys: String, CodingKey {
            case orderId = "order_id"
            case customerId = "customer_id"
            case restaurantId = "restaurant_id"
        }
    }

    /// The id of the chat for an order, creating it the first time either side needs it.
    static func open(orderId: String, customerId: String, restaurantId: String) async throws -> String {
        let existing: [Row] = try await supabase
            .from("conversations")
            .select("id")
            .eq("order_id", value: orderId)
            .limit(1)
            .execute()
            .value
        if let row = existing.first { return row.id }

        let created: Row = try await supabase
            .from("conversations")
            .insert(NewConversation(orderId: orderId, customerId: customerId, restaurantId: restaurantId))
            .select("id")
            .single()
            .execute()
            .value
        return created.id
    }
}

/// Opens the chat about one order, from either the customer's or the restaurant's side.
struct OrderChatView: View {
    let order: Order
    /// Name of the person or restaurant on the other end.
    let title: String

    @Environment(\.dismiss) private var dismiss
    @State private var conversation: Conversation?
    @State private var failed = false

    var body: some View {
        Group {
            if let conversation {
                ConversationView(conversation: conversation)
            } else {
                VStack(spacing: 16) {
                    if failed {
                        Text("The chat couldn't open. Check your connection and try again.")
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                            .foregroundColor(Theme.Colors.secondaryLabel)
                            .multilineTextAlignment(.center)
                        Button("Close") { dismiss() }
                            .foregroundColor(Theme.Colors.primary)
                    } else {
                        ProgressView()
                    }
                }
                .padding(32)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Theme.Colors.pageBackground)
            }
        }
        .task { await open() }
    }

    private func open() async {
        do {
            let id = try await ConversationStore.open(orderId: order.id,
                                                      customerId: order.customerId,
                                                      restaurantId: order.restaurantId)
            conversation = Conversation(
                id: id,
                orderId: order.id,
                order: order,
                participantIds: [order.customerId, order.restaurantId],
                participants: nil,
                lastMessage: nil,
                unreadCount: 0,
                updatedAt: Date(),
                restaurantName: title
            )
        } catch {
            failed = true
        }
    }
}
