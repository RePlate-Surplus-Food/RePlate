//
//  ProfileView.swift
//  RePlate
//
//  Created by Jyotika Sadani on 5/26/26.
//

import SwiftUI
import PhotosUI
import Supabase

struct ProfileView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var viewModel = ProfileViewModel()
    @State private var showSettings        = false
    @State private var showNotifications   = false
    @State private var showEditProfile     = false
    @State private var showPaymentMethods  = false
    @State private var showLegalPage: LegalPageView.LegalPage? = nil
    @State private var profileImage: Image?
    @State private var showPhotoPicker     = false
    @State private var showExportShare     = false
    @State private var exportURL: URL?
    @State private var impact = Impact()
    @State private var photoFailed = false

    private var displayName: String {
        viewModel.user?.name ?? appState.currentUser?.name ?? "User"
    }
    private var displayEmail: String {
        viewModel.user?.email ?? appState.currentUser?.email ?? ""
    }
    private var accountType: User.AccountType? {
        viewModel.user?.accountType ?? appState.currentUser?.accountType
    }

    var body: some View {
        VStack(spacing: 0) {
            OliveHeader(title: "Profile", caption: "Your impact so far") {
                OliveIconButton(icon: "gearshape", label: "Settings") { showSettings = true }
            }

            ScrollView(showsIndicators: false) {
                mainContent
                    .padding(.bottom, 110)
            }
        }
        .oliveScreen()
        .task {
            await viewModel.loadProfile()
            impact = Impact.total(await Impact.customerRows())
        }
        .alert("Photo Not Saved", isPresented: $photoFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Check your connection and try again.")
        }
        .sheet(isPresented: $showEditProfile) { EditProfileView() }
        .sheet(isPresented: $showNotifications) { NotificationsView() }
        .sheet(isPresented: $showSettings) { SettingsView() }
        .sheet(isPresented: $showPaymentMethods) { PaymentMethodsView().environmentObject(appState) }
        .sheet(item: $showLegalPage) { page in
            NavigationView { LegalPageView(page: page) }
        }
        .sheet(isPresented: $showExportShare, onDismiss: { exportURL = nil }) {
            if let url = exportURL {
                ShareSheet(items: [url])
            }
        }
        .sheet(isPresented: $showPhotoPicker) {
            PHPickerBridge { images in
                guard let ui = images.first,
                      let jpegData = ui.jpegData(compressionQuality: 0.8) else { return }
                profileImage = Image(uiImage: ui)
                appState.profileImageData = jpegData
                Task {
                    do { _ = try await ImageStore.saveAvatar(jpegData) }
                    catch { photoFailed = true }
                }
            }
        }
    }

    private var mainContent: some View {
        VStack(spacing: 0) {
            identityCard

            if accountType != nil {
                OliveSectionTitle("Impact")
                HStack(spacing: 12) {
                    OliveStat(value: "\(impact.meals)", label: "meals saved")
                    OliveStat(value: String(format: "%.0f kg", impact.co2), label: "CO₂ avoided (est.)")
                    OliveStat(value: String(format: "$%.0f", impact.saved), label: "money saved")
                }
                .padding(16)
                .oliveCard()
                .padding(.horizontal, 20)

                ShareLink(item: "I've rescued \(impact.meals) meals from going to waste with Olive! Join me.") {
                    Label("Share your impact", systemImage: "square.and.arrow.up")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Theme.Colors.primaryLight)
                        .frame(minHeight: 44)
                }
                .padding(.top, 8)
            }

            menuCard("Account", [
                ("person", "Edit Profile", { showEditProfile = true }),
                ("bell", "Notifications", { showNotifications = true }),
                ("creditcard", "Payment Methods", { showPaymentMethods = true }),
                ("gearshape", "Settings", { showSettings = true })
            ])

            // §1.5: Easy contact method required. §1.2: report mechanism. §4.5.4: notification opt-out.
            menuCard("Help & Support", [
                ("envelope", "Contact Support", { email("Olive%20Support") }),
                ("exclamationmark.bubble", "Report a Problem", { email("Olive%20Problem%20Report") }),
                ("questionmark.circle", "FAQs", { showLegalPage = .faq }),
                ("bell.badge", "Notification Preferences", { showNotifications = true })
            ])

            menuCard("About", [
                ("person.3", "Community Guidelines", { showLegalPage = .communityGuidelines }),
                ("doc.text", "Terms of Service", { showLegalPage = .termsOfService }),
                ("lock.shield", "Privacy Policy", { showLegalPage = .privacyPolicy }),
                ("person.badge.shield.checkmark", "Food Safety Policy", { showLegalPage = .foodSafetyPolicy }),
                ("arrow.down.doc", "Export My Data", { exportData() })
            ])

            OliveRow(icon: "rectangle.portrait.and.arrow.right", label: "Sign Out", destructive: true) {
                appState.signOut()
            }
            .oliveCard()
            .padding(.horizontal, 20)
            .padding(.top, 32)
        }
    }

    private var identityCard: some View {
        HStack(spacing: 16) {
            Button {
                hapticFeedback(.light)
                showPhotoPicker = true
            } label: {
                ZStack {
                    Circle().fill(Theme.Colors.sand).frame(width: 64, height: 64)
                if let profileImage {
                    profileImage.resizable().scaledToFill()
                        .clipShape(Circle()).frame(width: 64, height: 64)
                } else if let urlStr = viewModel.user?.profileImageURL ?? appState.currentUser?.profileImageURL,
                          let url = URL(string: urlStr) {
                    AsyncImage(url: url) { phase in
                        if let img = phase.image {
                            img.resizable().scaledToFill()
                                .clipShape(Circle()).frame(width: 64, height: 64)
                        } else {
                            Text(displayName.prefix(1).uppercased())
                                .font(Theme.display(28, .semibold))
                                .foregroundColor(Theme.Colors.label)
                                .frame(width: 64, height: 64)
                        }
                    }
                    .clipShape(Circle()).frame(width: 64, height: 64)
                } else {
                    Text(displayName.prefix(1).uppercased())
                        .font(Theme.display(28, .semibold))
                        .foregroundColor(Theme.Colors.label)
                        .frame(width: 64, height: 64)
                }
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Change profile photo")

            VStack(alignment: .leading, spacing: 2) {
                Text(displayName)
                    .font(Theme.display(22, .semibold))
                    .foregroundColor(Theme.Colors.label)
                Text(displayEmail)
                    .font(.system(size: 15))
                    .foregroundColor(Theme.Colors.secondaryLabel)
                    .lineLimit(1)
                if let type = accountType {
                    Text(type.displayName)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Theme.Colors.primaryLight)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .oliveCard()
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    private func menuCard(_ title: String, _ rows: [(icon: String, label: String, action: () -> Void)]) -> some View {
        VStack(spacing: 0) {
            OliveSectionTitle(title)
            VStack(spacing: 0) {
                ForEach(rows.indices, id: \.self) { index in
                    if index > 0 { OliveDivider() }
                    OliveRow(icon: rows[index].icon, label: rows[index].label, action: rows[index].action)
                }
            }
            .oliveCard()
            .padding(.horizontal, 20)
        }
    }

    private func email(_ subject: String) {
        if let url = URL(string: "mailto:replateog@gmail.com?subject=\(subject)") {
            UIApplication.shared.open(url)
        }
    }

    private func exportData() {
        Task {
            let csv = await DataExport.csv(for: viewModel.user ?? appState.currentUser)
            let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("olive_data_export.csv")
            try? csv.write(to: tmp, atomically: true, encoding: .utf8)
            exportURL = tmp
            showExportShare = true
            hapticFeedback(.success)
        }
    }
}

/// Everything Olive holds about the signed-in customer that they can act on.
enum DataExport {
    static func csv(for user: User?) async -> String {
        var csv = "Olive Data Export\nGenerated,\(ISO8601DateFormatter().string(from: Date()))\n\n"
        csv += "ACCOUNT\nName,\(quoted(user?.name ?? ""))\nEmail,\(quoted(user?.email ?? ""))\n"
        csv += "Phone,\(quoted(user?.phoneNumber ?? ""))\nAccount Type,\(user?.accountType.displayName ?? "")\n\n"
        csv += "COMPLETED ORDERS\nDate,Quantity,Total\n"
        for row in await Impact.customerRows() {
            csv += "\(ISO8601DateFormatter().string(from: row.createdAt)),\(row.quantity),\(String(format: "%.2f", row.totalAmount))\n"
        }
        return csv
    }

    private static func quoted(_ text: String) -> String {
        "\"" + text.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}

// MARK: - Share Sheet
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
// MARK: - Edit Profile View
struct EditProfileView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var viewModel = ProfileViewModel()
    @State private var name          = ""
    @State private var email         = ""
    @State private var rawPhone      = ""   // raw digits only
    @State private var isLoading     = false
    @State private var profileImage: Image?
    @State private var newPhoto: UIImage?
    @State private var showPhotoPicker = false
    @State private var saveError: String?

    /// Auto-formats raw digits to (xxx) xxx-xxxx
    private var formattedPhone: String {
        let d = rawPhone.filter { $0.isNumber }
        var r = ""
        for (i, ch) in d.prefix(10).enumerated() {
            switch i {
            case 0: r = "(\(ch)"
            case 1, 2: r += String(ch)
            case 3: r += ") \(ch)"
            case 4, 5: r += String(ch)
            case 6: r += "-\(ch)"
            default: r += String(ch)
            }
        }
        return r
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: Theme.Spacing.lg) {
                    VStack(spacing: Theme.Spacing.sm) {
                        ZStack(alignment: .bottomTrailing) {
                            Circle()
                                .fill(Theme.Colors.primary)
                                .frame(width: 100, height: 100)
                                .overlay(
                                    Group {
                                        if let profileImage {
                                            profileImage.resizable().scaledToFill()
                                                .clipShape(Circle())
                                        } else {
                                            Text(name.prefix(1).uppercased())
                                                .font(.system(size: 40, weight: .bold))
                                                .foregroundColor(.white)
                                        }
                                    }
                                )
                            Image(systemName: "camera.fill")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 30, height: 30)
                                .background(Theme.Colors.primary)
                                .clipShape(Circle())
                                .offset(x: 4, y: 4)
                        }
                        .onTapGesture {
                            hapticFeedback(.light)
                            showPhotoPicker = true
                        }
                        Text("Change Photo")
                            .font(Theme.Typography.subheadline)
                            .foregroundColor(Theme.Colors.primary)
                    }
                    .padding(.vertical, Theme.Spacing.lg)

                    // Form
                    VStack(spacing: Theme.Spacing.md) {
                        CustomTextField(placeholder: "Name", text: $name, icon: "person")

                        // The sign-in address can't be changed here
                        HStack(spacing: 14) {
                            Image(systemName: "envelope")
                                .foregroundColor(Theme.Colors.secondaryLabel)
                                .frame(width: 20)
                            Text(email)
                                .foregroundColor(Theme.Colors.secondaryLabel)
                            Spacer()
                        }
                        .padding(Theme.Spacing.md)
                        .background(Theme.Colors.secondaryBackground)
                        .cornerRadius(Theme.CornerRadius.md)

                        // Auto-formatted phone field
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 14) {
                                Image(systemName: "phone")
                                    .foregroundColor(Theme.Colors.primary)
                                    .frame(width: 20)
                                TextField("Phone Number (Optional)", text: $rawPhone)
                                    .keyboardType(.numberPad)
                                    .onChange(of: rawPhone) { _, v in
                                        let digits = v.filter { $0.isNumber }
                                        rawPhone = String(digits.prefix(10))
                                    }
                                if !formattedPhone.isEmpty {
                                    Text(formattedPhone)
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundColor(Theme.Colors.secondaryLabel)
                                }
                            }
                            .padding(Theme.Spacing.md)
                            .background(Theme.Colors.secondaryBackground)
                            .cornerRadius(Theme.CornerRadius.md)
                        }
                    }

                    if let saveError {
                        Text(saveError)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(Theme.Colors.error)
                    }

                    PrimaryButton("Save Changes", isLoading: isLoading) {
                        Task { await save() }
                    }
                    .padding(.top, Theme.Spacing.md)
                }
                .padding(Theme.Spacing.lg)
            }
            .background(Theme.Colors.background)
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") { dismiss() }
                }
            }
            .task {
                await viewModel.loadProfile()
                name = viewModel.user?.name ?? ""
                email = viewModel.user?.email ?? ""
                // Strip non-digit characters from saved phone
                rawPhone = (viewModel.user?.phoneNumber ?? "").filter { $0.isNumber }
            }
            .sheet(isPresented: $showPhotoPicker) {
                PHPickerBridge { images in
                    if let ui = images.first {
                        newPhoto = ui
                        profileImage = Image(uiImage: ui)
                    }
                }
            }
        }
    }

    func save() async {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else {
            saveError = "Enter your name."
            return
        }
        isLoading = true
        defer { isLoading = false }
        do {
            try await RePlateAuthService.shared.updateProfile(
                name: name, phoneNumber: formattedPhone.isEmpty ? nil : formattedPhone)
            if let jpeg = newPhoto?.jpegData(compressionQuality: 0.8) {
                _ = try await ImageStore.saveAvatar(jpeg)
            }
            dismiss()
        } catch {
            saveError = error.localizedDescription
        }
    }
}

