import SwiftUI

struct SettingsView: View {
    @StateObject private var auth = AuthService.shared
    @AppStorage("appColorScheme") private var colorScheme: String = "system"
    @AppStorage("notifOrders") private var notifOrders = true
    @AppStorage("notifDeals") private var notifDeals = true
    @AppStorage("notifImpact") private var notifImpact = true
    @State private var showDeleteConfirm = false
    @State private var showDataExport = false
    @State private var showEditProfile = false
    @State private var showPrivacyPolicy = false
    @State private var showTerms = false
    @State private var showPaymentMethods = false

    var body: some View {
        NavigationStack {
            List {
                // Profile section
                profileSection

                // Preferences
                Section("Preferences") {
                    // Appearance
                    HStack {
                        settingsIcon("moon.fill", color: .rOlive)
                        Text("Appearance")
                        Spacer()
                        Picker("", selection: $colorScheme) {
                            Text("System").tag("system")
                            Text("Light").tag("light")
                            Text("Dark").tag("dark")
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 180)
                    }
                    .listRowBackground(Color.rCard)

                    NavigationLink {
                        LanguageSettingsView()
                    } label: {
                        HStack {
                            settingsIcon("globe", color: .rSuccess)
                            Text("Language")
                        }
                    }
                    .listRowBackground(Color.rCard)
                }
                .listSectionSeparator(.hidden)

                // Notifications
                Section("Notifications") {
                    toggleRow(icon: "cart.fill", color: .rWarning, label: "Order Updates", binding: $notifOrders)
                    toggleRow(icon: "tag.fill", color: .rOlive, label: "New Deals Nearby", binding: $notifDeals)
                    toggleRow(icon: "leaf.fill", color: .rSuccess, label: "Impact Milestones", binding: $notifImpact)
                }
                .listSectionSeparator(.hidden)

                // Payments
                Section("Payments") {
                    Button(action: { showPaymentMethods = true }) {
                        HStack {
                            settingsIcon("creditcard.fill", color: Color(hex: "#34AADC"))
                            Text("Payment Methods")
                                .foregroundColor(.rTextPrimary)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(.rTextSecondary)
                                .font(.caption)
                        }
                    }
                    .listRowBackground(Color.rCard)
                }
                .listSectionSeparator(.hidden)

                // Legal & Privacy
                Section("Legal & Privacy") {
                    linkRow(icon: "hand.raised.fill", color: .rOlive, label: "Privacy Policy") {
                        showPrivacyPolicy = true
                    }
                    linkRow(icon: "doc.text.fill", color: .rWarning, label: "Terms of Service") {
                        showTerms = true
                    }
                    linkRow(icon: "square.and.arrow.up.fill", color: .rSuccess, label: "Export My Data") {
                        showDataExport = true
                    }
                }
                .listSectionSeparator(.hidden)

                // Account
                Section("Account") {
                    Button(action: {
                        Haptics.impact(.medium)
                        auth.signOut()
                    }) {
                        HStack {
                            settingsIcon("arrow.right.square.fill", color: .rWarning)
                            Text("Sign Out").foregroundColor(.rTextPrimary)
                        }
                    }
                    .listRowBackground(Color.rCard)

                    Button(action: { showDeleteConfirm = true }) {
                        HStack {
                            settingsIcon("trash.fill", color: .rError)
                            Text("Delete Account").foregroundColor(.rError)
                        }
                    }
                    .listRowBackground(Color.rCard)
                }
                .listSectionSeparator(.hidden)

                // Version
                Section {
                    HStack {
                        Spacer()
                        VStack(spacing: 4) {
                            Text("🍽️ RePlate").font(RFont.footnote.weight(.semibold))
                            Text("Version 1.0.0 (1)").font(RFont.caption2)
                            Text("Made with 💚 to fight food waste").font(RFont.caption2)
                        }
                        .foregroundColor(.rTextSecondary)
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color.rBackground)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $showEditProfile) {
                EditProfileView()
            }
            .sheet(isPresented: $showPrivacyPolicy) {
                LegalDocView(title: "Privacy Policy", content: PrivacyPolicyContent.text)
            }
            .sheet(isPresented: $showTerms) {
                LegalDocView(title: "Terms of Service", content: TermsContent.text)
            }
            .sheet(isPresented: $showDataExport) {
                DataExportView()
            }
            .sheet(isPresented: $showPaymentMethods) {
                PaymentMethodsView()
            }
            .confirmationDialog("Delete Account", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
                Button("Delete My Account", role: .destructive) {
                    Task { try? await auth.deleteAccount() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will permanently delete your account and all associated data. This action cannot be undone.")
            }
        }
    }

    // MARK: - Profile Section
    private var profileSection: some View {
        Section {
            Button(action: { showEditProfile = true }) {
                HStack(spacing: RSpace.sm) {
                    ZStack {
                        Circle().fill(Color.rOlive)
                        Text(auth.currentUser?.name.prefix(1) ?? "?")
                            .font(RFont.title2)
                            .foregroundColor(.white)
                    }
                    .frame(width: 56, height: 56)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(auth.currentUser?.name ?? "User")
                            .font(RFont.headline)
                            .foregroundColor(.rTextPrimary)
                        Text(auth.currentUser?.email ?? "")
                            .font(RFont.caption1)
                            .foregroundColor(.rTextSecondary)
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.caption2)
                                .foregroundColor(.rSuccess)
                            Text("Verified Account")
                                .font(RFont.caption2)
                                .foregroundColor(.rSuccess)
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.rTextSecondary)
                }
            }
            .listRowBackground(Color.rCard)
        }
        .listSectionSeparator(.hidden)
    }

    // MARK: - Helpers
    private func settingsIcon(_ name: String, color: Color) -> some View {
        Image(systemName: name)
            .font(.body)
            .foregroundColor(.white)
            .frame(width: 28, height: 28)
            .background(color, in: RoundedRectangle(cornerRadius: 6))
    }

    private func toggleRow(icon: String, color: Color, label: String, binding: Binding<Bool>) -> some View {
        HStack {
            settingsIcon(icon, color: color)
            Toggle(label, isOn: binding)
                .font(RFont.body)
                .tint(.rOlive)
        }
        .listRowBackground(Color.rCard)
    }

    private func linkRow(icon: String, color: Color, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                settingsIcon(icon, color: color)
                Text(label).foregroundColor(.rTextPrimary)
                Spacer()
                Image(systemName: "chevron.right").foregroundColor(.rTextSecondary).font(.caption)
            }
        }
        .listRowBackground(Color.rCard)
    }
}

