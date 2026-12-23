import SwiftUI

struct MessagingView: View {
    @StateObject private var service = MessagingService()
    @State private var searchText = ""

    var filteredConversations: [Conversation] {
        guard !searchText.isEmpty else { return service.conversations }
        return service.conversations.filter {
            $0.participantNames.joined().localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search
                HStack(spacing: RSpace.xs) {
                    Image(systemName: "magnifyingglass").foregroundColor(.rTextSecondary)
                    TextField("Search messages...", text: $searchText)
                        .font(RFont.body)
                }
                .padding(RSpace.sm)
                .background(Color.rSurface)
                .clipShape(RoundedRectangle(cornerRadius: RRadius.sm))
                .padding(.horizontal, RSpace.lg)
                .padding(.bottom, RSpace.xs)

                if service.isLoading {
                    Spacer()
                    ProgressView()
                    Spacer()
                } else if filteredConversations.isEmpty {
                    EmptyStateView(
                        icon: "message",
                        title: "No messages",
                        subtitle: "Messages with restaurants will appear here when you place an order."
                    )
                } else {
                    List(filteredConversations) { conv in
                        NavigationLink(value: conv) {
                            ConversationRow(conversation: conv)
                        }
                        .listRowBackground(Color.rBackground)
                        .listRowInsets(EdgeInsets(top: 4, leading: RSpace.lg, bottom: 4, trailing: RSpace.lg))
                        .listRowSeparator(.hidden)
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .contentMargins(.bottom, 96, for: .scrollContent)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(
                Color.rBackground
                    .ignoresSafeArea()
            )
            .navigationTitle("Messages")
            .navigationBarTitleDisplayMode(.large)
            .navigationDestination(for: Conversation.self) { conv in
                ChatView(conversation: conv, service: service)
            }
            .task {
                await service.loadConversations()
            }
            .refreshable {
                await service.loadConversations()
            }
        }
    }
}

// MARK: - Conversation Row
struct ConversationRow: View {
    let conversation: Conversation

    var body: some View {
        HStack(spacing: RSpace.sm) {
            // Avatar
            ZStack {
                Circle().fill(Color.rOlive)
                Text(conversation.participantNames.first?.prefix(1) ?? "?")
                    .font(RFont.headline)
                    .foregroundColor(.white)
            }
            .frame(width: 52, height: 52)
            .overlay(alignment: .bottomTrailing) {
                if conversation.unreadCount > 0 {
                    Circle()
                        .fill(Color.rError)
                        .frame(width: 18, height: 18)
                        .overlay(
                            Text("\(conversation.unreadCount)")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white)
                        )
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(conversation.participantNames.first ?? "Unknown")
                        .font(RFont.headline)
                        .foregroundColor(.rTextPrimary)
                    Spacer()
                    Text(conversation.lastMessageAt.relativeFormatted())
                        .font(RFont.caption2)
                        .foregroundColor(.rTextSecondary)
                }
                Text(conversation.lastMessage)
                    .font(RFont.subheadline)
                    .foregroundColor(conversation.unreadCount > 0 ? .rTextPrimary : .rTextSecondary)
                    .lineLimit(2)
                    .fontWeight(conversation.unreadCount > 0 ? .medium : .regular)
            }
        }
        .padding(.vertical, RSpace.xs)
    }
}

// MARK: - Chat View
struct ChatView: View {
    let conversation: Conversation
    @ObservedObject var service: MessagingService
    @State private var messageText = ""
    @FocusState private var isFocused: Bool
    @StateObject private var auth = AuthService.shared

    var body: some View {
        VStack(spacing: 0) {
            // Messages
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: RSpace.xs) {
                        ForEach(service.messages) { msg in
                            MessageBubble(
                                message: msg,
                                isFromMe: msg.senderId == auth.currentUser?.id
                            )
                            .id(msg.id)
                        }
                    }
                    .padding(.horizontal, RSpace.md)
                    .padding(.vertical, RSpace.sm)
                }
                .onChange(of: service.messages.count) {
                    withAnimation { proxy.scrollTo(service.messages.last?.id, anchor: .bottom) }
                }
            }

            // Quick replies
            quickRepliesBar

