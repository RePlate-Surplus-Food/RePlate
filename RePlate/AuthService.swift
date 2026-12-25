//
//  AuthService.swift
//  RePlate
//

import SwiftUI
import Combine
import Supabase
import AuthenticationServices

@MainActor
class RePlateAuthService: NSObject, ObservableObject {
    static let shared = RePlateAuthService()

    @Published var isAuthenticated = false
    @Published var currentUser: User?
    @Published var isLoading = false
    @Published var errorMessage: String?
    /// Set after a sign-up that still needs the emailed confirmation link.
    @Published var pendingConfirmationEmail: String?
    /// Set when the person arrived from a password reset link.
    @Published var needsNewPassword = false
    /// Set when a link from an email couldn't be used.
    @Published var linkError: String?
    /// Which social providers the server has switched on.
    @Published var googleEnabled = false
    @Published var appleEnabled = false

    // Where the links in Supabase's emails send people. Both must be listed under
    // Authentication → URL Configuration → Redirect URLs in the Supabase dashboard.
    static let confirmURL = URL(string: "com.JyotikaMithil.RePlate://auth-callback")!
    static let resetURL = URL(string: "com.JyotikaMithil.RePlate://reset-password")!

    // Apple Sign In state — all accessed on MainActor only.
    private var appleContinuation: CheckedContinuation<AppleSignInResult, Error>?
    private var appleNonce: String?
    // Strong reference keeps ASAuthorizationController alive until delegate fires.
    private var appleAuthController: ASAuthorizationController?

    // The current Supabase JWT — used to authenticate Edge Function calls.
    var accessToken: String? {
        supabase.auth.currentSession?.accessToken
    }

    private override init() {
        super.init()
        Task { await restoreSession() }
        Task { await loadProviders() }
        Task { await watchForSignOut() }
    }

    private func watchForSignOut() async {
        for await change in supabase.auth.authStateChanges where change.event == .signedOut {
            currentUser = nil
            isAuthenticated = false
        }
    }

    private func loadProviders() async {
        struct Settings: Decodable { let external: [String: Bool] }
        var request = URLRequest(url: SupabaseConfig.url.appendingPathComponent("auth/v1/settings"))
        request.setValue(SupabaseConfig.publishableKey, forHTTPHeaderField: "apikey")
        guard let (data, _) = try? await URLSession.shared.data(for: request),
              let settings = try? JSONDecoder().decode(Settings.self, from: data) else { return }
        appleEnabled = settings.external["apple"] ?? false
        // App Store guideline 4.8: Google sign-in only alongside Sign in with Apple
        googleEnabled = appleEnabled && (settings.external["google"] ?? false)
    }

    // MARK: - Restore session on launch

    private func restoreSession() async {
        do {
            // supabase.auth.session auto-refreshes the access token before returning.
            // It throws if no session exists or if the refresh token has expired —
            // no manual isExpired guard needed here.
            let session = try await supabase.auth.session
            await finishSignIn(userId: session.user.id.uuidString)
            UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
        } catch {
            // No saved session or refresh failed — user must sign in again.
        }
    }

    // MARK: - Email / Password Sign In

