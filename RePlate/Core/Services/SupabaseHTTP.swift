import Foundation

// Lightweight URLSession-based Supabase REST + Auth client.
// No SDK dependency — uses the REST API directly.
enum SupabaseHTTP {
    static let baseURL = "https://cahwspfvdgnkigxuezee.supabase.co"
    // NOTE: Publishable (anon) key only — safe to ship in the app.
    // Protected by Row Level Security. NEVER put the service_role key here.
    static let anonKey = "sb_publishable_djVRL7TQENkfAkO3XVPbhw_A4N4JMZK"

    // MARK: - Token storage

    static var accessToken: String? {
        get { UserDefaults.standard.string(forKey: "sb_access_token") }
        set {
            if let v = newValue { UserDefaults.standard.set(v, forKey: "sb_access_token") }
            else { UserDefaults.standard.removeObject(forKey: "sb_access_token") }
        }
    }

    static var supabaseUserId: String? {
        get { UserDefaults.standard.string(forKey: "sb_user_id") }
        set {
            if let v = newValue { UserDefaults.standard.set(v, forKey: "sb_user_id") }
            else { UserDefaults.standard.removeObject(forKey: "sb_user_id") }
        }
    }

    // MARK: - Shared date decoder

    static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .custom { decoder in
            let str = try decoder.singleValueContainer().decode(String.self)
            // Try standard ISO8601 first, then with fractional seconds
            for fmt in [
                "yyyy-MM-dd'T'HH:mm:ssXXXXX",
                "yyyy-MM-dd'T'HH:mm:ss.SSSSSSXXXXX",
                "yyyy-MM-dd'T'HH:mm:ss.SSSXXXXX"
            ] {
                let f = DateFormatter()
                f.locale = Locale(identifier: "en_US_POSIX")
                f.dateFormat = fmt
                if let date = f.date(from: str) { return date }
            }
            throw DecodingError.dataCorruptedError(
                in: try decoder.singleValueContainer(),
                debugDescription: "Cannot parse date: \(str)"
            )
        }
        return d
    }()

    // MARK: - Auth structs

    struct AuthResponse: Decodable {
        let access_token: String
        let refresh_token: String?
        let user: SBUser
    }

    struct SBUser: Decodable {
        let id: String
        let email: String?
        let user_metadata: UserMeta?
        struct UserMeta: Decodable {
            let name: String?
            let account_type: String?
        }
    }

    struct SBError: Decodable, Error {
        let message: String
        let error: String?
    }

    // MARK: - Auth

    static func signIn(email: String, password: String) async throws -> AuthResponse {
        let url = URL(string: "\(baseURL)/auth/v1/token?grant_type=password")!
        return try await request(url: url, method: "POST", authenticated: false,
            body: ["email": email, "password": password])
    }

    static func signUp(name: String, email: String, password: String, accountType: String) async throws -> AuthResponse {
        let url = URL(string: "\(baseURL)/auth/v1/signup")!
        let body: [String: Any] = [
            "email": email,
            "password": password,
            "data": ["name": name, "account_type": accountType]
        ]
        return try await request(url: url, method: "POST", authenticated: false, body: body)
    }

    // Upserts the profile row — called after sign-up/sign-in as a trigger fallback.
    static func upsertProfile(id: String, name: String, email: String, accountType: String) async {
        let url = URL(string: "\(baseURL)/rest/v1/profiles")!
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        headers(authenticated: true, extra: [
            "Prefer": "resolution=merge-duplicates,return=minimal"
        ]).forEach { req.setValue($1, forHTTPHeaderField: $0) }
        let body: [String: Any] = ["id": id, "email": email, "name": name, "account_type": accountType]
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        _ = try? await URLSession.shared.data(for: req)
    }

    static func signOut() async {
        guard let token = accessToken else { return }
        let url = URL(string: "\(baseURL)/auth/v1/logout")!
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue(anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        _ = try? await URLSession.shared.data(for: req)
    }

    // MARK: - REST GET

    static func get<T: Decodable>(_ path: String, query: [String: String] = [:]) async throws -> T {
        var comps = URLComponents(string: "\(baseURL)/rest/v1\(path)")!
        if !query.isEmpty {
            comps.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        return try await request(url: comps.url!, method: "GET", authenticated: true, body: nil as [String: String]?)
    }

    // MARK: - REST POST

    static func post(_ path: String, body: [String: Any]) async throws {
        let url = URL(string: "\(baseURL)/rest/v1\(path)")!
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        headers(authenticated: true, extra: ["Prefer": "return=minimal"]).forEach { req.setValue($1, forHTTPHeaderField: $0) }
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        _ = try await URLSession.shared.data(for: req)
    }

    // MARK: - REST DELETE

    static func delete(_ path: String, query: [String: String] = [:]) async throws {
        var comps = URLComponents(string: "\(baseURL)/rest/v1\(path)")!
        if !query.isEmpty {
            comps.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        var req = URLRequest(url: comps.url!)
        req.httpMethod = "DELETE"
        headers(authenticated: true).forEach { req.setValue($1, forHTTPHeaderField: $0) }
        _ = try await URLSession.shared.data(for: req)
    }

    // MARK: - RPC (PostgREST function call)
    // Returns T — pass [SBRow].self when the function RETURNs TABLE.

    static func rpc<T: Decodable>(_ function: String, params: [String: Any]) async throws -> T {
        let url = URL(string: "\(baseURL)/rest/v1/rpc/\(function)")!
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        headers(authenticated: true).forEach { req.setValue($1, forHTTPHeaderField: $0) }
        req.httpBody = try JSONSerialization.data(withJSONObject: params)
        let (data, response) = try await URLSession.shared.data(for: req)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200...299).contains(code) else {
            if let err = try? JSONDecoder().decode(SBError.self, from: data) { throw err }
            throw URLError(.badServerResponse)
        }
        return try decoder.decode(T.self, from: data)
    }

    // MARK: - REST PATCH

    static func patch(_ path: String, query: [String: String] = [:], body: [String: Any]) async throws {
        var comps = URLComponents(string: "\(baseURL)/rest/v1\(path)")!
        if !query.isEmpty {
            comps.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        var req = URLRequest(url: comps.url!)
        req.httpMethod = "PATCH"
        headers(authenticated: true, extra: ["Prefer": "return=minimal"]).forEach { req.setValue($1, forHTTPHeaderField: $0) }
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        _ = try? await URLSession.shared.data(for: req)
    }

    // MARK: - Private helpers

    private static func headers(authenticated: Bool, extra: [String: String] = [:]) -> [String: String] {
        var h: [String: String] = [
            "apikey": anonKey,
            "Content-Type": "application/json"
        ]
        if authenticated, let token = accessToken {
            h["Authorization"] = "Bearer \(token)"
        } else {
            h["Authorization"] = "Bearer \(anonKey)"
        }
        extra.forEach { h[$0.key] = $0.value }
        return h
    }

    private static func request<T: Decodable, B: Encodable>(
        url: URL, method: String, authenticated: Bool, body: B?
    ) async throws -> T {
        var req = URLRequest(url: url)
        req.httpMethod = method
        headers(authenticated: authenticated).forEach { req.setValue($1, forHTTPHeaderField: $0) }
        if let body {
            req.httpBody = try JSONEncoder().encode(body)
        }
        let (data, response) = try await URLSession.shared.data(for: req)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200...299).contains(code) else {
            if let err = try? JSONDecoder().decode(SBError.self, from: data) { throw err }
            throw URLError(.badServerResponse)
        }
        return try decoder.decode(T.self, from: data)
    }

    private static func request<T: Decodable>(
        url: URL, method: String, authenticated: Bool, body: [String: Any]?
    ) async throws -> T {
        var req = URLRequest(url: url)
        req.httpMethod = method
        headers(authenticated: authenticated).forEach { req.setValue($1, forHTTPHeaderField: $0) }
        if let body {
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        let (data, response) = try await URLSession.shared.data(for: req)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200...299).contains(code) else {
            if let err = try? JSONDecoder().decode(SBError.self, from: data) { throw err }
            throw URLError(.badServerResponse)
        }
        return try decoder.decode(T.self, from: data)
    }
}
