import SwiftUI

struct ImpactDashboardView: View {
    @StateObject private var auth = AuthService.shared
    @State private var stats = ImpactStats.community
    @State private var animateStats = false
    @State private var showShareSheet = false

    var body: some View {
        ScrollView {
            VStack(spacing: RSpace.lg) {
                // Hero banner
                heroBanner
                    .padding(.horizontal, RSpace.lg)

                // Personal impact
                personalSection
                    .padding(.horizontal, RSpace.lg)

                // Community stats
                communitySection
                    .padding(.horizontal, RSpace.lg)

                // Progress milestones
                milestonesSection
                    .padding(.horizontal, RSpace.lg)

                // Share card
                shareSection
                    .padding(.horizontal, RSpace.lg)
                    .padding(.bottom, 100)
            }
            .padding(.top, RSpace.sm)
        }
        .background(Color.rBackground)
        .navigationTitle("Impact")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showShareSheet = true }) {
                    Image(systemName: "square.and.arrow.up")
                        .foregroundStyle(Color.rOlive)
                }
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.8).delay(0.3)) {
                animateStats = true
            }
        }
        .sheet(isPresented: $showShareSheet) {
            ShareImpactView(user: auth.currentUser)
        }
    }

    // MARK: - Hero
    private var heroBanner: some View {
        ZStack(alignment: .bottomLeading) {
            Color.rOlive
            VStack(alignment: .leading, spacing: RSpace.xs) {
                Text("🌍").font(.system(size: 48))
                Text("Your\nEco Impact")
                    .font(RFont.largeTitle)
                    .foregroundColor(.white)
                Text("Every meal saved = less food waste, less CO₂")
                    .font(RFont.subheadline)
                    .foregroundColor(.white.opacity(0.8))
            }
            .padding(RSpace.lg)
        }
        .frame(height: 200)
        .clipShape(RoundedRectangle(cornerRadius: RRadius.xl))
        .rCardShadow()
    }

    // MARK: - Personal
    private var personalSection: some View {
        VStack(alignment: .leading, spacing: RSpace.sm) {
            SectionHeader(title: "Your Contribution")
            let user = auth.currentUser

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: RSpace.sm) {
                impactMetricCard(
                    icon: "fork.knife.circle.fill",
                    value: "\(user?.mealsSaved ?? 0)",
                    label: "Meals Saved",
                    color: .rOlive
                )
                impactMetricCard(
                    icon: "leaf.circle.fill",
                    value: String(format: "%.1fkg", user?.co2Reduced ?? 0),
                    label: "CO₂ Reduced",
                    color: .rSuccess
                )
                impactMetricCard(
                    icon: "trash.slash.circle.fill",
                    value: String(format: "%.0flb", Double(user?.mealsSaved ?? 0) * 1.5),
                    label: "Food Rescued",
                    color: .rWarning
                )
                impactMetricCard(
                    icon: "drop.circle.fill",
                    value: String(format: "%.0fL", Double(user?.mealsSaved ?? 0) * 18.0),
                    label: "Water Saved",
                    color: Color(hex: "#34AADC")
                )
            }
        }
    }

    private func impactMetricCard(icon: String, value: String, label: String, color: Color) -> some View {
        VStack(spacing: RSpace.xs) {
            Image(systemName: icon)
                .font(.system(size: 32))
                .foregroundColor(color)

            Text(animateStats ? value : "0")
                .font(RFont.title2)
                .foregroundColor(.rTextPrimary)
                .animation(.easeOut(duration: 1.0), value: animateStats)

            Text(label)
                .font(RFont.caption1)
                .foregroundColor(.rTextSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(RSpace.md)
        .background(color.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: RRadius.md))
        .overlay(
            RoundedRectangle(cornerRadius: RRadius.md)
                .stroke(color.opacity(0.2), lineWidth: 1)
        )
    }

    // MARK: - Community
    private var communitySection: some View {
        VStack(alignment: .leading, spacing: RSpace.sm) {
            SectionHeader(title: "Community Total")

            VStack(spacing: RSpace.sm) {
                communityRow(
                    icon: "fork.knife",
                    label: "Total Meals Saved",
                    value: stats.totalMealsSaved.formatted(),
                    color: .rOlive
                )
                communityRow(
                    icon: "leaf.fill",
                    label: "CO₂ Reduced",
                    value: "\(Int(stats.totalCO2Reduced / 1000))T",
                    color: .rSuccess
                )
                communityRow(
                    icon: "person.3.fill",
                    label: "Active Users",
                    value: stats.totalUsers.formatted(),
                    color: .rMauve.opacity(4)
                )
                communityRow(
                    icon: "storefront.fill",
                    label: "Partner Restaurants",
                    value: "\(stats.totalRestaurants)",
                    color: .rWarning
                )
            }
            .padding(RSpace.md)
            .background(Color.rCard)
            .clipShape(RoundedRectangle(cornerRadius: RRadius.lg))
            .rShadow()
        }
    }

    private func communityRow(icon: String, label: String, value: String, color: Color) -> some View {
        HStack(spacing: RSpace.sm) {
            Image(systemName: icon)
                .font(.body)
                .foregroundColor(color)
                .frame(width: 24)
            Text(label)
                .font(RFont.subheadline)
                .foregroundColor(.rTextPrimary)
            Spacer()
            Text(value)
                .font(RFont.headline)
                .foregroundStyle(Color.rOlive)
        }
        .padding(.vertical, 4)
    }

    // MARK: - Milestones
    private let milestones = [
        (icon: "🌱", title: "First Meal", target: 1, color: Color.rSuccess),
        (icon: "🥗", title: "10 Meals", target: 10, color: Color.rOlive),
        (icon: "🌿", title: "50 Meals", target: 50, color: Color.rOlive),
        (icon: "🌳", title: "100 Meals", target: 100, color: Color(hex: "#118b50")),
        (icon: "🏆", title: "500 Meals", target: 500, color: Color.rWarning)
    ]

    private var milestonesSection: some View {
        VStack(alignment: .leading, spacing: RSpace.sm) {
            SectionHeader(title: "Milestones")
            VStack(spacing: RSpace.xs) {
                ForEach(milestones, id: \.title) { milestone in
                    let saved = auth.currentUser?.mealsSaved ?? 0
                    let progress = min(Double(saved) / Double(milestone.target), 1.0)
                    let unlocked = saved >= milestone.target

                    HStack(spacing: RSpace.sm) {
                        Text(milestone.icon)
                            .font(.title2)
                            .opacity(unlocked ? 1 : 0.3)

                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(milestone.title)
                                    .font(RFont.subheadline)
                                    .foregroundColor(unlocked ? .rTextPrimary : .rTextSecondary)
                                Spacer()
                                if unlocked {
                                    Image(systemName: "checkmark.seal.fill")
                                        .foregroundColor(milestone.color)
                                } else {
                                    Text("\(saved)/\(milestone.target)")
                                        .font(RFont.caption1)
                                        .foregroundColor(.rTextSecondary)
                                }
                            }
                            // Use overlay instead of GeometryReader to avoid negative-geometry warnings
                            Capsule()
                                .fill(Color.rDivider)
                                .overlay(
                                    GeometryReader { geo in
                                        let w = max(geo.size.width, 0)
                                        Capsule()
                                            .fill(milestone.color)
                                            .frame(width: animateStats ? w * progress : 0)
                                            .animation(.easeOut(duration: 1.0).delay(0.3), value: animateStats)
                                    },
                                    alignment: .leading
                                )
                            .frame(height: 6)
                        }
                    }
                    .padding(.vertical, RSpace.xs)
                }
            }
            .padding(RSpace.md)
            .background(Color.rCard)
            .clipShape(RoundedRectangle(cornerRadius: RRadius.lg))
        }
    }

    // MARK: - Share
    private var shareSection: some View {
        VStack(spacing: RSpace.sm) {
            Text("Spread the word 🌱")
                .font(RFont.headline)
                .foregroundColor(.rTextPrimary)
            Text("Share your impact and inspire others to reduce food waste.")
                .font(RFont.subheadline)
                .foregroundColor(.rTextSecondary)
                .multilineTextAlignment(.center)

            RPrimaryButton("Share My Impact", icon: "square.and.arrow.up") {
                showShareSheet = true
            }
        }
        .padding(RSpace.lg)
        .background(LinearGradient(colors: [Color.rMauve.opacity(0.2), Color.rOlive.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: RRadius.lg))
    }
}