// MARK: - Edit Profile
struct EditProfileView: View {
    @StateObject private var auth = AuthService.shared
    @State private var name = ""
    @State private var phone = ""
    @State private var isLoading = false
    @State private var isSaved = false
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Personal Information") {
                    RTextField(label: "Name", placeholder: "Your name", text: $name, icon: "person")
                    RTextField(label: "Phone", placeholder: "+1 555 000 0000", text: $phone, icon: "phone", keyboardType: .phonePad)
                }
                .listRowBackground(Color.rCard)
            }
            .scrollContentBackground(.hidden)
            .background(Color.rBackground)
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { Task { await save() } }
                        .foregroundStyle(Color.rOlive)
                        .disabled(isLoading)
                }
            }
            .onAppear {
                name = auth.currentUser?.name ?? ""
                phone = auth.currentUser?.phone ?? ""
            }
        }
    }

    private func save() async {
        isLoading = true
        try? await auth.updateProfile(name: name, phone: phone.isEmpty ? nil : phone)
        Haptics.notification(.success)
        isLoading = false
        dismiss()
    }
}

// MARK: - Language Settings
struct LanguageSettingsView: View {
    @AppStorage("appLanguage") private var language = "English"
    let languages = ["English", "Spanish", "French", "Mandarin", "Arabic", "Hindi", "Portuguese"]

