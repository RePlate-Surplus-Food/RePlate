import SwiftUI

// MARK: - WelcomeView
struct WelcomeView: View {
    @State private var currentPage = 0
    @State private var showAccountType = false
    @State private var showLoginPicker = false
    @State private var loginAccountType: AccountType = .customer
    @State private var navigateToLogin = false

    private let pages: [OBPage] = [
        OBPage(
            badge: "50-80% off", badgeIcon: "tag.fill",
            title: "Rescue Surplus Food",
            subtitle: "Restaurants post daily leftovers at a fraction of the original price.",
            highlights: [
                ("bag.fill",   "Same-day pickup"),
                ("sparkles",   "Fresh & verified"),
                ("percent",    "Up to 80% savings"),
            ]
        ),
        OBPage(
            badge: "1M+ meals rescued", badgeIcon: "globe.americas.fill",
            title: "Every Meal Counts",
            subtitle: "Join thousands reducing food waste and carbon emissions, one meal at a time.",
            highlights: [
                ("scalemass.fill", "2.3M lbs food saved"),
                ("cloud.fill",     "3.2M kg CO₂ prevented"),
                ("person.3.fill",  "40K+ happy customers"),
            ]
        ),
        OBPage(
            badge: "Community", badgeIcon: "heart.fill",
            title: "Be Part of the Change",
            subtitle: "A growing community of food-lovers and local restaurants making a real difference.",
            highlights: [
                ("building.2.fill",    "500+ partner restaurants"),
                ("star.fill",          "4.8 avg rating"),
                ("arrow.2.circlepath", "Zero food wasted"),
            ]
        ),
    ]

    var body: some View {
        ZStack {
            OBBlob().ignoresSafeArea()

            TabView(selection: $currentPage) {
                ForEach(Array(pages.enumerated()), id: \.offset) { idx, page in
                    OBPageContent(
                        page: page,
                        isLast: idx == pages.count - 1,
                        pageCount: pages.count,
                        currentPage: idx,
                        onSkip:       { withAnimation(.easeInOut(duration: 0.3)) { currentPage = pages.count - 1 } },
                        onNext:       { withAnimation(.easeInOut(duration: 0.3)) { currentPage += 1 } },
                        onGetStarted: { showAccountType = true },
                        onLogin:      { showLoginPicker = true }
                    )
                    .tag(idx)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.easeInOut(duration: 0.3), value: currentPage)
            .ignoresSafeArea()
        }
        .ignoresSafeArea()
        .fullScreenCover(isPresented: $showAccountType) { AccountTypeView() }
        .fullScreenCover(isPresented: $navigateToLogin) { LoginView(accountType: $loginAccountType) }
        .confirmationDialog("Sign in as…", isPresented: $showLoginPicker, titleVisibility: .visible) {
            Button("Customer")   { loginAccountType = .customer;   navigateToLogin = true }
            Button("Restaurant") { loginAccountType = .restaurant; navigateToLogin = true }
            Button("Cancel", role: .cancel) {}
        }
    }
}

// MARK: - Single onboarding page (self-contained, all content + CTA)
private struct OBPageContent: View {
    let page: OBPage
    let isLast: Bool
    let pageCount: Int
    let currentPage: Int
    let onSkip: () -> Void
    let onNext: () -> Void
    let onGetStarted: () -> Void
    let onLogin: () -> Void

    private var safeTop: CGFloat {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.windows.first?.safeAreaInsets.top ?? 59
    }
    private var safeBottom: CGFloat {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.windows.first?.safeAreaInsets.bottom ?? 34
    }

    var body: some View {
        VStack(spacing: 0) {
            // Skip bar
            HStack {
                Spacer()
                if !isLast {
                    Button("Skip", action: { Haptics.impact(.light); onSkip() })
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(.secondary)
                        .padding(.trailing, 24)
                }
            }
            .frame(height: 44)
            .padding(.top, safeTop + 8)

                Spacer(minLength: 16)

                // Hero content
                VStack(spacing: 14) {
                    ZStack(alignment: .topTrailing) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(
                                    colors: [Color(hex: "118b50"), Color(hex: "5db996")],
                                    startPoint: .topLeading, endPoint: .bottomTrailing
                                ))
                                .frame(width: 90, height: 90)
                                .shadow(color: Color(hex: "118b50").opacity(0.3), radius: 14, y: 5)
                            Image("RePlateLogo")
                                .resizable().scaledToFit()
                                .frame(width: 70, height: 70)
                                .offset(x: -3, y: -4)
                        }
                        .overlay(Circle().stroke(Color.rAccent, lineWidth: 2))

                        HStack(spacing: 3) {
                            Image(systemName: page.badgeIcon).font(.system(size: 7, weight: .bold))
                            Text(page.badge).font(.system(size: 8, weight: .black, design: .rounded))
                        }
                        .foregroundColor(.rPrimaryStart)
                        .padding(.horizontal, 7).padding(.vertical, 4)
                        .background(Color.rAccent)
                        .clipShape(Capsule())
                        .offset(x: 8, y: -4)
                    }