// MARK: - Share Impact
struct ShareImpactView: View {
    let user: RUser?
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: RSpace.lg) {
                // Social card
                socialCard
                    .padding(.horizontal, RSpace.lg)
                    .padding(.top, RSpace.xl)

                Spacer()

                RPrimaryButton("Share", icon: "square.and.arrow.up") {
                    let text = "I've saved \(user?.mealsSaved ?? 0) meals and reduced \(String(format: "%.1f", user?.co2Reduced ?? 0))kg of CO₂ using @RePlate! Join me in fighting food waste 🌱"
                    let av = UIActivityViewController(activityItems: [text], applicationActivities: nil)
                    UIApplication.shared.connectedScenes
                        .compactMap { $0 as? UIWindowScene }
                        .first?.windows.first?.rootViewController?
                        .present(av, animated: true)
                }
                .padding(.horizontal, RSpace.lg)
                .padding(.bottom, RSpace.xl)
            }
            .background(Color.rBackground.ignoresSafeArea())
            .navigationTitle("Share Impact")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
        }
    }

    private var socialCard: some View {
        ZStack {
            Color.rOlive
            VStack(spacing: RSpace.sm) {
                Text("🌍 My RePlate Impact")
                    .font(RFont.title2)
                    .foregroundColor(.white)
                HStack(spacing: RSpace.xl) {
                    VStack { Text("\(user?.mealsSaved ?? 0)").font(RFont.largeTitle).foregroundColor(.white)
                        Text("Meals Saved").font(RFont.caption1).foregroundColor(.white.opacity(0.8)) }
                    VStack { Text(String(format: "%.1f", user?.co2Reduced ?? 0)).font(RFont.largeTitle).foregroundColor(.white)
                        Text("kg CO₂").font(RFont.caption1).foregroundColor(.white.opacity(0.8)) }
                }
                Text("Join me at RePlate — fighting food waste, one meal at a time.")
                    .font(RFont.footnote).foregroundColor(.white.opacity(0.8)).multilineTextAlignment(.center)
            }
            .padding(RSpace.xl)
        }
        .clipShape(RoundedRectangle(cornerRadius: RRadius.xl))
        .rCardShadow()
    }
}
