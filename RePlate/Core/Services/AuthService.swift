import Foundation
import Combine
import AuthenticationServices

// MARK: - Auth State
enum AuthState {
    case unauthenticated
    case authenticated(RUser)
    case loading
}

// MARK: - Auth Service (Firebase/Supabase ready)
@MainActor
final class AuthService: ObservableObject {
    static let shared = AuthService()

    @Published var authState: AuthState = .unauthenticated
    @Published var currentUser: RUser?
    @Published var isLoading = false
    @Published var error: String?

    private init() {
        checkPersistedSession()
    }

    var isAuthenticated: Bool {
        if case .authenticated = authState { return true }
        return false
    }

    // MARK: - Session
    private func checkPersistedSession() {
        if let data = UserDefaults.standard.data(forKey: "rp_user"),
           let user = try? JSONDecoder().decode(RUser.self, from: data) {
            currentUser = user
            authState = .authenticated(user)
        }
    }

    private func persistSession(_ user: RUser) {
        currentUser = user
        authState = .authenticated(user)
        if let data = try? JSONEncoder().encode(user) {
            UserDefaults.standard.set(data, forKey: "rp_user")
        }
    }

    func clearSession() {
        currentUser = nil
        authState = .unauthenticated
        UserDefaults.standard.removeObject(forKey: "rp_user")
        SupabaseHTTP.accessToken = nil
        SupabaseHTTP.supabaseUserId = nil
    }

    // MARK: - Email Auth
    func signUp(name: String, email: String, password: String, accountType: AccountType) async throws {
        isLoading = true
        defer { isLoading = false }
        let auth = try await SupabaseHTTP.signUp(
            name: name, email: email, password: password,
            accountType: accountType.rawValue
        )
        SupabaseHTTP.accessToken = auth.access_token
        SupabaseHTTP.supabaseUserId = auth.user.id
        let resolvedName = auth.user.user_metadata?.name ?? name
        let resolvedEmail = auth.user.email ?? email
        // Ensure profile row exists (trigger fallback)
        await SupabaseHTTP.upsertProfile(
            id: auth.user.id, name: resolvedName,
            email: resolvedEmail, accountType: accountType.rawValue
        )
        let user = RUser(
            id: auth.user.id, name: resolvedName, email: resolvedEmail,
            phone: nil, avatarURL: nil, accountType: accountType,
            createdAt: Date(), mealsSaved: 0, co2Reduced: 0, isVerified: false
        )
        persistSession(user)
    }

    func signIn(email: String, password: String) async throws {
        isLoading = true
        defer { isLoading = false }
        let auth = try await SupabaseHTTP.signIn(email: email, password: password)
        SupabaseHTTP.accessToken = auth.access_token
        SupabaseHTTP.supabaseUserId = auth.user.id
        let meta = auth.user.user_metadata
        let accountType = AccountType(rawValue: meta?.account_type ?? "customer") ?? .customer
        let resolvedName = meta?.name ?? email
        let resolvedEmail = auth.user.email ?? email
        // Ensure profile row exists (trigger fallback)
        await SupabaseHTTP.upsertProfile(
            id: auth.user.id, name: resolvedName,
            email: resolvedEmail, accountType: accountType.rawValue
        )
        let user = RUser(
            id: auth.user.id, name: resolvedName, email: resolvedEmail,
            phone: nil, avatarURL: nil, accountType: accountType,
            createdAt: Date(), mealsSaved: 0, co2Reduced: 0, isVerified: true
        )
        persistSession(user)
    }

    func signInWithApple(credential: ASAuthorizationAppleIDCredential, accountType: AccountType) async throws {
        isLoading = true
        defer { isLoading = false }
        let name = [credential.fullName?.givenName, credential.fullName?.familyName]
            .compactMap { $0 }.joined(separator: " ")
        try await Task.sleep(nanoseconds: 600_000_000)
        let user = RUser(
            id: credential.user,
            name: name.isEmpty ? "RePlate User" : name,
            email: credential.email ?? "",
            phone: nil,
            avatarURL: nil,
            accountType: accountType,
            createdAt: Date(),
            mealsSaved: 0,
            co2Reduced: 0,
            isVerified: true
        )
        persistSession(user)
    }

    func resetPassword(email: String) async throws {
        try await Task.sleep(nanoseconds: 600_000_000)
    }

    func signOut() {
        Task { await SupabaseHTTP.signOut() }
        clearSession()
    }

    func deleteAccount() async throws {
        isLoading = true
        defer { isLoading = false }
        try await Task.sleep(nanoseconds: 800_000_000)
        clearSession()
    }

    func updateProfile(name: String, phone: String?) async throws {
        guard var user = currentUser else { return }
        isLoading = true
        defer { isLoading = false }
        try await Task.sleep(nanoseconds: 500_000_000)
        user.name = name
        user.phone = phone
        persistSession(user)
    }
}
