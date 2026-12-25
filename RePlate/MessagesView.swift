//
//  MessagesView.swift
//  RePlate
//
//  Created by Jyotika Sadani on 5/26/26.
//

import SwiftUI
import Supabase

struct MessagesView: View {
    @StateObject private var viewModel = MessagesViewModel()
    @State private var selectedConversation: Conversation?
    @ObservedObject private var router = AlertRouter.shared

    var body: some View {
        VStack(spacing: 0) {
            OliveHeader(title: "Messages")

            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 0) {
                    if viewModel.isLoading {
                        ProgressView().padding(.top, 48)
                    } else if viewModel.conversations.isEmpty {
                        OliveEmptyState(title: "No messages yet",
                                        message: "Open an order and tap Message to start a conversation about it.")
                    } else {
                        ForEach(viewModel.conversations) { conversation in
                            Button {
                                selectedConversation = conversation
                                hapticFeedback(.light)
                            } label: {
                                ConversationRow(conversation: conversation)
                            }
                            .buttonStyle(.plain)
                            OliveDivider(inset: 88)
                        }
                    }
                }
                .padding(.bottom, 110)
            }
            .refreshable { await viewModel.loadConversations() }
        }
        .oliveScreen()
        .task {
            await viewModel.loadConversations()
        }
        .task(id: router.conversationId) {
            // Opened from a message alert: go straight to that chat
            guard let id = router.conversationId else { return }
            await viewModel.loadConversations()
            selectedConversation = viewModel.conversations.first { $0.id.lowercased() == id.lowercased() }
            router.conversationId = nil
        }
        .sheet(item: $selectedConversation, onDismiss: { Task { await viewModel.loadConversations() } }) { conversation in
            ConversationView(conversation: conversation)
        }
    }
}

// MARK: - Conversation Row
struct ConversationRow: View {
    let conversation: Conversation

    private var displayName: String {
        conversation.restaurantName ?? conversation.order?.restaurant?.name ?? "Unknown Restaurant"
    }

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Theme.Colors.sand)
                .frame(width: 56, height: 56)
                .overlay {
                    Text(displayName.prefix(1).uppercased())
                        .font(Theme.display(22, .semibold))
                        .foregroundColor(Theme.Colors.label)
                }

            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(displayName)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(Theme.Colors.label)
                        .lineLimit(1)
                    Spacer()
                    if let lastMessage = conversation.lastMessage {
                        Text(lastMessage.timestamp.formatted(date: .omitted, time: .shortened))
                            .font(.system(size: 13))
                            .foregroundColor(Theme.Colors.secondaryLabel)
                    }
                }
                HStack {
                    Text(conversation.lastMessage?.content ?? " ")
                        .font(.system(size: 15))
                        .foregroundColor(Theme.Colors.secondaryLabel)
                        .lineLimit(1)
                    Spacer()
                    if conversation.unreadCount > 0 {
                        Text("\(conversation.unreadCount)")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                            .frame(minWidth: 22, minHeight: 22)
                            .background(Theme.Colors.primary, in: Circle())
                    }
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .frame(minHeight: 72)
        .contentShape(Rectangle())
    }
}

// MARK: - Conversation View
struct ConversationView: View {
    @Environment(\.dismiss) var dismiss
    let conversation: Conversation
    @State private var messageText   = ""
    @State private var messages: [Message] = []
    @State private var currentUserId = ""
    @State private var sendFailed    = false
    @State private var wordingBlocked = false
    @State private var showOrderInfo = false
    // §1.2: UGC — must provide report/block mechanism for all user-generated messaging
    @State private var showReportMenu   = false
    @State private var showBlockConfirm = false
    @State private var showReportConfirm = false
    @State private var reportResult = ""
    @State private var isBlocked = false

    private var blockKey: String { "blocked.\(conversation.id)" }
    private var visibleMessages: [Message] {
        isBlocked ? messages.filter { $0.senderId == currentUserId } : messages
    }

    private func setBlocked(_ blocked: Bool) {
        withAnimation { isBlocked = blocked }
        UserDefaults.standard.set(blocked, forKey: blockKey)
        // A customer blocking a restaurant also stops seeing its food
        if RePlateAuthService.shared.currentUser?.accountType == .customer,
           let restaurantId = conversation.participantIds.last {
            BlockList.set(restaurantId, blocked: blocked)
        }
    }

    enum ReportReason: String, CaseIterable, Identifiable {
        case spam       = "Spam or solicitation"
        case harassment = "Harassment or bullying"
        case offensive  = "Offensive content"
        case fraud      = "Fraud or scam"
        case other      = "Other"
        var id: String { rawValue }
    }