            // Input
            messageInputBar
        }
        .background(Color.rBackground)
        .navigationTitle(conversation.participantNames.first ?? "Chat")
        .navigationBarTitleDisplayMode(.inline)
        .onTapGesture { isFocused = false }
        .onAppear { withAnimation { TabBarState.shared.isHidden = true } }
        .onDisappear { withAnimation { TabBarState.shared.isHidden = false } }
        .task {
            await service.loadMessages(conversationId: conversation.id)
        }
    }

    private var quickRepliesBar: some View {
        let replies = ["On my way! 👋", "5 mins away", "I've arrived!", "Any updates?"]
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: RSpace.xs) {
                ForEach(replies, id: \.self) { reply in
                    Button(action: { messageText = reply }) {
                        Text(reply)
                            .font(RFont.caption1)
                            .foregroundStyle(Color.rOlive)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.rMauve.opacity(0.15))
                            .clipShape(Capsule())
                    }
                }
            }
            .padding(.horizontal, RSpace.md)
            .padding(.vertical, RSpace.xs)
        }
    }

    private var messageInputBar: some View {
        HStack(spacing: RSpace.xs) {
            TextField("Type a message...", text: $messageText, axis: .vertical)
                .font(RFont.body)
                .focused($isFocused)
                .lineLimit(1...4)
                .padding(.horizontal, RSpace.sm)
                .padding(.vertical, RSpace.xs)
                .background(Color.rSurface)
                .clipShape(RoundedRectangle(cornerRadius: RRadius.full))

            Button(action: sendMessage) {
                Image(systemName: messageText.isEmpty ? "mic.fill" : "arrow.up.circle.fill")
                    .font(.title2)
                    .foregroundColor(messageText.isEmpty ? .rTextSecondary : .rOlive)
            }
            .disabled(messageText.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .padding(.horizontal, RSpace.md)
        .padding(.top, RSpace.sm)
        .padding(.bottom, 24)
        .background(Color.rBackground)
        .overlay(Divider(), alignment: .top)
    }

    private func sendMessage() {
        let text = messageText.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty, let user = auth.currentUser else { return }
        Haptics.impact(.light)
        messageText = ""
        // Optimistic local append
        let msg = Message(
            id: UUID().uuidString,
            conversationId: conversation.id,
            senderId: user.id,
            senderName: user.name,
            text: text,
            createdAt: Date(),
            isRead: true
        )
        withAnimation { service.messages.append(msg) }
        Task {
            try? await service.sendMessage(
                conversationId: conversation.id,
                senderId: user.id,
                text: text
            )
        }
    }
}

// MARK: - Message Bubble
struct MessageBubble: View {
    let message: Message
    let isFromMe: Bool

    var body: some View {
        HStack {
            if isFromMe { Spacer(minLength: 60) }
            VStack(alignment: isFromMe ? .trailing : .leading, spacing: 2) {
                Text(message.text)
                    .font(RFont.body)
                    .foregroundColor(isFromMe ? .white : .rTextPrimary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        isFromMe
                            ? AnyShapeStyle(Color.rOlive)
                            : AnyShapeStyle(Color.rCard)
                    )
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: 18,
                            style: .continuous
                        )
                    )

                Text(message.createdAt.relativeFormatted())
                    .font(RFont.caption2)
                    .foregroundColor(.rTextSecondary)
                    .padding(.horizontal, 4)
            }
            if !isFromMe { Spacer(minLength: 60) }
        }
    }
}

// MARK: - Preview Data
extension Conversation {
    static let previews: [Conversation] = [
        Conversation(
            id: UUID().uuidString,
            participantIds: ["user1", "restaurant1"],
            participantNames: ["The Green Table"],
            lastMessage: "Your order is ready for pickup! Come to the front entrance.",
            lastMessageAt: Date().addingTimeInterval(-120),
            unreadCount: 1,
            orderId: nil
        ),
        Conversation(
            id: UUID().uuidString,
            participantIds: ["user1", "restaurant2"],
            participantNames: ["Sakura Sushi"],
            lastMessage: "Thanks for your order! We'll see you at 6 PM.",
            lastMessageAt: Date().addingTimeInterval(-3600),
            unreadCount: 0,
            orderId: nil
        )
    ]
}

extension Message {
    static let threadPreviews: [Message] = [
        Message(id: UUID().uuidString, conversationId: "c1", senderId: "restaurant",
                senderName: "The Green Table",
                text: "Hi! Thanks for your order. Your Sourdough & Pastry Box is being prepared.",
                createdAt: Date().addingTimeInterval(-600), isRead: true),
        Message(id: UUID().uuidString, conversationId: "c1", senderId: "user",
                senderName: "Me",
                text: "Great! What time should I come?",
                createdAt: Date().addingTimeInterval(-540), isRead: true),
        Message(id: UUID().uuidString, conversationId: "c1", senderId: "restaurant",
                senderName: "The Green Table",
                text: "Your order is ready for pickup! Come to the front entrance.",
                createdAt: Date().addingTimeInterval(-120), isRead: false)
    ]
}
