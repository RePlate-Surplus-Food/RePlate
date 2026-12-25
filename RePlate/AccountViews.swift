//
//  AccountViews.swift
//  RePlate
//
//  The two screens around the links Supabase emails out.
//

import SwiftUI

/// Shown after sign-up while the account is waiting for its confirmation link.
struct CheckEmailView: View {
    let email: String
    /// Closes the sign-up sheet.
    let onClose: () -> Void

    @EnvironmentObject var appState: AppState
    @State private var showSignIn = false
    @State private var note = ""

    var body: some View {
        AuthScreen(showsLogo: false, back: onClose) {
            VStack(spacing: 14) {
                RePlateIconView(size: 96)
                    .frame(width: 140, height: 140)
                    .background(Theme.Colors.mint, in: Circle())
                    .accessibilityHidden(true)
                    .padding(.vertical, 12)
                Text("Check your email")
                    .font(Theme.display(28, .semibold))
                    .foregroundColor(Theme.Colors.label)
                Text("We sent a link to\n\(email).\nTap it on this phone, then log in.")
                    .font(.system(size: 15))
                    .foregroundColor(Theme.Colors.secondaryLabel)
                    .multilineTextAlignment(.center)
                if !note.isEmpty {
                    Text(note)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(Theme.Colors.primaryLight)
                        .multilineTextAlignment(.center)
                }
                AuthButton(title: "I've confirmed, log in") { showSignIn = true }
                    .padding(.top, 8)
                AuthSwitch(question: "Didn't get it?", action: "Resend") {
                    Task {
                        let auth = RePlateAuthService.shared
                        note = await auth.resendConfirmation(email: email)
                            ? "Sent. It can take a minute."
                            : (auth.errorMessage ?? "Couldn't send it.")
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
        .sheet(isPresented: $showSignIn) {
            SignInView(email: email).environmentObject(appState)
        }
    }
}

/// Sends the password reset link.
struct ForgotPasswordView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var email: String
    @State private var message = ""
    @State private var sent = false
    @State private var isSending = false

    init(email: String = "") {
        _email = State(initialValue: email)
    }

    var body: some View {
        AuthScreen(title: "Forgot password", back: { dismiss() }) {
            Text("We'll email you a link to reset it.")
                .font(.system(size: 15))
                .foregroundColor(Theme.Colors.secondaryLabel)
            AuthField(label: "Email", placeholder: "Enter your email", icon: "envelope",
                      text: $email, keyboard: .emailAddress, contentType: .emailAddress)
            if !message.isEmpty {
                Text(message)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(sent ? Theme.Colors.primaryLight : Theme.Colors.error)
                    .fixedSize(horizontal: false, vertical: true)
            }
            AuthButton(title: sent ? "Send again" : "Send link", isLoading: isSending) {
                Task { await send() }
            }
        }
    }

    private func send() async {
        sent = false
        guard (try? Validators.email(email)) != nil else {
            message = "Enter your email address."
            return
        }
        isSending = true
        defer { isSending = false }
        let auth = RePlateAuthService.shared
        if await auth.sendPasswordReset(email: email) {
            sent = true
            message = "If there's an account for \(email), a reset link is on its way. Open it on this phone."
        } else {
            message = auth.errorMessage ?? "Couldn't send the link."
        }
    }
}

/// Shown when the app is opened from a password reset link.
struct NewPasswordView: View {
    @State private var password = ""
    @State private var message = ""
    @State private var isSaving = false

    var body: some View {
        AuthScreen(title: "New password", back: { RePlateAuthService.shared.needsNewPassword = false }) {
            Text("Choose a new password for your account.")
                .font(.system(size: 15))
                .foregroundColor(Theme.Colors.secondaryLabel)
            AuthField(label: "New password", placeholder: "At least 8 characters", icon: "lock",
                      text: $password, isSecure: true)
            if !message.isEmpty {
                Text(message)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Theme.Colors.error)
            }
            AuthButton(title: "Save password", isLoading: isSaving) {
                Task { await save() }
            }
        }
    }

    private func save() async {
        do {
            _ = try Validators.password(password)
        } catch {
            message = (error as? InputValidationError)?.errorDescription ?? "Choose a longer password."
            return
        }
        isSaving = true
        defer { isSaving = false }
        let auth = RePlateAuthService.shared
        if await !auth.setNewPassword(password) {
            message = auth.errorMessage ?? "Couldn't save the password."
        }
    }
}