// MARK: - Settings View
struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    @AppStorage("notify.enabled")   private var notificationsEnabled = true
    @AppStorage("notify.push")      private var pushNotificationsEnabled = true
    @AppStorage("notify.email")     private var emailNotificationsEnabled = true
    @AppStorage("notify.nearby")    private var newListingsNotifications = true
    @AppStorage("notify.orders")    private var orderUpdatesNotifications = true
    @AppStorage("notify.milestones") private var impactMilestonesNotifications = true
    @State private var exportData = ""
    @State private var deleteError: String?
    @State private var showDeleteAccountConfirmation = false
    @State private var showLegalPage: LegalPageView.LegalPage? = nil
    @State private var showExportShare = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: Theme.Spacing.xl) {
                    appearanceSection
                    Divider()
                    notificationsSection
                    Divider()
                    privacySection
                    Divider()
                    dangerZoneSection
                }
                .padding(Theme.Spacing.lg)
            }
            .background(Theme.Colors.background)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(item: $showLegalPage) { page in
                NavigationView { LegalPageView(page: page) }
            }
            .task { exportData = await DataExport.csv(for: appState.currentUser) }
            .alert("Not Deleted", isPresented: Binding(get: { deleteError != nil },
                                                       set: { if !$0 { deleteError = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(deleteError ?? "")
            }
            .alert("Delete Account", isPresented: $showDeleteAccountConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    Task { await deleteAccount() }
                }
            } message: {
                Text("Are you sure you want to delete your account? This action cannot be undone.")
            }
        }
    }

    private var appearanceSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            Text("Appearance")
                .font(Theme.Typography.headline)
                .foregroundColor(Theme.Colors.label)

            VStack(spacing: Theme.Spacing.sm) {
                ForEach(AppState.ColorSchemePreference.allCases, id: \.self) { preference in
                    Button {
                        appState.saveColorSchemePreference(preference)
                        hapticFeedback()
                    } label: {
                        HStack {
                            Text(preference.rawValue)
                                .font(Theme.Typography.body)
                                .foregroundColor(Theme.Colors.label)
                            Spacer()
                            if appState.colorScheme == preference {
                                Image(systemName: "checkmark")
                                    .foregroundColor(Theme.Colors.primary)
                            }
                        }
                        .padding(Theme.Spacing.md)
                        .background(Theme.Colors.secondaryBackground)
                        .cornerRadius(Theme.CornerRadius.md)
                    }
                }
            }
        }
    }

    private var notificationsSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            Text("Notifications")
                .font(Theme.Typography.headline)
                .foregroundColor(Theme.Colors.label)

            VStack(spacing: 0) {
                Toggle("Enable Notifications", isOn: $notificationsEnabled)
                    .padding(Theme.Spacing.md)

                if notificationsEnabled {
                    Divider()
                    Toggle("Push Notifications", isOn: $pushNotificationsEnabled)
                        .padding(Theme.Spacing.md)
                    Divider()
                    Toggle("Email Notifications", isOn: $emailNotificationsEnabled)
                        .padding(Theme.Spacing.md)
                    Divider()
                    Toggle("New Listings", isOn: $newListingsNotifications)
                        .padding(Theme.Spacing.md)
                    Divider()
                    Toggle("Order Updates", isOn: $orderUpdatesNotifications)
                        .padding(Theme.Spacing.md)
                    Divider()
                    Toggle("Impact Milestones", isOn: $impactMilestonesNotifications)
                        .padding(Theme.Spacing.md)
                }
            }
            .background(Theme.Colors.secondaryBackground)
            .cornerRadius(Theme.CornerRadius.xl)

            Text("Olive doesn't send alerts yet. Your choices are saved on this phone for when it does.")
                .font(.system(size: 13))
                .foregroundColor(Theme.Colors.secondaryLabel)
        }
    }

    private var privacySection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            Text("Privacy & Data")
                .font(Theme.Typography.headline)
                .foregroundColor(Theme.Colors.label)

            VStack(spacing: 0) {
                Button {
                    showLegalPage = .termsOfService
                } label: {
                    HStack {
                        Text("Terms of Service")
                            .font(Theme.Typography.body)
                            .foregroundColor(Theme.Colors.label)
                        Spacer()
                        Image(systemName: "arrow.up.right.square")
                            .foregroundColor(Theme.Colors.tertiaryLabel)
                    }
                    .padding(Theme.Spacing.md)
                }

                Divider()

                Button {
                    showLegalPage = .privacyPolicy
                } label: {
                    HStack {
                        Text("Privacy Policy")
                            .font(Theme.Typography.body)
                            .foregroundColor(Theme.Colors.label)
                        Spacer()
                        Image(systemName: "arrow.up.right.square")
                            .foregroundColor(Theme.Colors.tertiaryLabel)
                    }
                    .padding(Theme.Spacing.md)
                }

                Divider()

                ShareLink(item: exportData, subject: Text("My Olive Data"), message: Text("Exported account data from Olive")) {
                    HStack {
                        Text("Export My Data")
                            .font(Theme.Typography.body)
                            .foregroundColor(Theme.Colors.label)
                        Spacer()
                        Image(systemName: "arrow.down.doc")
                            .foregroundColor(Theme.Colors.tertiaryLabel)
                    }
                    .padding(Theme.Spacing.md)
                }
            }
            .background(Theme.Colors.secondaryBackground)
            .cornerRadius(Theme.CornerRadius.xl)
        }
    }

    private var dangerZoneSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            Text("Danger Zone")
                .font(Theme.Typography.headline)
                .foregroundColor(.red)

            Button {
                showDeleteAccountConfirmation = true
            } label: {
                HStack {
                    Image(systemName: "trash")
                    Text("Delete Account")
                        .font(Theme.Typography.body)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(Theme.Spacing.md)
                .background(Color.red)
                .cornerRadius(Theme.CornerRadius.xl)
            }
        }
    }

    func deleteAccount() async {
        let auth = RePlateAuthService.shared
        if await auth.deleteAccount() {
            dismiss()
        } else {
            deleteError = auth.errorMessage
        }
    }
}
