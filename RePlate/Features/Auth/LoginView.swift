import SwiftUI
import AuthenticationServices
import PhotosUI

struct LoginView: View {
    @Binding var accountType: AccountType
    @StateObject private var auth = AuthService.shared
    @State private var email = ""
    @State private var password = ""
    @State private var showResetPassword = false
    @State private var errorMessage: String?
    @State private var isLoading = false
    @Environment(\.dismiss) var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: RSpace.lg) {
                // Header
                VStack(spacing: RSpace.xs) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 22)
                            .fill(Color.rOlive)
                            .frame(width: 76, height: 76)
                            .shadow(color: Color.rOlive.opacity(0.3), radius: 14, y: 6)
                        Image("RePlateLogo")
                            .resizable().scaledToFit()
                            .frame(width: 58, height: 58)
                    }
                    .padding(.bottom, RSpace.sm)
                    Text("Welcome back")
                        .font(RFont.largeTitle)
                        .foregroundColor(.rTextPrimary)
                    Text(accountType == .restaurant
                         ? "Sign in to manage your surplus"
                         : "Sign in to rescue great food")
                        .font(RFont.body)
                        .foregroundColor(.rTextSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, RSpace.xxl)
                .padding(.bottom, RSpace.sm)

                // Social auth
                SignInWithAppleButton(.signIn) { request in
                    request.requestedScopes = [.fullName, .email]
                } onCompletion: { result in
                    handleAppleSignIn(result)
                }
                .signInWithAppleButtonStyle(.black)
                .frame(height: 54)
                .clipShape(RoundedRectangle(cornerRadius: RRadius.md))

                // Divider
                HStack {
                    Rectangle().fill(Color.rDivider).frame(height: 1)
                    Text("or").font(RFont.footnote).foregroundColor(.rTextSecondary).padding(.horizontal, RSpace.xs)
                    Rectangle().fill(Color.rDivider).frame(height: 1)
                }

                // Email form
                VStack(spacing: RSpace.sm) {
                    RTextField(label: "Email", placeholder: "you@example.com", text: $email,
                               icon: "envelope", keyboardType: .emailAddress)
                    RTextField(label: "Password", placeholder: "••••••••", text: $password,
                               icon: "lock", isSecure: true)
                }

                if let err = errorMessage {
                    Text(err)
                        .font(RFont.footnote)
                        .foregroundColor(.rError)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                // Actions
                VStack(spacing: RSpace.sm) {
                    RPrimaryButton("Sign In", icon: "arrow.right", isLoading: isLoading) {
                        Task { await signIn() }
                    }

                    Button(action: { showResetPassword = true }) {
                        Text("Forgot password?")
                            .font(RFont.subheadline)
                            .foregroundStyle(Color.rOlive)
                    }
                }
            }
            .padding(.horizontal, RSpace.lg)
            .padding(.bottom, RSpace.xxl)
        }
        .background(
            ZStack(alignment: .top) {
                Color.rBackground
                LinearGradient(colors: [Color.rOlive.opacity(0.12), .clear],
                               startPoint: .top, endPoint: .bottom)
                    .frame(height: 320)
            }
            .ignoresSafeArea()
        )
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showResetPassword) {
            ResetPasswordView()
        }
    }

    // MARK: - Actions
    private func signIn() async {
        guard !email.isEmpty, !password.isEmpty else {
            errorMessage = "Please fill in all fields."
            return
        }
        isLoading = true
        errorMessage = nil
        do {
            try await auth.signIn(email: email, password: password)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    private func handleAppleSignIn(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let auth):
            guard let credential = auth.credential as? ASAuthorizationAppleIDCredential else { return }
            Task {
                try? await AuthService.shared.signInWithApple(credential: credential, accountType: accountType)
            }
        case .failure(let err):
            errorMessage = err.localizedDescription
        }
    }

}

// MARK: - Sign Up
struct SignUpView: View {
    let accountType: AccountType
    @StateObject private var auth = AuthService.shared
    @Environment(\.dismiss) private var dismiss

    @State private var name          = ""
    @State private var email         = ""
    @State private var password      = ""
    @State private var agreedToTerms = false
    @State private var errorMessage: String?
    @State private var isLoading     = false
    @State private var locationGranted = false
    @State private var avatarItem: PhotosPickerItem?
    @State private var avatarImage: Image?

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Join RePlate and start saving food")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(.secondary)
                        .padding(.top, 8)
                        .padding(.bottom, 28)

                    photoUpload.padding(.bottom, 28)

                    VStack(spacing: 18) {
                        SULabeledField(label: "Full Name",  placeholder: "Your name",          text: $name)
                        SULabeledField(label: "Email",      placeholder: "you@example.com",    text: $email,
                                       keyboardType: .emailAddress, autocap: .never)
                        SULabeledField(label: "Password",   placeholder: "Create a secure password", text: $password,
                                       isSecure: true)
                    }
                    .padding(.bottom, 24)