    func signIn(email: String, password: String) async -> Bool {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let session = try await supabase.auth.signIn(email: email, password: password)
            pendingConfirmationEmail = nil
            await finishSignIn(userId: session.user.id.uuidString)
            return true
        } catch {
            errorMessage = authErrorMessage(error)
            return false
        }
    }

    // MARK: - Email / Password Sign Up

    enum SignUpOutcome {
        case signedIn
        /// The account exists but can't be used until the emailed link is tapped.
        case confirmEmail
        case failed
    }

    /// `details` is kept on the account, so anything that can't be saved until the
    /// email is confirmed is still there at the first sign-in, on any device.
    func signUp(name: String, email: String, password: String, accountType: User.AccountType,
                details: [String: AnyJSON] = [:]) async -> SignUpOutcome {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        var data = details
        data["name"] = .string(name)
        data["account_type"] = .string(accountType.rawValue)
        data["accepted_terms_at"] = .string(ISO8601DateFormatter().string(from: Date()))

        do {
            let response = try await supabase.auth.signUp(
                email: email,
                password: password,
                data: data,
                redirectTo: Self.confirmURL
            )
            if let session = response.session {
                // Email confirmation is switched off: signed in straight away.
                await finishSignIn(userId: session.user.id.uuidString)
                return .signedIn
            }
            // For an address that already has an account, Supabase answers as if it
            // worked but returns a user with no identities.
            if response.user.identities?.isEmpty == true {
                errorMessage = "An account with this email already exists. Sign in instead."
                return .failed
            }
            pendingConfirmationEmail = email
            return .confirmEmail
        } catch {
            errorMessage = authErrorMessage(error)
            return .failed
        }
    }

    func resendConfirmation(email: String) async -> Bool {
        errorMessage = nil
        do {
            try await supabase.auth.resend(email: email, type: .signup, emailRedirectTo: Self.confirmURL)
            return true
        } catch {
            errorMessage = authErrorMessage(error)
            return false
        }
    }

    // MARK: - Password reset

    func sendPasswordReset(email: String) async -> Bool {
        errorMessage = nil
        do {
            try await supabase.auth.resetPasswordForEmail(email, redirectTo: Self.resetURL)
            return true
        } catch {
            errorMessage = authErrorMessage(error)
            return false
        }
    }

    func setNewPassword(_ password: String) async -> Bool {
        errorMessage = nil
        do {
            _ = try await supabase.auth.update(user: UserAttributes(password: password))
            needsNewPassword = false
            return true
        } catch {
            errorMessage = authErrorMessage(error)
            return false
        }
    }

    // MARK: - Links from emails

    func handle(_ url: URL) async {
        guard url.host == "auth-callback" || url.host == "reset-password" else { return }
        do {
            let session = try await supabase.auth.session(from: url)
            pendingConfirmationEmail = nil
            await finishSignIn(userId: session.user.id.uuidString)
            needsNewPassword = url.host == "reset-password"
        } catch {
            linkError = "That link couldn't be used. Sign in, or ask for a new one."
        }
    }

    // MARK: - After any successful sign-in

    private func finishSignIn(userId: String) async {
        await createProfileIfMissing()
        await loadProfile(userId: userId)
        if currentUser?.accountType == .restaurant { await createRestaurantIfMissing() }
        await PendingUploads.upload()
        isAuthenticated = true
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
    }

    private func createProfileIfMissing() async {
        guard let user = supabase.auth.currentSession?.user else { return }
        struct ID: Decodable { let id: String }
        guard let rows: [ID] = try? await supabase.from("profiles")
            .select("id").eq("id", value: user.id.uuidString).execute().value,
              rows.isEmpty else { return }
        _ = try? await supabase.from("profiles").insert([
            "id": user.id.uuidString,
            "name": user.userMetadata["name"]?.stringValue ?? "",
            "account_type": user.userMetadata["account_type"]?.stringValue ?? "customer"
        ]).execute()
    }

    /// Writes the restaurant row from the sign-up details, the first time it can.
    private func createRestaurantIfMissing() async {
        guard let user = supabase.auth.currentSession?.user else { return }
        let uid = user.id.uuidString
        do {
            guard try await RestaurantStore.id(ownedBy: uid) == nil else { return }
        } catch {
            return
        }

        struct Insert: Encodable {
            let owner_id: String
            let name: String
            let cuisine: [String]
            let address: String
            let phone_number: String
            let email: String
            let operating_hours: [[String: String]]?
        }
        let meta = user.userMetadata
        let hours = meta["operating_hours"]?.arrayValue?.compactMap {
            $0.objectValue?.compactMapValues(\.stringValue)
        }
        let cuisine = meta["cuisine"]?.stringValue ?? ""
        do {
            try await supabase.from("restaurants").insert(Insert(
                owner_id: uid,
                name: meta["name"]?.stringValue ?? "My Restaurant",
                cuisine: cuisine.isEmpty ? ["Other"] : [cuisine],
                address: meta["address"]?.stringValue ?? "",
                phone_number: meta["phone"]?.stringValue ?? "",
                email: user.email ?? "",
                operating_hours: hours
            )).execute()
        } catch {
            errorMessage = "Your restaurant details weren't saved. Add them under Profile, Restaurant Details."
        }
    }

    // MARK: - Sign In with Apple

    func signInWithApple() async -> Bool {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let result = try await performAppleSignIn()
            let session = try await supabase.auth.signInWithIdToken(
                credentials: .init(
                    provider: .apple,
                    idToken: result.idToken,
                    nonce: result.nonce
                )
            )
            await finishSignIn(userId: session.user.id.uuidString)
            return true
        } catch {
            if (error as NSError).code == ASAuthorizationError.canceled.rawValue { return false }
            errorMessage = authErrorMessage(error)
            return false
        }
    }

    // MARK: - Sign In with Google (Supabase OAuth via ASWebAuthenticationSession)

    func signInWithGoogle() async -> Bool {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let redirectURL = Self.confirmURL
            let session = try await supabase.auth.signInWithOAuth(
                provider: .google,
                redirectTo: redirectURL
            )
            await finishSignIn(userId: session.user.id.uuidString)
            return true
        } catch {
            if (error as NSError).domain == ASWebAuthenticationSessionErrorDomain,
               (error as NSError).code == ASWebAuthenticationSessionError.canceledLogin.rawValue {
                return false
            }
            errorMessage = authErrorMessage(error)
            return false
        }
    }

    // MARK: - Sign In with Yahoo (not supported — Yahoo is not an OAuth provider in Supabase)

    func signInWithYahoo() async -> Bool {
        errorMessage = "Yahoo sign-in is not supported. Please use Google, Apple, or email."
        return false
    }

    // MARK: - Sign Out

    func signOut() {
        Task {
            await Alerts.forget()
            try? await supabase.auth.signOut()
        }
        currentUser = nil
        isAuthenticated = false
        hapticFeedback(.success)
    }

    // MARK: - Delete Account

    /// Removes the sign-in itself and everything that hangs off it. Only the server can
    /// do that: see `delete_account` in supabase/launch_setup.sql.
    func deleteAccount() async -> Bool {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let uid = supabase.auth.currentSession?.user.id.uuidString.lowercased()
            try await supabase.rpc("delete_account").execute()
            if let uid { await ImageStore.removeAll(ownedBy: uid) }
            signOut()
            return true
        } catch {
            errorMessage = "Your account couldn't be deleted. Email replateog@gmail.com and we'll do it for you."
            return false
        }
    }

    // MARK: - Profile Update

    func updateProfile(name: String, phoneNumber: String?) async throws {
        guard let userId = supabase.auth.currentSession?.user.id.uuidString else {
            throw AccountError.signedOut
        }
        try await supabase.from("profiles")
            .update(["name": AnyJSON.string(name),
                     "phone_number": phoneNumber.map(AnyJSON.string) ?? .null])
            .eq("id", value: userId)
            .execute()
        currentUser?.name = name
        currentUser?.phoneNumber = phoneNumber
    }

    // MARK: - Load profile from database

    func loadProfile(userId: String) async {
        do {
            let profile: ProfileRow = try await supabase
                .from("profiles")
                .select()
                .eq("id", value: userId)
                .single()
                .execute()
                .value

            currentUser = User(
                id: userId,
                email: supabase.auth.currentSession?.user.email ?? "",
                name: profile.name,
                phoneNumber: profile.phoneNumber,
                profileImageURL: profile.profileImageURL,
                accountType: User.AccountType(rawValue: profile.accountType) ?? .customer,
                createdAt: profile.createdAt,
                verifiedRestaurant: profile.verifiedRestaurant,
                stripeAccountId: profile.stripeAccountId,
                mealsSaved: profile.mealsSaved,
                co2Reduced: profile.coReduced,
                foodRescued: profile.foodRescued
            )
        } catch {
            // Profile doesn't exist yet (new user before trigger fires) — build minimal user
            if let authUser = supabase.auth.currentSession?.user {
                currentUser = User(
                    id: authUser.id.uuidString,
                    email: authUser.email ?? "",
                    name: authUser.userMetadata["name"]?.stringValue
                        ?? authUser.email?.components(separatedBy: "@").first
                        ?? "User",
                    phoneNumber: nil,
                    profileImageURL: nil,
                    accountType: User.AccountType(
                        rawValue: authUser.userMetadata["account_type"]?.stringValue ?? ""
                    ) ?? .customer,
                    createdAt: Date(),
                    verifiedRestaurant: false,
                    stripeAccountId: nil,
                    mealsSaved: 0,
                    co2Reduced: 0,
                    foodRescued: 0
                )
            }
        }
    }

    // MARK: - Helpers

    private func authErrorMessage(_ error: Error) -> String {
        let msg = error.localizedDescription.lowercased()
        if msg.contains("not confirmed") {
            return "Please confirm your email first. Check your inbox for the link."
        }
        if msg.contains("invalid login") || msg.contains("wrong password") {
            return "Invalid email or password."
        }
        if msg.contains("already registered") {
            return "An account with this email already exists."
        }
        if msg.contains("not authorized") {
            return "Olive can't send email to that address yet. Contact replateog@gmail.com."
        }
        if msg.contains("rate limit") || msg.contains("security purposes") {
            return "Too many emails just now. Please wait a while and try again."
        }
        if msg.contains("network") || msg.contains("connection") || msg.contains("offline") {
            return "No internet connection. Please try again."
        }
        return error.localizedDescription
    }
}