                    VStack(spacing: 6) {
                        Text(page.title)
                            .font(.system(size: 22, weight: .heavy, design: .rounded))
                            .foregroundColor(Color(.label))
                            .multilineTextAlignment(.center)
                        Text(page.subtitle)
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .lineSpacing(1)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, 28)

                    VStack(spacing: 8) {
                        ForEach(Array(page.highlights.enumerated()), id: \.offset) { _, h in
                            HStack(spacing: 10) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color.rPrimaryStart.opacity(0.13))
                                        .frame(width: 32, height: 32)
                                    Image(systemName: h.icon)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(.rPrimaryStart)
                                }
                                Text(h.label)
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundColor(Color(.label))
                                Spacer()
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(Color.rPrimaryStart.opacity(0.7))
                            }
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color(.systemBackground).opacity(0.85))
                                    .shadow(color: Color.black.opacity(0.04), radius: 4, y: 2)
                            )
                        }
                    }
                    .padding(.horizontal, 20)
                }

                Spacer(minLength: 16)

                // CTA — fixed 2-button layout on all pages (Log In hidden on pages 1-2)
                VStack(spacing: 0) {
                    HStack(spacing: 8) {
                        ForEach(0..<pageCount, id: \.self) { i in
                            Capsule()
                                .fill(i == currentPage ? Color.rPrimaryStart : Color(.systemGray4))
                                .frame(width: i == currentPage ? 24 : 8, height: 8)
                                .animation(.spring(response: 0.3, dampingFraction: 0.8), value: currentPage)
                        }
                    }
                    .padding(.bottom, 16)

                    // Primary button — crossfade between Next and Get Started
                    ZStack {
                        Button(action: { Haptics.impact(.light); onNext() }) {
                            HStack(spacing: 8) {
                                Text("Next").font(.system(size: 17, weight: .bold, design: .rounded))
                                Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold))
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity).frame(height: 56)
                            .background(LinearGradient.rPrimary)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .shadow(color: Color.rPrimaryStart.opacity(0.3), radius: 10, y: 4)
                        }
                        .opacity(isLast ? 0 : 1)
                        .allowsHitTesting(!isLast)

                        Button(action: { Haptics.impact(.medium); onGetStarted() }) {
                            Text("Get Started")
                                .font(.system(size: 17, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity).frame(height: 56)
                                .background(LinearGradient.rPrimary)
                                .clipShape(RoundedRectangle(cornerRadius: 20))
                                .shadow(color: Color.rPrimaryStart.opacity(0.3), radius: 10, y: 4)
                        }
                        .opacity(isLast ? 1 : 0)
                        .allowsHitTesting(isLast)
                    }
                    .frame(height: 56)
                    .animation(.easeInOut(duration: 0.25), value: isLast)

                    // Log In — always laid out (space reserved), invisible on pages 1-2
                    Button(action: { Haptics.impact(.light); onLogin() }) {
                        Text("Log In")
                            .font(.system(size: 17, weight: .semibold, design: .rounded))
                            .foregroundColor(.rPrimaryStart)
                            .frame(maxWidth: .infinity).frame(height: 56)
                            .background(Color(.systemGray6))
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color(.systemGray5), lineWidth: 1))
                    }
                    .opacity(isLast ? 1 : 0)
                    .allowsHitTesting(isLast)
                    .padding(.top, 12)
                    .animation(.easeInOut(duration: 0.25), value: isLast)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, safeBottom + 16)

            // Prevents the TabView's internal UIScrollView from scrolling vertically on iOS 26
            VerticalScrollLock().frame(width: 1, height: 1).opacity(0).allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Locks vertical scroll in the nearest UIScrollView ancestor (iOS 26 TabView workaround)
private struct VerticalScrollLock: UIViewRepresentable {
    func makeUIView(context: Context) -> _View { _View() }
    func updateUIView(_ uiView: _View, context: Context) {}

    class _View: UIView {
        private var scrollObs: NSKeyValueObservation?

        override func didMoveToSuperview() {
            super.didMoveToSuperview()
            DispatchQueue.main.async { [weak self] in self?.attach() }
        }

        private func attach() {
            var v: UIView? = superview
            while let cur = v {
                if let sv = cur as? UIScrollView, sv.contentSize.height > sv.bounds.height + 1 {
                    scrollObs = sv.observe(\.contentOffset) { scrollView, _ in
                        guard scrollView.contentOffset.y != 0 else { return }
                        DispatchQueue.main.async { [weak scrollView] in
                            guard let scrollView, scrollView.contentOffset.y != 0 else { return }
                            scrollView.contentOffset = CGPoint(x: scrollView.contentOffset.x, y: 0)
                        }
                    }
                    return
                }
                v = cur.superview
            }
        }
    }
}

