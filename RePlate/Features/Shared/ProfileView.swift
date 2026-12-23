import SwiftUI
import PhotosUI

struct ProfileView: View {
    @StateObject private var auth = AuthService.shared
    @State private var showSettings = false
    @State private var showNotifications = false
    @State private var showEditProfile = false
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var profileImage: Image?
    @State private var showExportShare = false
    @State private var exportURL: URL?

    private var displayName: String  { auth.currentUser?.name ?? "User" }
    private var displayEmail: String { auth.currentUser?.email ?? "" }
    private var accountType: AccountType? { auth.currentUser?.accountType }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                profileHeader
                mainContent
            }
            .padding(.bottom, 100)
        }
        .ignoresSafeArea(edges: .top)
        .background(
            LinearGradient(
                colors: [Color.rOlive.opacity(0.10), Color.rOlive.opacity(0.04), Color(.systemBackground)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        )
        .navigationBarHidden(true)
        .sheet(isPresented: $showSettings)     { SettingsView() }
        .sheet(isPresented: $showNotifications) { NotificationsView() }
        .sheet(isPresented: $showEditProfile)   { EditProfileSheet(displayName: displayName, displayEmail: displayEmail) }
        .sheet(isPresented: $showExportShare, onDismiss: { exportURL = nil }) {
            if let url = exportURL { ShareSheet(items: [url]) }
        }
        .onChange(of: selectedPhoto) {
            Task {
                if let data = try? await selectedPhoto?.loadTransferable(type: Data.self),
                   let ui = UIImage(data: data) {
                    profileImage = Image(uiImage: ui)
                }
            }
        }
    }

    // MARK: - Gradient Header
    private var profileHeader: some View {
        VStack(spacing: 0) {
            // Top bar
            HStack(alignment: .center) {
                Text("My Profile")
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                Spacer()
                Button { Haptics.impact(.light); showSettings = true } label: {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.white.opacity(0.2))
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.3), lineWidth: 1))
                            .frame(width: 48, height: 48)
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 20))
                            .foregroundColor(.white)
                    }
                }
            }
            .padding(.top, 60)
            .padding(.bottom, 28)

            // Avatar
            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                ZStack(alignment: .bottomTrailing) {
                    Circle()
                        .fill(Color.white.opacity(0.2))
                        .frame(width: 96, height: 96)
                        .overlay(Circle().stroke(Color.white.opacity(0.4), lineWidth: 3))
                    if let profileImage {
                        profileImage.resizable().scaledToFill()
                            .clipShape(Circle()).frame(width: 96, height: 96)
                    } else {
                        Text(displayName.prefix(1).uppercased())
                            .font(.system(size: 42, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                            .frame(width: 96, height: 96)
                    }
                    Image(systemName: "camera.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 28, height: 28)
                        .background(Color.rOlive)
                        .clipShape(Circle())
                        .offset(x: 4, y: 4)
                }
            }

            Spacer().frame(height: 14)

            Text(displayName)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Text(displayEmail)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white.opacity(0.8))
                .padding(.top, 2)

            if let type = accountType {
                HStack(spacing: 6) {
                    Image(systemName: type == .customer ? "person.fill" : "storefront.fill")
                        .font(.system(size: 11, weight: .bold))
                    Text(type.rawValue.capitalized)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 14).padding(.vertical, 7)
                .background(Color.rMauve)
                .clipShape(Capsule())
                .padding(.top, 10)
            }

            Spacer().frame(height: 52)
        }
        .padding(.horizontal, 20)
        .background(Color.rOlive)
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 40, bottomTrailingRadius: 40))
    }

    // MARK: - Main Content
    private var mainContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            editProfileButton
                .padding(.horizontal, 20)
                .offset(y: -28)
                .padding(.bottom, 8)

            impactSection
                .padding(.top, 4)

            accountMenuSection
                .padding(.top, 28)

            helpSupportSection
                .padding(.top, 12)

            aboutSection
                .padding(.top, 12)

            signOutButton
                .padding(.top, 24)
                .padding(.horizontal, 20)
        }
    }

    // MARK: - Edit Profile Button
    private var editProfileButton: some View {
        Button { Haptics.impact(.medium); showEditProfile = true } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.rOlive)
                        .frame(width: 40, height: 40)
                    Image(systemName: "pencil")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                }
                Text("Edit Profile")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundColor(.rOlive)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.secondary)
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 26)
                    .fill(Color(.systemBackground))
                    .shadow(color: Color.black.opacity(0.06), radius: 18, y: 5)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Impact Section
    private var impactSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Your Impact")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(Color(.label))
                Spacer()
                HStack(spacing: 4) {
                    Image(systemName: "leaf.fill").font(.system(size: 11))
                    Text("Eco Hero").font(.system(size: 11, weight: .bold, design: .rounded))
                }
                .foregroundColor(.rOlive)
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(Color.rOlive.opacity(0.12))
                .clipShape(Capsule())
            }
            .padding(.horizontal, 20)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                ProfileStatCard(label: "Meals Saved",  value: "\(auth.currentUser?.mealsSaved ?? 0)",                         icon: "fork.knife",    accent: false)
                ProfileStatCard(label: "CO₂ Reduced",  value: "\(String(format: "%.1f", auth.currentUser?.co2Reduced ?? 0))kg", icon: "leaf.fill",     accent: true)
                ProfileStatCard(label: "Food Rescued",  value: "0 lbs",                                                          icon: "scalemass.fill", accent: false)
                ProfileStatCard(label: "Good Deeds",    value: "\(auth.currentUser?.mealsSaved ?? 0)",                          icon: "heart.fill",    accent: true)
            }
            .padding(.horizontal, 20)

            let shareText = "I've rescued \(auth.currentUser?.mealsSaved ?? 0) meals and saved \(String(format: "%.1f", auth.currentUser?.co2Reduced ?? 0)) kg of CO₂ with @RePlate!"
            ShareLink(item: shareText) {
                HStack(spacing: 10) {
                    Image(systemName: "square.and.arrow.up").font(.system(size: 16, weight: .bold))
                    Text("Share Your Impact").font(.system(size: 16, weight: .bold, design: .rounded))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.rOlive)
                .clipShape(RoundedRectangle(cornerRadius: 20))
            }
            .padding(.horizontal, 20)
        }
    }

    // MARK: - Account Menu
    private var accountMenuSection: some View {
        menuGroup(title: "Account") {
            ProfileMenuButton(icon: "person", title: "Edit Profile") { showEditProfile = true }
            Divider().padding(.leading, 60)
            ProfileMenuButton(icon: "bell", title: "Notifications") { showNotifications = true }
            Divider().padding(.leading, 60)
            ProfileMenuButton(icon: "creditcard", title: "Payment Methods") {}
            Divider().padding(.leading, 60)
            ProfileMenuButton(icon: "gearshape", title: "Settings") { showSettings = true }
        }
    }

    // MARK: - Help
    private var helpSupportSection: some View {
        menuGroup(title: "Help & Support") {
            ProfileMenuButton(icon: "envelope", title: "Contact Support") {
                if let url = URL(string: "mailto:support@replate.app?subject=RePlate%20Support") {
                    UIApplication.shared.open(url)
                }
            }
            Divider().padding(.leading, 60)
            ProfileMenuButton(icon: "exclamationmark.bubble", title: "Report a Problem") {
                if let url = URL(string: "mailto:support@replate.app?subject=RePlate%20Problem%20Report") {
                    UIApplication.shared.open(url)
                }
            }
            Divider().padding(.leading, 60)
            ProfileMenuButton(icon: "bell.badge", title: "Notification Preferences") { showNotifications = true }
        }
    }

    // MARK: - About
    private var aboutSection: some View {
        menuGroup(title: "About") {
            ProfileMenuButton(icon: "doc.text", title: "Terms of Service") {}
            Divider().padding(.leading, 60)
            ProfileMenuButton(icon: "lock.shield", title: "Privacy Policy") {}
            Divider().padding(.leading, 60)
            ProfileMenuButton(icon: "arrow.down.doc", title: "Export My Data") {
                let user = auth.currentUser
                var csv = "RePlate Data Export\nGenerated,\(Date().formatted(date: .abbreviated, time: .shortened))\n\n"
                csv += "Name,\(user?.name ?? "")\nEmail,\(user?.email ?? "")\n"
                let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("replate_data_export.csv")
                try? csv.write(to: tmp, atomically: true, encoding: .utf8)
                exportURL = tmp
                showExportShare = true
                Haptics.notification(.success)
            }
        }
    }

    private func menuGroup(title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(Color(.label))
                .padding(.horizontal, 20)
            VStack(spacing: 0) { content() }
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .shadow(color: Color.black.opacity(0.06), radius: 12, y: 4)
                .padding(.horizontal, 20)
        }
    }

    // MARK: - Sign Out
    private var signOutButton: some View {
        Button {
            Haptics.impact(.medium)
            auth.signOut()
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "rectangle.portrait.and.arrow.right")
                    .font(.system(size: 16, weight: .semibold))
                Text("Sign Out")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
            }
            .foregroundColor(.red)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color.red.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.red.opacity(0.25), lineWidth: 1.5))
        }
    }
}

