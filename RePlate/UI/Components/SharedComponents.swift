import SwiftUI

// MARK: - Primary Button
struct RPrimaryButton: View {
    let title: String
    let icon: String?
    var isLoading: Bool = false
    var isDisabled: Bool = false
    let action: () -> Void

    init(_ title: String, icon: String? = nil, isLoading: Bool = false, isDisabled: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.isLoading = isLoading
        self.isDisabled = isDisabled
        self.action = action
    }

    var body: some View {
        Button(action: { Haptics.impact(.medium); action() }) {
            HStack(spacing: RSpace.xs) {
                if isLoading {
                    ProgressView().tint(.white)
                } else {
                    if let icon { Image(systemName: icon) }
                    Text(title).font(RFont.headline)
                }
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(isDisabled ? Color.rTextSecondary : Color.rOlive)
            .clipShape(RoundedRectangle(cornerRadius: RRadius.md))
        }
        .disabled(isDisabled || isLoading)
    }
}

// MARK: - Secondary Button
struct RSecondaryButton: View {
    let title: String
    let icon: String?
    let action: () -> Void

    init(_ title: String, icon: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.action = action
    }

    var body: some View {
        Button(action: { Haptics.impact(.light); action() }) {
            HStack(spacing: RSpace.xs) {
                if let icon { Image(systemName: icon) }
                Text(title).font(RFont.headline)
            }
            .foregroundColor(.rOlive)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color.rOlive.opacity(0.1))
            .overlay(
                RoundedRectangle(cornerRadius: RRadius.md)
                    .stroke(Color.rOlive, lineWidth: 1.5)
            )
            .clipShape(RoundedRectangle(cornerRadius: RRadius.md))
        }
    }
}

// MARK: - Icon Button
struct RIconButton: View {
    let icon: String
    let label: String?
    var style: Style = .ghost
    let action: () -> Void

    enum Style { case ghost, filled, glass }

    var body: some View {
        Button(action: { Haptics.impact(.light); action() }) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .medium))
                if let label {
                    Text(label).font(RFont.caption2)
                }
            }
            .foregroundColor(style == .filled ? .white : .rOlive)
            .padding(style == .ghost ? 8 : 12)
            .background {
                if style == .filled {
                    RoundedRectangle(cornerRadius: RRadius.sm).fill(Color.rOlive)
                } else if style == .glass {
                    RoundedRectangle(cornerRadius: RRadius.sm)
                        .fill(.ultraThinMaterial)
                }
            }
        }
    }
}

// MARK: - Floating Action Button
struct FABButton: View {
    let icon: String
    let action: () -> Void
    @State private var isPressed = false

    var body: some View {
        Button(action: { Haptics.impact(.heavy); action() }) {
            Image(systemName: icon)
                .font(.system(size: 24, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 60, height: 60)
                .background(Color.rOlive)
                .clipShape(Circle())
                .rCardShadow()
                .scaleEffect(isPressed ? 0.92 : 1.0)
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in withAnimation(.spring(response: 0.2)) { isPressed = true } }
                .onEnded { _ in withAnimation(.spring(response: 0.3)) { isPressed = false } }
        )
    }
}

// MARK: - Text Field
struct RTextField: View {
    let label: String
    let placeholder: String
    @Binding var text: String
    var icon: String? = nil
    var isSecure: Bool = false
    var keyboardType: UIKeyboardType = .default
    @State private var isFocused = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(RFont.footnote)
                .foregroundColor(.rTextSecondary)

            HStack(spacing: RSpace.xs) {
                if let icon { Image(systemName: icon).foregroundColor(isFocused ? .rPrimaryStart : .rTextSecondary) }
                Group {
                    if isSecure {
                        SecureField(placeholder, text: $text)
                    } else {
                        TextField(placeholder, text: $text)
                            .keyboardType(keyboardType)
                            .textInputAutocapitalization(keyboardType == .emailAddress ? .never : .sentences)
                            .autocorrectionDisabled(keyboardType == .emailAddress)
                    }
                }
                .font(RFont.body)
                .foregroundColor(.rTextPrimary)
            }
            .padding(RSpace.sm)
            .background(Color.rSurface)
            .clipShape(RoundedRectangle(cornerRadius: RRadius.sm))
            .overlay(
                RoundedRectangle(cornerRadius: RRadius.sm)
                    .stroke(isFocused ? Color.rPrimaryStart : Color.rDivider, lineWidth: isFocused ? 2 : 1)
            )
            .animation(.easeInOut(duration: 0.2), value: isFocused)
        }
    }
}

