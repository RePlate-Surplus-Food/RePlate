//
//  AuthKit.swift
//  RePlate
//
//  The pieces the sign-up and log-in screens share.
//

import SwiftUI

/// Back button on the left; the screen's name or the olive on the right.
struct AuthScreen<Content: View, Footer: View>: View {
    var title: String? = nil
    var showsLogo = true
    /// Scrolls back to the top when this changes.
    var page = 0
    let back: () -> Void
    @ViewBuilder var content: Content
    @ViewBuilder var footer: Footer

    var body: some View {
        VStack(spacing: 0) {
            header
            GeometryReader { geo in
                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 16) {
                            content
                            Spacer(minLength: 16)
                            footer.frame(maxWidth: .infinity)
                        }
                        .padding(.horizontal, 24)
                        .padding(.vertical, 16)
                        // Tall enough that the footer rests at the bottom
                        .frame(minHeight: geo.size.height, alignment: .top)
                        .id("top")
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: page) { _, _ in proxy.scrollTo("top", anchor: .top) }
                }
            }
        }
        .background(Theme.Colors.pageBackground.ignoresSafeArea())
    }

    private var header: some View {
        ZStack {
            if let title {
                Text(title)
                    .font(Theme.display(18, .semibold))
                    .foregroundColor(Theme.Colors.label)
            }
            HStack {
                Button(action: back) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Theme.Colors.label)
                        .frame(width: 44, height: 44)
                        .background(Theme.Colors.creamCard, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Back")
                Spacer()
                if title == nil && showsLogo {
                    RePlateIconView(size: 48).accessibilityLabel("Olive")
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 16)
        .padding(.bottom, 4)
    }
}

extension AuthScreen where Footer == EmptyView {
    init(title: String? = nil, showsLogo: Bool = true, back: @escaping () -> Void,
         @ViewBuilder content: () -> Content) {
        self.init(title: title, showsLogo: showsLogo, back: back, content: content, footer: { EmptyView() })
    }
}

struct AuthHeading: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(Theme.display(30, .semibold))
                .foregroundColor(Theme.Colors.label)
            Text(subtitle)
                .font(.system(size: 15))
                .foregroundColor(Theme.Colors.secondaryLabel)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.bottom, 4)
    }
}

/// Label above a pill-shaped field with an icon, and an eye for passwords.
struct AuthField: View {
    let label: String
    let placeholder: String
    var icon: String? = nil
    @Binding var text: String
    var isSecure = false
    var keyboard: UIKeyboardType = .default
    var contentType: UITextContentType? = nil

    @State private var revealed = false

    private var isEmail: Bool { keyboard == .emailAddress }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(Theme.Colors.label)

            HStack(spacing: 10) {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 15))
                        .foregroundColor(Theme.Colors.secondaryLabel)
                        .frame(width: 20)
                        .accessibilityHidden(true)
                }
                Group {
                    if isSecure && !revealed {
                        SecureField(placeholder, text: $text)
                    } else {
                        TextField(placeholder, text: $text)
                            .keyboardType(keyboard)
                    }
                }
                .font(.system(size: 16))
                .textContentType(contentType)
                .textInputAutocapitalization(isEmail || isSecure ? .never : .words)
                .autocorrectionDisabled(isEmail || isSecure)
                .accessibilityLabel(label)

                if isSecure {
                    Button { revealed.toggle() } label: {
                        Image(systemName: revealed ? "eye" : "eye.slash")
                            .font(.system(size: 15))
                            .foregroundColor(Theme.Colors.secondaryLabel)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(revealed ? "Hide password" : "Show password")
                }
            }
            .padding(.leading, 18)
            .padding(.trailing, isSecure ? 4 : 18)
            .frame(minHeight: 52)
            .background(Theme.Colors.creamCard, in: Capsule())
            .overlay(Capsule().stroke(Theme.Colors.primary.opacity(text.isEmpty ? 0.18 : 0.45), lineWidth: 1))
        }
    }
}

struct AuthButton: View {
    let title: String
    var isLoading = false
    var enabled = true
    let action: () -> Void

    var body: some View {
        Button {
            hapticFeedback(.medium)
            action()
        } label: {
            ZStack {
                if isLoading {
                    ProgressView().tint(.white)
                } else {
                    Text(title).font(.system(size: 17, weight: .semibold))
                }
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(Theme.Colors.primary.opacity(enabled ? 1 : 0.55), in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!enabled || isLoading)
    }
}

/// "Already have an account? Log in"
struct AuthSwitch: View {
    let question: String
    let action: String
    let tap: () -> Void

    var body: some View {
        Button {
            hapticFeedback(.light)
            tap()
        } label: {
            Text("\(question)  \(Text(action).foregroundColor(Theme.Colors.primaryLight).bold())")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(Theme.Colors.secondaryLabel)
                .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
    }
}

struct TermsCheckbox: View {
    @Binding var agreed: Bool
    @Binding var page: LegalPageView.LegalPage?

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Button {
                hapticFeedback(.light)
                agreed.toggle()
            } label: {
                Image(systemName: agreed ? "checkmark.square.fill" : "square")
                    .font(.system(size: 22))
                    .foregroundColor(Theme.Colors.primary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Agree to the terms")
            .accessibilityAddTraits(agreed ? .isSelected : [])

            Text("I have read and agree to the [Terms of Service](olive://terms) and [Privacy Policy](olive://privacy). Abusive content isn't allowed.")
                .tint(Theme.Colors.primaryLight)
                .environment(\.openURL, OpenURLAction { url in
                    page = url.host == "terms" ? .termsOfService : .privacyPolicy
                    return .handled
                })
                .font(.system(size: 13))
                .foregroundColor(Theme.Colors.secondaryLabel)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Apple and Google. Nothing shows until both are switched on in Supabase.
struct SocialButtons: View {
    let heading: String
    let onSignedIn: () -> Void

    @EnvironmentObject var appState: AppState
    @ObservedObject private var auth = RePlateAuthService.shared
    @State private var isWorking = false

    var body: some View {
        if auth.googleEnabled || auth.appleEnabled {
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    Rectangle().fill(Theme.Colors.primary.opacity(0.25)).frame(height: 1)
                    Text(heading)
                        .font(.system(size: 13))
                        .foregroundColor(Theme.Colors.secondaryLabel)
                        .fixedSize()
                    Rectangle().fill(Theme.Colors.primary.opacity(0.25)).frame(height: 1)
                }
                // Apple asks for this wording and a black or white button
                if auth.appleEnabled {
                    button("Continue with Apple", fill: .black, text: .white) {
                        Image(systemName: "apple.logo")
                    } action: { await auth.signInWithApple() }
                }
                if auth.googleEnabled {
                    button("Continue with Google", fill: Theme.Colors.creamCard, text: Theme.Colors.label) {
                        GoogleLogoMark().frame(width: 18, height: 18)
                    } action: { await auth.signInWithGoogle() }
                }
            }
            .disabled(isWorking)
        }
    }

    private func button<Mark: View>(_ title: String, fill: Color, text: Color,
                                    @ViewBuilder mark: () -> Mark,
                                    action: @escaping () async -> Bool) -> some View {
        Button {
            hapticFeedback(.medium)
            Task {
                isWorking = true
                defer { isWorking = false }
                guard await action() else { return }
                appState.isAuthenticated = true
                appState.currentUser = auth.currentUser
                appState.completeOnboarding()
                onSignedIn()
            }
        } label: {
            HStack(spacing: 10) {
                mark()
                Text(title).font(.system(size: 16, weight: .semibold))
            }
            .foregroundColor(text)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(fill, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}