    private var restaurantName: String {
        conversation.restaurantName ?? conversation.order?.restaurant?.name ?? "User"
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                if isBlocked {
                    blockedBanner
                }

                // Messages List
                ScrollView {
                    LazyVStack(spacing: Theme.Spacing.md) {
                        if visibleMessages.isEmpty {
                            Text("No messages yet")
                                .font(Theme.Typography.body)
                                .foregroundColor(Theme.Colors.secondaryLabel)
                                .frame(maxWidth: .infinity)
                                .padding(.top, Theme.Spacing.xxl)
                        } else {
                            ForEach(visibleMessages) { message in
                                MessageBubble(message: message, currentUserId: currentUserId)
                            }
                        }
                    }
                    .padding(Theme.Spacing.md)
                }
                .background(Theme.Colors.pageBackground)

                if !isBlocked {
                    messageInputBar
                }
            }
            .background(Theme.Colors.pageBackground)
            .navigationTitle(restaurantName)
            .navigationBarTitleDisplayMode(.inline)
            .task {
                isBlocked = UserDefaults.standard.bool(forKey: blockKey)
                currentUserId = supabase.auth.currentSession?.user.id.uuidString.lowercased() ?? ""
                while !Task.isCancelled {
                    await loadMessages()
                    try? await Task.sleep(nanoseconds: 3_000_000_000)
                }
            }
            .alert("Message Not Sent", isPresented: $wordingBlocked) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(ContentFilter.message)
            }
            .alert("Message Not Sent", isPresented: $sendFailed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Check your connection and try again.")
            }
            .sheet(isPresented: $showOrderInfo) { OrderInfoSheet(order: conversation.order) }
            .confirmationDialog("Report or Block", isPresented: $showReportMenu, titleVisibility: .visible) {
                // §1.2: report mechanism with reason selection
                ForEach(ReportReason.allCases) { reason in
                    Button("Report: \(reason.rawValue)") {
                        Task {
                            reportResult = await ReportStore.send(type: "conversation", targetId: conversation.id,
                                                                  reason: reason.rawValue)
                                ? "Thanks for reporting. Our team will review this conversation."
                                : "Your report couldn't be sent. Email replateog@gmail.com instead."
                            showReportConfirm = true
                        }
                    }
                }
                Button("Block \(restaurantName)", role: .destructive) {
                    showBlockConfirm = true
                }
                Button("Cancel", role: .cancel) {}
            }
            .alert("Report", isPresented: $showReportConfirm) {
                Button("OK") {}
            } message: {
                Text(reportResult)
            }
            .alert("Block \(restaurantName)?", isPresented: $showBlockConfirm) {
                Button("Block", role: .destructive) {
                    setBlocked(true)
                    hapticFeedback(.medium)
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Their messages will be hidden on this phone. You can unblock from this chat.")
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.left")
                            .foregroundColor(Theme.Colors.primary)
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 4) {
                        Button {
                            hapticFeedback(.light)
                            showOrderInfo = true
                        } label: {
                            Image(systemName: "info.circle")
                                .foregroundColor(Theme.Colors.primary)
                        }
                        // §1.2: ellipsis menu with Report & Block
                        Button {
                            hapticFeedback(.light)
                            showReportMenu = true
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .foregroundColor(Theme.Colors.primary)
                        }
                    }
                }
            }
        }
    }

    private var blockedBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "hand.raised.fill")
                .font(.system(size: 14))
            Text("You've blocked \(restaurantName). Their messages are hidden.")
                .font(.system(size: 13, weight: .medium))
            Spacer()
            Button("Unblock") {
                setBlocked(false)
            }
            .font(.system(size: 13, weight: .bold))
            .foregroundColor(Theme.Colors.primary)
        }
        .foregroundColor(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(.systemRed).opacity(0.85))
    }

    private var messageInputBar: some View {
        HStack(alignment: .bottom, spacing: 8) {
            TextField("Message", text: $messageText, axis: .vertical)
                .font(.system(size: 17))
                .lineLimit(1...5)
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .background(Theme.Colors.creamCard, in: RoundedRectangle(cornerRadius: 22, style: .continuous))

            Button {
                sendMessage()
            } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(Theme.Colors.primary, in: Circle())
            }
            .disabled(messageText.isEmpty)
            .opacity(messageText.isEmpty ? 0.4 : 1)
            .accessibilityLabel("Send")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .background(Theme.Colors.pageBackground)
    }

    func sendMessage() {
        guard !messageText.isEmpty, !currentUserId.isEmpty else { return }
        guard !ContentFilter.isObjectionable(messageText) else {
            wordingBlocked = true
            return
        }
        let content = messageText
        messageText = ""
        let optimistic = Message(
            id: UUID().uuidString,
            orderId: conversation.orderId,
            senderId: currentUserId,
            receiverId: "",
            content: content,
            timestamp: Date(),
            read: false,
            messageType: .text
        )
        withAnimation { messages.append(optimistic) }
        hapticFeedback(.light)
        Task {
            struct MsgInsert: Encodable {
                let conversationId: String
                let senderId: String
                let content: String
                let messageType: String
                enum CodingKeys: String, CodingKey {
                    case content
                    case conversationId = "conversation_id"
                    case senderId = "sender_id"
                    case messageType = "message_type"
                }
            }
            let payload = MsgInsert(
                conversationId: conversation.id,
                senderId: currentUserId,
                content: content,
                messageType: "text"
            )
            do {
                try await supabase.from("messages").insert(payload).execute()
                await loadMessages()
            } catch {
                messages.removeAll { $0.id == optimistic.id }
                messageText = content
                sendFailed = true
            }
        }
    }

    private func loadMessages() async {
        struct MsgRow: Decodable {
            let id: String
            let senderId: String
            let content: String
            let createdAt: Date
            let read: Bool
            let messageType: String
            enum CodingKeys: String, CodingKey {
                case id, content, read
                case senderId = "sender_id"
                case createdAt = "created_at"
                case messageType = "message_type"
            }
        }
        do {
            let rows: [MsgRow] = try await supabase
                .from("messages")
                .select("id, sender_id, content, created_at, read, message_type")
                .eq("conversation_id", value: conversation.id)
                .order("created_at", ascending: true)
                .execute().value
            messages = rows.map { row in
                Message(
                    id: row.id,
                    orderId: conversation.orderId,
                    senderId: row.senderId,
                    receiverId: "",
                    content: row.content,
                    timestamp: row.createdAt,
                    read: row.read,
                    messageType: Message.MessageType(rawValue: row.messageType) ?? .text
                )
            }
        } catch {
            // Load failed — show empty state
        }
    }
}