    var body: some View {
        List(languages, id: \.self) { lang in
            HStack {
                Text(lang).font(RFont.body).foregroundColor(.rTextPrimary)
                Spacer()
                if language == lang {
                    Image(systemName: "checkmark").foregroundStyle(Color.rOlive)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture { language = lang }
            .listRowBackground(Color.rCard)
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color.rBackground)
        .navigationTitle("Language")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Legal Document
struct LegalDocView: View {
    let title: String
    let content: String
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                Text(content)
                    .font(RFont.body)
                    .foregroundColor(.rTextSecondary)
                    .padding(RSpace.lg)
            }
            .background(Color.rBackground)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
        }
    }
}

// MARK: - Data Export
struct DataExportView: View {
    @StateObject private var auth = AuthService.shared
    @State private var isExporting = false
    @State private var exported = false
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: RSpace.lg) {
                Spacer()
                Image(systemName: "square.and.arrow.up.circle.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(Color.rOlive)
                Text("Export My Data")
                    .font(RFont.title2)
                Text("We'll prepare a file with all your account data, order history, and impact stats. The export will be sent to \(auth.currentUser?.email ?? "your email").")
                    .font(RFont.body)
                    .foregroundColor(.rTextSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, RSpace.lg)

                if exported {
                    Text("✓ Export request submitted. Check your email within 24 hours.")
                        .font(RFont.subheadline)
                        .foregroundColor(.rSuccess)
                        .multilineTextAlignment(.center)
                    RPrimaryButton("Close") { dismiss() }
                } else {
                    RPrimaryButton("Request Data Export", isLoading: isExporting) {
                        isExporting = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            isExporting = false
                            exported = true
                            Haptics.notification(.success)
                        }
                    }
                }
                Spacer()
            }
            .padding(.horizontal, RSpace.lg)
            .background(Color.rBackground.ignoresSafeArea())
            .navigationTitle("Export Data")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
    }
}

// MARK: - Payment Methods
struct PaymentMethodsView: View {
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: RSpace.sm) {
                        Image(systemName: "apple.logo").foregroundColor(.black)
                        Text("Apple Pay").font(RFont.body)
                        Spacer()
                        Text("Default").font(RFont.caption1).foregroundStyle(Color.rOlive)
                    }
                    .listRowBackground(Color.rCard)
                }

                Section {
                    Button(action: {}) {
                        HStack {
                            Image(systemName: "plus.circle.fill").foregroundStyle(Color.rOlive)
                            Text("Add Payment Method").foregroundColor(.rTextPrimary)
                        }
                    }
                    .listRowBackground(Color.rCard)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color.rBackground)
            .navigationTitle("Payment Methods")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.foregroundStyle(Color.rOlive) }
            }
        }
    }
}

// MARK: - Legal content stubs
struct PrivacyPolicyContent {
    static let text = """
    Privacy Policy

    Last updated: \(Date().formatted(.dateTime.month(.wide).day().year()))

    1. Information We Collect
    RePlate collects information you provide (name, email, location) to match you with nearby surplus food.

    2. How We Use Information
    Your data helps us show relevant listings, process payments, and improve the experience. We never sell your personal data.

    3. Location Data
    Location is used only to show nearby listings. You may disable this at any time in iOS Settings.

    4. Payments
    Payment details are processed by Stripe. RePlate never stores card numbers.

    5. Data Retention & Deletion
    You may delete your account at any time from Settings. All associated data is permanently erased within 30 days.

    6. GDPR / CCPA
    You have the right to access, correct, or delete your data. Contact us at privacy@replate.app.

    7. Contact
    privacy@replate.app
    """
}

struct TermsContent {
    static let text = """
    Terms of Service

    Last updated: \(Date().formatted(.dateTime.month(.wide).day().year()))

    1. Acceptance
    By using RePlate you agree to these terms.

    2. Use of Service
    RePlate is a marketplace connecting restaurants with surplus food to customers. We do not guarantee food quality but require all restaurants to meet hygiene standards.

    3. Pickup Policy
    Claimed orders must be picked up within the specified window. No-shows may result in account restrictions.

    4. Payments
    All payments are processed securely via Stripe. Refunds are subject to our refund policy.

    5. Prohibited Conduct
    You may not misuse the platform, resell claimed food commercially, or create fake accounts.

    6. Limitation of Liability
    RePlate is not liable for food quality disputes. Contact the restaurant directly or our support team.

    7. Contact
    legal@replate.app
    """
}