// MARK: - Blob background
private struct OBBlob: View {
    @State private var animate = false

    var body: some View {
        ZStack {
            Color(.systemBackground)
            LinearGradient(
                colors: [Color.rPrimaryStart.opacity(0.10), Color.rPrimaryEnd.opacity(0.05), Color.clear],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            Circle().fill(Color.rPrimaryStart.opacity(0.4)).frame(width: 320).blur(radius: 70)
                .offset(x: animate ? -100 : -60, y: animate ? -240 : -180)
                .animation(.easeInOut(duration: 9).repeatForever(autoreverses: true), value: animate)
            Circle().fill(Color.rPrimaryEnd.opacity(0.45)).frame(width: 300).blur(radius: 65)
                .offset(x: animate ? 150 : 100, y: animate ? 360 : 290)
                .animation(.easeInOut(duration: 11).repeatForever(autoreverses: true), value: animate)
            Circle().fill(Color.rAccent.opacity(0.5)).frame(width: 260).blur(radius: 60)
                .offset(x: animate ? -130 : -80, y: animate ? 280 : 340)
                .animation(.easeInOut(duration: 8).repeatForever(autoreverses: true).delay(1), value: animate)
        }
        .onAppear { animate = true }
    }
}

// MARK: - Data
private struct OBPage {
    let badge: String
    let badgeIcon: String
    let title: String
    let subtitle: String
    let highlights: [(icon: String, label: String)]
}

// MARK: - Account Type Selection
struct AccountTypeView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showSignUp = false
    @State private var signUpAccountType: AccountType = .customer
    @State private var showLoginPicker = false
    @State private var loginAccountType: AccountType = .customer
    @State private var showLogin = false

    var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()

            // Green glow decoration
            Circle()
                .fill(Color.rPrimaryStart.opacity(0.12))
                .frame(width: 300, height: 300)
                .blur(radius: 70)
                .offset(x: -80, y: -180)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        Button { dismiss() } label: {
                            ZStack {
                                Circle()
                                    .fill(Color(.systemGray6))
                                    .frame(width: 42, height: 42)
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.top, 16)
                        .padding(.bottom, 28)

                        Text("Join the Movement")
                            .font(.system(size: 30, weight: .heavy, design: .rounded))
                            .foregroundColor(.primary)

                        Text("Choose your role in reducing food waste.")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.secondary)
                            .padding(.top, 6)
                            .padding(.bottom, 36)

                        accountTypeCard(icon: "building.2.fill", title: "Restaurant",
                                        description: "Post surplus food and track your impact.") {
                            Haptics.selection()
                            signUpAccountType = .restaurant
                            showSignUp = true
                        }
                        .padding(.bottom, 14)

                        accountTypeCard(icon: "fork.knife", title: "Customer",
                                        description: "Discover and claim fresh surplus meals.") {
                            Haptics.selection()
                            signUpAccountType = .customer
                            showSignUp = true
                        }

                        Text("You can always change this later in settings")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(Color(.tertiaryLabel))
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.top, 36)
                            .padding(.bottom, 16)
                    }
                    .padding(.horizontal, 24)
                }

                Button {
                    Haptics.selection()
                    showLoginPicker = true
                } label: {
                    Text("Already have an account?  ")
                        .foregroundColor(.secondary)
                    + Text("Log In").foregroundColor(Color.rPrimaryStart)
                }
                .font(.system(size: 15, weight: .semibold))
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.vertical, 20)
                .padding(.bottom, 10)
            }
        }
        .fullScreenCover(isPresented: $showSignUp) { SignUpView(accountType: signUpAccountType) }
        .fullScreenCover(isPresented: $showLogin)  { LoginView(accountType: $loginAccountType) }
        .confirmationDialog("Sign in as…", isPresented: $showLoginPicker, titleVisibility: .visible) {
            Button("Customer")   { loginAccountType = .customer;   showLogin = true }
            Button("Restaurant") { loginAccountType = .restaurant; showLogin = true }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func accountTypeCard(icon: String, title: String, description: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.rOlive)
                    Image(systemName: icon)
                        .font(.system(size: 26, weight: .medium))
                        .foregroundColor(.white)
                }
                .frame(width: 64, height: 64)

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                    Text(description)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(Color(.tertiaryLabel))
            }
            .frame(maxWidth: .infinity)
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 24).fill(Color(.secondarySystemBackground)))
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.rOlive.opacity(0.18), lineWidth: 1))
            .shadow(color: Color.black.opacity(0.06), radius: 12, y: 4)
            .contentShape(RoundedRectangle(cornerRadius: 24))
        }
        .buttonStyle(ATSpringyButtonStyle())
    }
}

private struct ATSpringyButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
