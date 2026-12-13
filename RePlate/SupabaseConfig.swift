//
//  SupabaseConfig.swift
//  RePlate
//
//  NOTE: The key below is the publishable (anon) key. It is designed to be shipped in
//  client apps and is protected by Row Level Security in the database. NEVER put the
//  Supabase service_role key in the app or in git.
//

import Foundation
import Supabase

enum SupabaseConfig {
    static let url = URL(string: "https://qubatmvrhcvllqwakcgk.supabase.co")!
    static let publishableKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InF1YmF0bXZyaGN2bGxxd2FrY2drIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODE4ODUxMDYsImV4cCI6MjA5NzQ2MTEwNn0.-YL8KSwy5v2j1nBpZfscM8SnuWHeKgsi2wibSKznx4I"
}

// Shared Supabase client — used throughout the app for auth, database, and storage.
let supabase = SupabaseClient(
    supabaseURL: SupabaseConfig.url,
    supabaseKey: SupabaseConfig.publishableKey,
    options: SupabaseClientOptions(
        auth: SupabaseClientOptions.AuthOptions(
            emitLocalSessionAsInitialSession: true
        )
    )
)
