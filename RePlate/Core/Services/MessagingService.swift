import Foundation

@MainActor
final class MessagingService: ObservableObject {
    @Published var conversations: [Conversation] = []
    @Published var messages: [Message] = []
    @Published var isLoading = false
    @Published var error: String?

    // MARK: - Supabase row types

    private struct SBConversation: Decodable {
        let id: String
        let customer_id: String
        let restaurant_id: String
        let order_id: String?
        let created_at: Date
        let updated_at: Date
        let restaurants: SBRestaurant?
        let last_message: [SBMessage]?

        struct SBRestaurant: Decodable {
            let name: String
        }
    }

    private struct SBMessage: Decodable {
        let id: String
        let conversation_id: String
        let sender_id: String
        let content: String
        let message_type: String
        let read: Bool
        let created_at: Date
    }

    // MARK: - Conversations

    func loadConversations() async {
        guard let uid = SupabaseHTTP.supabaseUserId else {
            // Not authenticated with real Supabase — show empty
            conversations = []
            return
        }
        isLoading = true
        error = nil
        defer { isLoading = false }

        do {
            // No customer_id filter — RLS returns only rows the user is party to
            // (either as customer_id or as owner of the linked restaurant)
            let sbConvs: [SBConversation] = try await SupabaseHTTP.get(
                "/conversations",
                query: [
                    "select": "id,customer_id,restaurant_id,order_id,created_at,updated_at,restaurants(name)",
                    "order": "updated_at.desc"
                ]
            )

            // For each conversation, fetch the latest message
            var result: [Conversation] = []
            await withTaskGroup(of: (SBConversation, SBMessage?)?.self) { group in
                for conv in sbConvs {
                    group.addTask {
                        let msgs: [SBMessage]? = try? await SupabaseHTTP.get(
                            "/messages",
                            query: [
                                "conversation_id": "eq.\(conv.id)",
                                "select": "id,conversation_id,sender_id,content,message_type,read,created_at",
                                "order": "created_at.desc",
                                "limit": "1"
                            ]
                        )
                        return (conv, msgs?.first)
                    }
                }
                for await pair in group {
                    guard let (conv, lastMsg) = pair else { continue }
                    let unread: Int
                    if let msg = lastMsg, msg.sender_id != uid, !msg.read { unread = 1 } else { unread = 0 }
                    let restaurantName = conv.restaurants?.name ?? "Restaurant"
                    let c = Conversation(
                        id: conv.id,
                        participantIds: [conv.customer_id, conv.restaurant_id],
                        participantNames: [restaurantName],
                        lastMessage: lastMsg?.content ?? "No messages yet",
                        lastMessageAt: lastMsg?.created_at ?? conv.updated_at,
                        unreadCount: unread,
                        orderId: conv.order_id
                    )
                    result.append(c)
                }
            }
            // Re-sort by lastMessageAt descending (task group doesn't preserve order)
            conversations = result.sorted { $0.lastMessageAt > $1.lastMessageAt }
        } catch {
            self.error = "Could not load conversations"
            conversations = []
        }
    }

    // MARK: - Messages

    func loadMessages(conversationId: String) async {
        isLoading = true
        error = nil
        defer { isLoading = false }

        do {
            let sbMsgs: [SBMessage] = try await SupabaseHTTP.get(
                "/messages",
                query: [
                    "conversation_id": "eq.\(conversationId)",
                    "select": "id,conversation_id,sender_id,content,message_type,read,created_at",
                    "order": "created_at.asc"
                ]
            )
            messages = sbMsgs.map { m in
                Message(
                    id: m.id,
                    conversationId: m.conversation_id,
                    senderId: m.sender_id,
                    senderName: "",
                    text: m.content,
                    createdAt: m.created_at,
                    isRead: m.read
                )
            }
            // Mark incoming unread messages as read
            await markRead(conversationId: conversationId)
        } catch {
            self.error = "Could not load messages"
        }
    }

    // MARK: - Send

    func sendMessage(conversationId: String, senderId: String, text: String) async throws {
        try await SupabaseHTTP.post("/messages", body: [
            "conversation_id": conversationId,
            "sender_id": senderId,
            "content": text,
            "message_type": "text",
            "read": false
        ])
    }

    // MARK: - Mark read

    private func markRead(conversationId: String) async {
        guard let uid = SupabaseHTTP.supabaseUserId else { return }
        try? await SupabaseHTTP.patch(
            "/messages",
            query: [
                "conversation_id": "eq.\(conversationId)",
                "sender_id": "neq.\(uid)",
                "read": "eq.false"
            ],
            body: ["read": true]
        )
    }
}
