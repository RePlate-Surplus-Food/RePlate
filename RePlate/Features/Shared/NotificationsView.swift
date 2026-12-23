import SwiftUI

struct NotificationsView: View {
    @StateObject private var notifService = NotificationService.shared
    @State private var selectedType: NotificationType? = nil

    var filtered: [AppNotification] {
        guard let type = selectedType else { return notifService.notifications }
        return notifService.notifications.filter { $0.type == type }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Type filter strip
            filterStrip
                .padding(.bottom, RSpace.xs)

            if filtered.isEmpty {
                EmptyStateView(
                    icon: "bell.slash",
                    title: "All caught up",
                    subtitle: "No notifications yet. They'll appear here."
                )
            } else {
                List {
                    ForEach(filtered) { notif in
                        NotificationRow(notification: notif)
                            .listRowBackground(
                                notif.isRead ? Color.rBackground : Color.rMauve.opacity(0.08)
                            )
                            .listRowInsets(EdgeInsets(top: 2, leading: RSpace.lg, bottom: 2, trailing: RSpace.lg))
                            .listRowSeparator(.hidden)
                            .onTapGesture { notifService.markRead(id: notif.id) }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    withAnimation {
                                        notifService.notifications.removeAll { $0.id == notif.id }
                                    }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .contentMargins(.bottom, 96, for: .scrollContent)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.rBackground.ignoresSafeArea())
        .task { await notifService.loadNotifications() }
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Mark all read") { notifService.markAllRead() }
                    .font(RFont.subheadline)
                    .foregroundStyle(Color.rOlive)
                    .disabled(notifService.unreadCount == 0)
            }
        }
    }

    private var filterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: RSpace.xs) {
                filterPill(nil, label: "All")
                filterPill(.orderConfirmed, label: "Orders")
                filterPill(.pickupReminder, label: "Reminders")
                filterPill(.newListing, label: "Deals")
                filterPill(.impactMilestone, label: "Impact")
            }
            .padding(.horizontal, RSpace.lg)
        }
        .padding(.top, RSpace.xs)
    }

    private func filterPill(_ type: NotificationType?, label: String) -> some View {
        let isSelected = selectedType == type
        return Button(action: { withAnimation { selectedType = type } }) {
            Text(label)
                .font(RFont.caption1.weight(.medium))
                .foregroundColor(isSelected ? .white : .rTextSecondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(isSelected ? AnyShapeStyle(Color.rOlive) : AnyShapeStyle(Color.rCard))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Notification Row
struct NotificationRow: View {
    let notification: AppNotification

    var body: some View {
        HStack(alignment: .top, spacing: RSpace.sm) {
            ZStack {
                Circle()
                    .fill(iconColor.opacity(0.15))
                    .frame(width: 44, height: 44)
                Image(systemName: notification.icon)
                    .font(.body)
                    .foregroundColor(iconColor)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .top) {
                    Text(notification.title)
                        .font(notification.isRead ? RFont.subheadline : RFont.headline)
                        .foregroundColor(.rTextPrimary)
                    Spacer()
                    Text(notification.createdAt.relativeFormatted())
                        .font(RFont.caption2)
                        .foregroundColor(.rTextSecondary)
                }
                Text(notification.body)
                    .font(RFont.footnote)
                    .foregroundColor(.rTextSecondary)
                    .lineLimit(3)
            }

            if !notification.isRead {
                Circle()
                    .fill(Color.rOlive)
                    .frame(width: 8, height: 8)
                    .padding(.top, 6)
            }
        }
        .padding(.vertical, RSpace.xs)
    }

    private var iconColor: Color {
        switch notification.type {
        case .orderConfirmed:   return .rSuccess
        case .pickupReminder:   return .rWarning
        case .newListing:       return .rOlive
        case .impactMilestone:  return Color(hex: "#34C759")
        case .orderCompleted:   return .rOlive
        case .message:          return Color(hex: "#34AADC")
        case .noShow:           return .rError
        }
    }
}