// MARK: - Profile Stat Card
private struct ProfileStatCard: View {
    let label: String
    let value: String
    let icon: String
    let accent: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(accent ? Color.rMauve.opacity(0.5) : Color.rOlive.opacity(0.12))
                    .frame(width: 40, height: 40)
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(.rOlive)
            }
            Text(value)
                .font(.system(size: 22, weight: .black, design: .rounded))
                .foregroundColor(Color(.label))
            Text(label)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(.systemBackground))
                .shadow(color: Color.black.opacity(0.06), radius: 10, y: 4)
        )
    }
}

// MARK: - Menu Button
private struct ProfileMenuButton: View {
    let icon: String
    let title: String
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.impact(.light)
            action()
        } label: {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundColor(.rOlive)
                    .frame(width: 28)
                Text(title)
                    .font(.system(size: 17, weight: .regular))
                    .foregroundColor(Color(.label))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(16)
        }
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

// MARK: - Edit Profile Sheet (lightweight)
private struct EditProfileSheet: View {
    @StateObject private var auth = AuthService.shared
    @State private var name: String
    @State private var phone = ""
    @State private var isLoading = false
    @Environment(\.dismiss) var dismiss

    init(displayName: String, displayEmail: String) {
        _name = State(initialValue: displayName)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: RSpace.lg) {
                    RTextField(label: "Name", placeholder: "Your name", text: $name, icon: "person")
                    RTextField(label: "Phone (optional)", placeholder: "+1 555 000 0000", text: $phone, icon: "phone", keyboardType: .phonePad)
                    RPrimaryButton("Save Changes", isLoading: isLoading) {
                        Task {
                            isLoading = true
                            try? await auth.updateProfile(name: name, phone: phone.isEmpty ? nil : phone)
                            isLoading = false
                            dismiss()
                        }
                    }
                }
                .padding(RSpace.lg)
            }
            .background(Color.rBackground)
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.foregroundStyle(Color.rOlive)
                }
            }
        }
    }
}