// MARK: - Stat Card
struct StatCard: View {
    let icon: String
    let value: String
    let label: String
    var accent: Color = .rPrimaryStart

    var body: some View {
        VStack(alignment: .leading, spacing: RSpace.sm) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(accent)
                .frame(width: 36, height: 36)
                .background(accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundColor(.rTextPrimary)
                    .contentTransition(.numericText())
                Text(label)
                    .font(RFont.caption1)
                    .foregroundColor(.rTextSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(RSpace.md)
        .background(Color.rCard)
        .clipShape(RoundedRectangle(cornerRadius: RRadius.md))
        .rShadow()
    }
}

// MARK: - Section Header
struct SectionHeader: View {
    let title: String
    var action: String? = nil
    var onAction: (() -> Void)? = nil

    var body: some View {
        HStack {
            Text(title)
                .font(RFont.title3)
                .foregroundColor(.rTextPrimary)
            Spacer()
            if let action, let onAction {
                Button(action: onAction) {
                    Text(action)
                        .font(RFont.subheadline)
                        .foregroundColor(.rOlive)
                }
            }
        }
    }
}

// MARK: - Countdown Timer View
struct CountdownView: View {
    let deadline: Date
    @State private var remaining: String = ""
    @State private var timer: Timer?
    @State private var isUrgent = false

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "clock.fill")
                .font(.caption)
            Text(remaining)
                .font(RFont.footnote.weight(.semibold))
        }
        .foregroundColor(isUrgent ? .rError : .rPrimaryStart)
        .onAppear { startTimer() }
        .onDisappear { timer?.invalidate() }
    }

    private func startTimer() {
        update()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in update() }
    }

    private func update() {
        let interval = deadline.timeIntervalSinceNow
        isUrgent = interval < 900
        remaining = deadline.timeRemainingFormatted()
    }
}

// MARK: - Status Badge
struct StatusBadge: View {
    let status: OrderStatus

    var body: some View {
        Text(displayText)
            .font(RFont.caption1.weight(.semibold))
            .foregroundColor(textColor)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(textColor.opacity(0.12), in: Capsule())
    }

    private var displayText: String {
        switch status {
        case .pending:        return "Pending"
        case .confirmed:      return "Confirmed"
        case .readyForPickup: return "Ready"
        case .completed:      return "Completed"
        case .cancelled:      return "Cancelled"
        case .noShow:         return "No Show"
        case .expired:        return "Expired"
        }
    }

    private var textColor: Color {
        switch status {
        case .pending:        return .rWarning
        case .confirmed:      return .rPrimaryStart
        case .readyForPickup: return .rSuccess
        case .completed:      return .rTextSecondary
        case .cancelled:      return .rError
        case .noShow:         return .rError
        case .expired:        return .rTextSecondary
        }
    }
}

// MARK: - Empty State
struct EmptyStateView: View {
    let icon: String
    let title: String
    let subtitle: String
    var action: String? = nil
    var onAction: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: RSpace.md) {
            Image(systemName: icon)
                .font(.system(size: 56))
                .foregroundColor(.rOlive)
            Text(title)
                .font(RFont.title3)
                .foregroundColor(.rTextPrimary)
            Text(subtitle)
                .font(RFont.body)
                .foregroundColor(.rTextSecondary)
                .multilineTextAlignment(.center)
            if let action, let onAction {
                RPrimaryButton(action, action: onAction).frame(width: 200)
            }
        }
        .padding(RSpace.xl)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Gradient Text
struct GradientText: View {
    let text: String
    let font: Font

    var body: some View {
        Text(text)
            .font(font)
            .foregroundColor(.rOlive)
    }
}

// MARK: - Pull-to-Refresh wrapper
struct RefreshableScrollView<Content: View>: View {
    let onRefresh: () async -> Void
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            content
        }
        .refreshable { await onRefresh() }
    }
}