                    locationButton.padding(.bottom, 8)
                    Text("We need your location to show surplus food near you")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Color(.tertiaryLabel))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 20)

                    HStack(alignment: .top, spacing: 12) {
                        Button {
                            Haptics.selection()
                            agreedToTerms.toggle()
                        } label: {
                            ZStack {
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(agreedToTerms ? Color.rPrimaryStart : Color(.systemGray6))
                                    .frame(width: 22, height: 22)
                                    .overlay(RoundedRectangle(cornerRadius: 6)
                                        .stroke(agreedToTerms ? Color.clear : Color(.systemGray4), lineWidth: 1.5))
                                if agreedToTerms {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 12, weight: .black))
                                        .foregroundColor(.white)
                                }
                            }
                        }
                        .buttonStyle(.plain)

                        (Text("I have read and agree to the ")
                            .foregroundColor(.secondary)
                        + Text("Terms of Service").bold().foregroundColor(Color.rPrimaryStart)
                        + Text(" and ").foregroundColor(.secondary)
                        + Text("Privacy Policy").bold().foregroundColor(Color.rPrimaryStart))
                            .font(.system(size: 13, weight: .medium))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.bottom, 20)

                    if let err = errorMessage {
                        Text(err).font(.system(size: 13)).foregroundColor(.red)
                            .padding(.bottom, 8)
                    }

                    Button { Task { await signUp() } } label: {
                        ZStack {
                            if isLoading {
                                ProgressView().progressViewStyle(CircularProgressViewStyle(tint: .white))
                            } else {
                                Text("Create Account")
                                    .font(.system(size: 17, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(agreedToTerms ? Color.rPrimaryStart : Color(.systemGray4))
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .shadow(color: Color.rPrimaryStart.opacity(agreedToTerms ? 0.30 : 0), radius: 12, y: 5)
                    }
                    .disabled(isLoading || !agreedToTerms)
                    .padding(.bottom, 40)
                }
                .padding(.horizontal, 24)
            }
            .background(Color(.systemBackground).ignoresSafeArea())
            .navigationTitle("Create Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { dismiss() } label: {
                        ZStack {
                            Circle().fill(Color(.systemGray6)).frame(width: 36, height: 36)
                            Image(systemName: "chevron.left")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
        }
        .onChange(of: avatarItem) { _, item in
            Task {
                if let data = try? await item?.loadTransferable(type: Data.self),
                   let ui = UIImage(data: data) {
                    avatarImage = Image(uiImage: ui)
                }
            }
        }
    }

    private var photoUpload: some View {
        VStack(spacing: 8) {
            PhotosPicker(selection: $avatarItem, matching: .images) {
                ZStack {
                    Circle().fill(Color(.systemGray6)).frame(width: 96, height: 96)
                    if let avatarImage {
                        avatarImage.resizable().scaledToFill()
                            .frame(width: 96, height: 96).clipShape(Circle())
                    } else {
                        Circle()
                            .strokeBorder(Color(.systemGray4),
                                          style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                            .frame(width: 96, height: 96)
                        Image(systemName: "camera.fill")
                            .font(.system(size: 28, weight: .medium))
                            .foregroundColor(Color(.tertiaryLabel))
                    }
                    ZStack {
                        Circle().fill(Color.rPrimaryStart).frame(width: 28, height: 28)
                        Image(systemName: "camera.fill")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                    }
                    .offset(x: 32, y: 32)
                }
            }
            .buttonStyle(.plain)
            Text(avatarImage == nil ? "Add Photo" : "Change Photo")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var locationButton: some View {
        Button {
            Haptics.selection()
            LocationService.shared.requestPermission()
            locationGranted = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: locationGranted ? "location.fill" : "location")
                    .font(.system(size: 15, weight: .semibold))
                Text(locationGranted ? "Location Access Enabled" : "Allow Location Access")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
            }
            .foregroundColor(locationGranted ? Color.rPrimaryStart : .primary)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(locationGranted ? Color.rPrimaryStart.opacity(0.12) : Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16)
                .stroke(locationGranted ? Color.rPrimaryStart.opacity(0.4) : Color.clear, lineWidth: 1.5))
        }
        .disabled(locationGranted)
    }

    private func signUp() async {
        guard !name.isEmpty, !email.isEmpty, !password.isEmpty else {
            errorMessage = "Please fill in all fields."
            return
        }
        guard password.count >= 8 else {
            errorMessage = "Password must be at least 8 characters."
            return
        }
        isLoading = true
        errorMessage = nil
        do {
            try await auth.signUp(name: name, email: email, password: password, accountType: accountType)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}

private struct SULabeledField: View {
    let label: String
    let placeholder: String
    @Binding var text: String
    var keyboardType: UIKeyboardType = .default
    var autocap: TextInputAutocapitalization = .words
    var isSecure: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.secondary)
            Group {
                if isSecure {
                    SecureField(placeholder, text: $text)
                } else {
                    TextField(placeholder, text: $text)
                        .keyboardType(keyboardType)
                        .textInputAutocapitalization(autocap)
                }
            }
            .padding(.horizontal, 16)
            .frame(height: 52)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }
}

// MARK: - Reset Password
struct ResetPasswordView: View {
    @State private var email = ""
    @State private var sent = false
    @State private var isLoading = false
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: RSpace.lg) {
                VStack(spacing: RSpace.xs) {
                    Image(systemName: "envelope.badge.shield.half.filled.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(Color.rOlive)
                    Text(sent ? "Email Sent!" : "Reset Password")
                        .font(RFont.title2)
                    Text(sent
                         ? "Check your inbox for a link to reset your password."
                         : "Enter your email and we'll send a reset link.")
                        .font(RFont.body)
                        .foregroundColor(.rTextSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, RSpace.xl)

                if !sent {
                    RTextField(label: "Email", placeholder: "you@example.com", text: $email,
                               icon: "envelope", keyboardType: .emailAddress)
                    RPrimaryButton("Send Reset Link", isLoading: isLoading) {
                        Task {
                            isLoading = true
                            try? await AuthService.shared.resetPassword(email: email)
                            isLoading = false
                            sent = true
                        }
                    }
                } else {
                    RPrimaryButton("Back to Login") { dismiss() }
                }

                Spacer()
            }
            .padding(.horizontal, RSpace.lg)
            .background(Color.rBackground.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}
