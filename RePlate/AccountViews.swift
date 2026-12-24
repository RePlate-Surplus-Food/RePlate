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
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "envelope.badge")
                .font(.system(size: 44))
                .foregroundColor(Theme.Colors.primary)
            Text("Check your email")
                .font(Theme.display(28))
                .foregroundColor(Theme.Colors.label)
            Text("We sent a link to \(email). Tap it to confirm your account, then sign in.")
                .font(.system(size: 16))
                .foregroundColor(Theme.Colors.secondaryLabel)
                .multilineTextAlignment(.center)
            if !note.isEmpty {
                Text(note)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Theme.Colors.primary)
                    .multilineTextAlignment(.center)
            }
            Spacer()
            OliveButton(title: "I've confirmed, sign in") { showSignIn = true }
            Button("Send the email again") {
                Task {
                    let auth = RePlateAuthService.shared
                    note = await auth.resendConfirmation(email: email)
                        ? "Sent. It can take a minute."
                        : (auth.errorMessage ?? "Couldn't send it.")
                }
            }
            .font(.system(size: 15, weight: .semibold))
            .foregroundColor(Theme.Colors.primary)
            .frame(minHeight: 44)
            Button("Close", action: onClose)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(Theme.Colors.secondaryLabel)
                .frame(minHeight: 44)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.Colors.pageBackground.ignoresSafeArea())
        .sheet(isPresented: $showSignIn) {
            SignInView(email: email).environmentObject(appState)
        }
    }
}

/// Shown when the app is opened from a password reset link.
struct NewPasswordView: View {
    @State private var password = ""
    @State private var message = ""
    @State private var isSaving = false

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Choose a new password")
                .font(Theme.display(28))
                .foregroundColor(Theme.Colors.label)
                .padding(.top, 32)
            AuthLabeledField(label: "New password", placeholder: "At least 8 characters",
                             text: $password, isSecure: true)
            if !message.isEmpty {
                Text(message)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Theme.Colors.error)
            }
            OliveButton(title: isSaving ? "Saving…" : "Save password") {
                Task { await save() }
            }
            .disabled(isSaving)
            Button("Not now") { RePlateAuthService.shared.needsNewPassword = false }
                .foregroundColor(Theme.Colors.secondaryLabel)
                .frame(maxWidth: .infinity, minHeight: 44)
            Spacer()
        }
        .padding(24)
        .background(Theme.Colors.pageBackground.ignoresSafeArea())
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