// MARK: - Message Bubble
struct MessageBubble: View {
    let message: Message
    let currentUserId: String
    private var isFromCurrentUser: Bool { message.senderId == currentUserId }

    var body: some View {
        HStack {
            if isFromCurrentUser {
                Spacer()
            }

            VStack(alignment: isFromCurrentUser ? .trailing : .leading, spacing: 4) {
                Text(message.content)
                    .font(Theme.Typography.body)
                    .foregroundColor(isFromCurrentUser ? .white : Theme.Colors.label)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(isFromCurrentUser ? Theme.Colors.primary : Theme.Colors.creamCard,
                                in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                Text(message.timestamp.formatted(date: .omitted, time: .shortened))
                    .font(Theme.Typography.caption2)
                    .foregroundColor(Theme.Colors.tertiaryLabel)
            }
            .frame(maxWidth: 280, alignment: isFromCurrentUser ? .trailing : .leading)

            if !isFromCurrentUser {
                Spacer()
            }
        }
    }
}

// MARK: - Order Info Sheet
private struct OrderInfoSheet: View {
    @Environment(\.dismiss) var dismiss
    let order: Order?

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    if let order {
                        infoRow(icon: "number.circle.fill", label: "Pickup Code", value: order.pickupCode)
                        infoRow(icon: "bag.fill", label: "Item", value: order.listing?.title ?? "Surplus Order")
                        infoRow(icon: "person.fill", label: "Customer", value: order.customer?.name ?? "Customer")
                        infoRow(icon: "dollarsign.circle.fill", label: "Total", value: String(format: "$%.2f", order.totalAmount))
                        infoRow(icon: "clock.fill", label: "Pickup Window",
                                value: "\(order.pickupWindowStart.formatted(date: .omitted, time: .shortened)) – \(order.pickupWindowEnd.formatted(date: .omitted, time: .shortened))")
                        infoRow(icon: "checkmark.circle.fill", label: "Status", value: order.status.rawValue)
                        infoRow(icon: "calendar", label: "Ordered At", value: order.createdAt.formatted(date: .abbreviated, time: .shortened))
                    } else {
                        Text("No order information available.")
                            .foregroundColor(Theme.Colors.secondaryLabel)
                            .font(.system(size: 15, weight: .medium))
                    }
                }
                .padding(24)
            }
            .background(Theme.Colors.pageBackground)
            .navigationTitle("Order Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func infoRow(icon: String, label: String, value: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(Theme.Colors.primary)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 3) {
                Text(label).font(.system(size: 11, weight: .bold))
                    .foregroundColor(Theme.Colors.tertiaryLabel).tracking(0.5)
                Text(value).font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Theme.Colors.label)
            }
            Spacer()
        }
        .padding(16)
        .oliveCard()
    }
}