enum AccountError: LocalizedError {
    case signedOut
    var errorDescription: String? { "You're signed out. Sign in and try again." }
}

// MARK: - Profile row (Decodable from Supabase)

private struct ProfileRow: Decodable {
    let name: String
    let accountType: String
    let stripeAccountId: String?
    let phoneNumber: String?
    let profileImageURL: String?
    let verifiedRestaurant: Bool
    let mealsSaved: Int
    let coReduced: Double
    let foodRescued: Double
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case name
        case accountType = "account_type"
        case stripeAccountId = "stripe_account_id"
        case phoneNumber = "phone_number"
        case profileImageURL = "profile_image_url"
        case verifiedRestaurant = "verified_restaurant"
        case mealsSaved = "meals_saved"
        case coReduced = "co2_reduced"
        case foodRescued = "food_rescued"
        case createdAt = "created_at"
    }
}

// MARK: - Sign in with Apple helpers

private struct AppleSignInResult {
    let idToken: String
    let nonce: String
}

extension RePlateAuthService: ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {

    private func performAppleSignIn() async throws -> AppleSignInResult {
        let nonce = randomNonceString()
        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = [.fullName, .email]
        request.nonce = sha256(nonce)

        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self
        // Retain the controller on self so it is not released after
        // performRequests() returns but before the delegate fires.
        appleAuthController = controller

        return try await withCheckedThrowingContinuation { continuation in
            self.appleContinuation = continuation
            self.appleNonce = nonce
            DispatchQueue.main.async {
                controller.performRequests()
            }
        }
    }

    func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithAuthorization authorization: ASAuthorization
    ) {
        guard
            let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
            let tokenData = credential.identityToken,
            let idToken = String(data: tokenData, encoding: .utf8),
            let nonce = appleNonce,
            let continuation = appleContinuation
        else { return }

        appleContinuation = nil
        appleNonce = nil
        appleAuthController = nil
        continuation.resume(returning: AppleSignInResult(idToken: idToken, nonce: nonce))
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        guard let continuation = appleContinuation else { return }
        appleContinuation = nil
        appleNonce = nil
        appleAuthController = nil
        continuation.resume(throwing: error)
    }

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        // .keyWindow is the correct API on iOS 15+; the old .windows approach is deprecated.
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.keyWindow ?? UIWindow()
    }
}
