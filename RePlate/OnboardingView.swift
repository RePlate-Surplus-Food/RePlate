//
//  OnboardingView.swift
//  RePlate
//
//  Created by Jyotika Sadani on 5/26/26.
//  Auth flow — RePlate 2.0:
//    • OnboardingView       → single opening screen (soft orbs)
//    • AuthenticationView   → "Join the Movement" card-picker
//    • SignInView           → labeled form + Sign in with Apple
//    • SignUpView           → customer account creation
//    • RestaurantSignUpView → dedicated 3-step restaurant wizard
//

import SwiftUI
import PhotosUI
import CoreLocation
import Supabase

// MARK: - Reusable App Logo Mark
struct RePlateIconView: View {
    var size: CGFloat = 80

    var body: some View {
        Image("OliveLogo")
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
    }
}

// MARK: - Onboarding View (single opening screen)
struct OnboardingView: View {
    @State private var showAuth = false
    @State private var showBrowse = false
    @State private var signInAfterBrowsing = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 4) {
                RePlateIconView(size: 52)
                    .accessibilityHidden(true)
                Text("Olive")
                    .font(Theme.display(28, .semibold))
                    .foregroundColor(Theme.Colors.label)
            }

            OliveBranch(whole: true)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.vertical, 12)

            Text("GOOD FOOD DESERVES A SECOND PLATE.")
                .font(Theme.display(44))
                .tracking(-0.5)
                .foregroundColor(Theme.Colors.label)
                .minimumScaleFactor(0.6)
                .accessibilityLabel("Good food deserves a second plate.")
                .accessibilityAddTraits(.isHeader)

            Text("Restaurants share today's surplus at a discount or for free. You pick it up nearby.")
                .font(.system(size: 17))
                .foregroundColor(Theme.Colors.secondaryLabel)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 16)
                .padding(.bottom, 32)

            OliveButton(title: "Get started") { showAuth = true }

            Button("Browse food first") { showBrowse = true }
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(Theme.Colors.primaryLight)
                .frame(maxWidth: .infinity, minHeight: 44)
                .padding(.top, 4)
        }
        .padding(20)
        .background(Theme.Colors.pageBackground.ignoresSafeArea())
        .fullScreenCover(isPresented: $showAuth) { AuthenticationView() }
        .fullScreenCover(isPresented: $showBrowse, onDismiss: {
            if signInAfterBrowsing { signInAfterBrowsing = false; showAuth = true }
        }) {
            GuestBrowseView { signInAfterBrowsing = true; showBrowse = false }
        }
    }
}

// MARK: - Authentication View  (Figma 2.0 — "Join the Movement")
struct AuthenticationView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    @State private var showSignIn           = false
    @State private var showRestaurantSignUp = false
    @State private var showCustomerSignUp   = false
    @State private var showBrowse           = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    OliveIconButton(icon: "chevron.left", label: "Back") { dismiss() }
                        .padding(.top, 8)
                        .padding(.bottom, 24)

                    Text("How will you use Olive?")
                        .font(Theme.display(34))
                        .foregroundColor(Theme.Colors.label)
                        .accessibilityAddTraits(.isHeader)

                    Text("Choose your role in reducing food waste.")
                        .font(.system(size: 17))
                        .foregroundColor(Theme.Colors.secondaryLabel)
                        .padding(.top, 8)
                        .padding(.bottom, 32)

                    VStack(spacing: 12) {
                        AccountTypePickerCard(
                            icon: "bag",
                            title: "I'm hungry",
                            description: "Find discounted and free meals near you and pick them up."
                        ) {
                            hapticFeedback(.medium)
                            showCustomerSignUp = true
                        }

                        AccountTypePickerCard(
                            icon: "storefront",
                            title: "I run a restaurant",
                            description: "Post today's surplus food and hand it over to neighbours."
                        ) {
                            hapticFeedback(.medium)
                            showRestaurantSignUp = true
                        }
                    }
                }
                .padding(.horizontal, 20)
            }

            // Log In button lives outside the ScrollView so it is never
            // overlapped by a card's extended touch zone.
            Button {
                hapticFeedback(.light)
                showSignIn = true
            } label: {
                Text("Already have an account?  \(Text("Log in").foregroundColor(Theme.Colors.primaryLight))")
                    .foregroundColor(Theme.Colors.secondaryLabel)
                    .font(.system(size: 15, weight: .semibold))
            }
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.top, 20)

            Button("Browse food without an account") { showBrowse = true }
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(Theme.Colors.secondaryLabel)
                .frame(maxWidth: .infinity, minHeight: 44)
                .padding(.bottom, 8)
        }
        .background(Theme.Colors.pageBackground.ignoresSafeArea())
        .sheet(isPresented: $showSignIn)            { SignInView() }
        .sheet(isPresented: $showRestaurantSignUp)  { RestaurantSignUpView() }
        .sheet(isPresented: $showCustomerSignUp)    { SignUpView(accountType: .customer) }
        .fullScreenCover(isPresented: $showBrowse)  { GuestBrowseView { showBrowse = false } }
    }
}

// MARK: - Account Type Picker Card
private struct AccountTypePickerCard: View {
    let icon: String
    let title: String
    let description: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 24))
                    .foregroundColor(.white)
                    .frame(width: 56, height: 56)
                    .background(Theme.Colors.primary, in: Circle())

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(Theme.display(22, .semibold))
                        .foregroundColor(Theme.Colors.label)
                    Text(description)
                        .font(.system(size: 15))
                        .foregroundColor(Theme.Colors.secondaryLabel)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(16)
            .frame(minHeight: 96)
            .oliveCard()
            .contentShape(RoundedRectangle(cornerRadius: 26))
        }
        .buttonStyle(SpringyButtonStyle())
    }
}

// MARK: - Springy Button Style
private struct SpringyButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Log In
struct SignInView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    init(email: String = "") {
        _email = State(initialValue: email)
    }

    @ObservedObject private var auth = RePlateAuthService.shared
    @State private var email: String
    @State private var password     = ""
    @State private var isLoading    = false
    @State private var showError    = false
    @State private var errorMessage = ""
    @State private var showForgot   = false

    var body: some View {
        AuthScreen(back: { dismiss() }) {
            AuthHeading(title: "Log in", subtitle: "Welcome back to Olive.")
            AuthField(label: "Email", placeholder: "Enter your email", icon: "envelope",
                      text: $email, keyboard: .emailAddress, contentType: .emailAddress)
            AuthField(label: "Password", placeholder: "Enter your password", icon: "lock",
                      text: $password, isSecure: true, contentType: .password)
            Button("Forgot password?") { showForgot = true }
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(Theme.Colors.primaryLight)
                .frame(maxWidth: .infinity, minHeight: 32, alignment: .trailing)
            AuthButton(title: "Log in", isLoading: isLoading) { Task { await signIn() } }
            SocialButtons(heading: "Or log in with") { dismiss() }
        } footer: {
            AuthSwitch(question: "Don't have an account?", action: "Sign up") { dismiss() }
        }
        .alert("Couldn't log in", isPresented: $showError) {
            if errorMessage.contains("confirm your email") {
                Button("Send the email again") {
                    Task { _ = await auth.resendConfirmation(email: email) }
                }
            }
            Button("OK", role: .cancel) {}
        } message: { Text(errorMessage) }
        .sheet(isPresented: $showForgot) { ForgotPasswordView(email: email) }
    }

    func signIn() async {
        // OWASP A03: validate email format and password length before hitting the network
        do {
            let _ = try Validators.email(email)
            let _ = try Validators.password(password)
        } catch let e as InputValidationError {
            errorMessage = e.errorDescription ?? "Invalid input."
            showError = true
            return
        } catch {}
        isLoading = true
        defer { isLoading = false }

        if await auth.signIn(email: email, password: password) {
            appState.isAuthenticated = true
            appState.currentUser = auth.currentUser
            appState.completeOnboarding()
            dismiss()
        } else {
            errorMessage = auth.errorMessage ?? "Invalid email or password"
            showError = true
        }
    }
}

// MARK: - Sign Up View (customer)
struct SignUpView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    let accountType: User.AccountType

    @State private var name          = ""
    @State private var email         = ""
    @State private var password      = ""
    @State private var isLoading     = false
    @State private var showError     = false
    @State private var errorMessage  = ""
    @State private var agreedToTerms = false
    @State private var showLegalPage: LegalPageView.LegalPage? = nil
    @State private var confirmEmail: String?
    @State private var showSignIn    = false

    var body: some View {
        if let confirmEmail {
            CheckEmailView(email: confirmEmail) { dismiss() }
        } else {
            form
        }
    }

    private var form: some View {
        AuthScreen(back: { dismiss() }) {
            AuthHeading(title: "Create an account", subtitle: "Save good food near you.")
            AuthField(label: "Name", placeholder: "Enter your name", icon: "person",
                      text: $name, contentType: .name)
            AuthField(label: "Email", placeholder: "Enter your email", icon: "envelope",
                      text: $email, keyboard: .emailAddress, contentType: .emailAddress)
            AuthField(label: "Password", placeholder: "At least 8 characters", icon: "lock",
                      text: $password, isSecure: true)
            TermsCheckbox(agreed: $agreedToTerms, page: $showLegalPage)
            AuthButton(title: "Sign up", isLoading: isLoading, enabled: agreedToTerms) {
                Task { await signUp() }
            }
            SocialButtons(heading: "Or sign up with") { dismiss() }
                .disabled(!agreedToTerms)
                .opacity(agreedToTerms ? 1 : 0.55)
        } footer: {
            AuthSwitch(question: "Already have an account?", action: "Log in") { showSignIn = true }
        }
        .alert("Error", isPresented: $showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage)
        }
        .sheet(item: $showLegalPage) { page in
            NavigationView { LegalPageView(page: page) }
        }
        .sheet(isPresented: $showSignIn) {
            SignInView(email: email).environmentObject(appState)
        }
    }

    func signUp() async {
        // OWASP A03: validate and sanitize all fields before sending to Supabase
        do {
            let _ = try Validators.name(name, field: "Name")
            let _ = try Validators.email(email)
            let _ = try Validators.password(password)
        } catch let e as InputValidationError {
            errorMessage = e.errorDescription ?? "Invalid input."
            showError = true
            return
        } catch {}
        guard !ContentFilter.isObjectionable(name) else {
            errorMessage = ContentFilter.message
            showError = true
            return
        }
        isLoading = true
        defer { isLoading = false }

        let auth: RePlateAuthService = RePlateAuthService.shared
        switch await auth.signUp(name: name, email: email, password: password, accountType: accountType) {
        case .signedIn:
            appState.completeOnboarding()
            dismiss()
        case .confirmEmail:
            confirmEmail = email
        case .failed:
            errorMessage = auth.errorMessage ?? "Could not create account"
            showError = true
        }
    }
}

// MARK: - Restaurant Sign Up View (dedicated 3-step wizard)
struct RestaurantSignUpView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    @State private var step = 1

    // Step 1 — Business info
    @State private var restaurantName = ""
    @State private var cuisineType    = ""
    @State private var logoImage: Image?
    @State private var logoUIImage: UIImage?
    @State private var showLogoPicker = false

    // Step 2 — Location & contact (split address fields)
    @State private var streetLine1     = ""
    @State private var streetLine2     = ""
    @State private var city            = ""
    @State private var addressState    = ""
    @State private var zipCode         = ""
    @State private var rawPhone        = ""
    @State private var schedule        = DaySchedule.defaultSchedule()
    @State private var locationGranted = false

    // Step 3 — Account credentials
    @State private var email    = ""
    @State private var password = ""
    @State private var confirmEmail: String?
    @State private var agreedToTerms = false
    @State private var showLegalPage: LegalPageView.LegalPage? = nil

    // UI state
    @State private var isLoading    = false
    @State private var showError    = false
    @State private var errorMessage = ""
    @State private var showSignIn   = false

    private var formattedPhone: String {
        let d = rawPhone.filter { $0.isNumber }
        var r = ""
        for (i, ch) in d.prefix(10).enumerated() {
            switch i {
            case 0: r = "(\(ch)"; case 1,2: r += String(ch); case 3: r += ") \(ch)"
            case 4,5: r += String(ch); case 6: r += "-\(ch)"; default: r += String(ch)
            }
        }
        return r
    }

    private let cuisineTypes = [
        "Italian", "Indian", "Mexican", "American",
        "Mediterranean", "Chinese", "Japanese", "Korean",
        "Thai", "Asian Fusion", "Bakery & Café", "Desserts",
        "Breakfast", "Lunch", "Dinner", "Snacks", "Other",
    ]

    var body: some View {
        if let confirmEmail {
            CheckEmailView(email: confirmEmail) { dismiss() }
        } else {
            wizard
        }
    }

    private var wizard: some View {
        AuthScreen(page: step, back: goBack) {
            progress
            switch step {
            case 1:  step1BusinessInfo
            case 2:  step2LocationContact
            default: step3Account
            }
        } footer: {
            AuthSwitch(question: "Already have an account?", action: "Log in") { showSignIn = true }
        }
        .alert("Error", isPresented: $showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage)
        }
        .sheet(item: $showLegalPage) { page in
            NavigationView { LegalPageView(page: page) }
        }
        .sheet(isPresented: $showSignIn) {
            SignInView().environmentObject(appState)
        }
        .sheet(isPresented: $showLogoPicker) {
            PHPickerBridge { images in
                if let ui = images.first {
                    logoUIImage = ui
                    logoImage = Image(uiImage: ui)
                }
            }
        }
    }

    private var progress: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                ForEach(1...3, id: \.self) { s in
                    Capsule()
                        .fill(s <= step ? Theme.Colors.primary : Theme.Colors.primary.opacity(0.18))
                        .frame(height: 5)
                }
            }
            Text("Restaurant, step \(step) of 3")
                .font(.system(size: 13))
                .foregroundColor(Theme.Colors.secondaryLabel)
        }
    }

    private func goBack() {
        hapticFeedback(.light)
        if step == 1 {
            dismiss()
        } else {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { step -= 1 }
        }
    }

    // MARK: Step 1 — Business Info
    private var step1BusinessInfo: some View {
        VStack(alignment: .leading, spacing: 0) {
            AuthHeading(title: "Tell us about your restaurant",
                        subtitle: "This appears on your public profile.")

            Spacer().frame(height: 12)

            ZStack {
                // Visual layer — no SwiftUI interaction
                Group {
                    RoundedRectangle(cornerRadius: 24)
                        .fill(Theme.Colors.primary.opacity(0.05))
                    RoundedRectangle(cornerRadius: 24)
                        .strokeBorder(Theme.Colors.primary.opacity(0.25),
                                      style: StrokeStyle(lineWidth: 2, dash: [10, 6]))
                    if let logoImage {
                        logoImage.resizable().scaledToFill()
                            .clipShape(RoundedRectangle(cornerRadius: 24))
                    } else {
                        VStack(spacing: 10) {
                            Image(systemName: "photo.badge.plus.fill")
                                .font(.system(size: 32, weight: .medium))
                                .foregroundStyle(Theme.Colors.primary)
                            Text("Tap to Upload Logo")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(Theme.Colors.secondaryLabel)
                        }
                    }
                }
                .allowsHitTesting(false)

                // UIKit-backed tap zone — hitTest nil outside height beats iOS 26 routing
                LogoTapZone(height: 120) {
                    hapticFeedback(.light)
                    showLogoPicker = true
                }
            }
            .frame(height: 120)

            Spacer().frame(height: 28)

            AuthField(label: "Restaurant name", placeholder: "Enter your restaurant's name",
                      icon: "storefront", text: $restaurantName)

            Spacer().frame(height: 28)

            // Cuisine type chips
            VStack(alignment: .leading, spacing: 10) {
                Text("Cuisine type")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Theme.Colors.label)

                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 2),
                    spacing: 10
                ) {
                    ForEach(cuisineTypes, id: \.self) { type in
                        Button {
                            hapticFeedback(.light)
                            cuisineType = type
                        } label: {
                            Text(type)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(cuisineType == type ? .white : Theme.Colors.label)
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 12)
                                .frame(maxWidth: .infinity)
                                .background(
                                    cuisineType == type
                                        ? Theme.Colors.primary
                                        : Theme.Colors.creamCard
                                )
                                .clipShape(Capsule())
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }

            Spacer().frame(height: 28)

            AuthButton(title: "Next: location and contact") {
                guard !restaurantName.isEmpty else {
                    errorMessage = "Please enter your restaurant name"
                    showError = true
                    return
                }
                advance()
            }
        }
    }

    // Computed full address used for storage / validation
    private var address: String {
        var parts = [streetLine1]
        if !streetLine2.isEmpty { parts.append(streetLine2) }
        if !city.isEmpty { parts.append(city) }
        let stateZip = [addressState, zipCode].filter { !$0.isEmpty }.joined(separator: " ")
        if !stateZip.isEmpty { parts.append(stateZip) }
        return parts.joined(separator: ", ")
    }

    // MARK: Step 2 — Location & Contact
    private var step2LocationContact: some View {
        VStack(alignment: .leading, spacing: 20) {
            AuthHeading(title: "Where are you located?",
                        subtitle: "Customers use this to find you.")

            VStack(spacing: 16) {
                AuthField(label: "Street address", placeholder: "Enter your street address",
                          icon: "mappin.and.ellipse", text: $streetLine1, contentType: .streetAddressLine1)
                AuthField(label: "Apt, suite or floor (optional)", placeholder: "Suite 200",
                          icon: "building.2", text: $streetLine2, contentType: .streetAddressLine2)
                AuthField(label: "City", placeholder: "Enter your city",
                          icon: "map", text: $city, contentType: .addressCity)
                HStack(spacing: 12) {
                    AuthField(label: "State", placeholder: "CA", text: $addressState,
                              contentType: .addressState)
                    AuthField(label: "ZIP", placeholder: "94103", text: $zipCode,
                              keyboard: .numberPad, contentType: .postalCode)
                }
                VStack(alignment: .leading, spacing: 6) {
                    AuthField(label: "Phone number", placeholder: "10-digit number", icon: "phone",
                              text: $rawPhone, keyboard: .numberPad)
                        .onChange(of: rawPhone) { _, typed in
                            let digits = String(typed.filter(\.isNumber).prefix(10))
                            if digits != typed { rawPhone = digits }
                        }
                    if !rawPhone.isEmpty {
                        Text(formattedPhone)
                            .font(.system(size: 13))
                            .foregroundColor(Theme.Colors.secondaryLabel)
                            .padding(.leading, 18)
                    }
                }
                // Per-day hours table
                VStack(alignment: .leading, spacing: 8) {
                    Text("Business hours")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(Theme.Colors.label)
                    OperatingHoursTable(schedule: $schedule)
                    HStack(spacing: 6) {
                        Image(systemName: "info.circle")
                            .font(.system(size: 11))
                            .foregroundColor(Theme.Colors.secondaryLabel)
                        Text("Tap a day's times to set open and close hours.")
                            .font(.system(size: 11))
                            .foregroundColor(Theme.Colors.secondaryLabel)
                    }
                }
            }

            // Use current location — requests CoreLocation permission
            Button {
                hapticFeedback(.light)
                let status = LocationService.shared.authorizationStatus
                if status == .denied || status == .restricted {
                    errorMessage = "Location is off for Olive. Turn it on in the Settings app, or type your address."
                    showError = true
                    return
                }
                locationGranted = true
                fillAddress(from: LocationService.shared.locationString)
                LocationService.shared.startUpdating()
            } label: {
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(locationGranted ? Theme.Colors.primary.opacity(0.12) : Theme.Colors.primary.opacity(0.12))
                            .frame(width: 40, height: 40)
                        Image(systemName: locationGranted ? "location.fill" : "location")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(locationGranted ? Theme.Colors.primary : Theme.Colors.primary)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Use Current Location")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(Theme.Colors.label)
                        Text("Fills in your city and state")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(Theme.Colors.secondaryLabel)
                    }
                    Spacer()
                    Image(systemName: locationGranted ? "checkmark.circle.fill" : "chevron.right")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(locationGranted ? Theme.Colors.primary : Theme.Colors.tertiaryLabel)
                }
                .padding(14)
                .background(Theme.Colors.creamCard)
                .clipShape(RoundedRectangle(cornerRadius: 18))
            }
            .onReceive(LocationService.shared.$locationString) { found in
                if locationGranted { fillAddress(from: found) }
            }

            AuthButton(title: "Next: create account") {
                guard !streetLine1.isEmpty, !city.isEmpty else {
                    errorMessage = "Please enter your street address and city"
                    showError = true
                    return
                }
                advance()
            }
        }
    }

    // MARK: Step 3 — Account Credentials
    private var step3Account: some View {
        VStack(alignment: .leading, spacing: 16) {
            AuthHeading(title: "Create your account",
                        subtitle: "You'll use these to log in to Olive.")
            AuthField(label: "Business email", placeholder: "Enter your work email", icon: "envelope",
                      text: $email, keyboard: .emailAddress, contentType: .emailAddress)
            AuthField(label: "Password", placeholder: "At least 8 characters", icon: "lock",
                      text: $password, isSecure: true)
            TermsCheckbox(agreed: $agreedToTerms, page: $showLegalPage)
            AuthButton(title: "Create account", isLoading: isLoading, enabled: agreedToTerms) {
                Task { await createAccount() }
            }
            // Verification needs a signed-in account, so it happens from the dashboard
            Text("Next, verify your business to start posting food.")
                .font(.system(size: 13))
                .foregroundColor(Theme.Colors.secondaryLabel)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
    }

    private func advance() {
        hapticFeedback(.light)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { step += 1 }
    }

    private func fillAddress(from location: String) {
        let parts = location.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        guard let first = parts.first else { return }
        city = first
        addressState = parts.dropFirst().first ?? addressState
    }

    private func createAccount() async {
        // OWASP A03: validate restaurant name, email, and password before network call
        do {
            let _ = try Validators.name(restaurantName, field: "Restaurant name")
            let _ = try Validators.email(email)
            let _ = try Validators.password(password)
        } catch let e as InputValidationError {
            errorMessage = e.errorDescription ?? "Invalid input."
            showError = true
            return
        } catch {}
        guard !ContentFilter.isObjectionable(restaurantName) else {
            errorMessage = ContentFilter.message
            showError = true
            return
        }
        isLoading = true
        defer { isLoading = false }

        let auth: RePlateAuthService = RePlateAuthService.shared
        if let ui = logoUIImage { PendingUploads.keep(ui, as: .logo, email: email) }

        let fullAddress = [streetLine1, streetLine2, city, "\(addressState) \(zipCode)".trimmingCharacters(in: .whitespaces)]
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
        let time = DateFormatter()
        time.dateFormat = "HH:mm"
        let hours: [AnyJSON] = schedule.map { day in
            .object(["day": .string(day.day), "isOpen": .string(day.isOpen ? "true" : "false"),
                     "openTime": .string(time.string(from: day.openTime)),
                     "closeTime": .string(time.string(from: day.closeTime))])
        }

        switch await auth.signUp(
            name: restaurantName,
            email: email,
            password: password,
            accountType: .restaurant,
            details: ["cuisine": .string(cuisineType), "address": .string(fullAddress),
                      "phone": .string(formattedPhone), "operating_hours": .array(hours)]
        ) {
        case .signedIn:
            appState.completeOnboarding()
            dismiss()
        case .confirmEmail:
            confirmEmail = email
        case .failed:
            errorMessage = auth.errorMessage ?? "Could not create account"
            showError = true
        }
    }
}

// MARK: - Auth Labeled Field  (label above + bordered input — Figma pattern)
struct AuthLabeledField: View {
    let label: String
    let placeholder: String
    @Binding var text: String
    var isSecure: Bool = false
    var keyboardType: UIKeyboardType = .default

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(Theme.Colors.secondaryLabel)

            Group {
                if isSecure {
                    SecureField(placeholder, text: $text)
                } else {
                    TextField(placeholder, text: $text)
                        .keyboardType(keyboardType)
                }
            }
            .font(.system(size: 16, weight: .regular))
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(Theme.Colors.creamCard)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(
                        text.isEmpty
                            ? Color.clear
                            : Theme.Colors.primary.opacity(0.4),
                        lineWidth: 1.5
                    )
            )
        }
    }
}

// MARK: - Legacy / Preserved Structs
struct AccountTypeButton: View {
    let type: User.AccountType
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: Theme.Spacing.md) {
                Image(systemName: type.icon)
                    .font(.system(size: 40))
                    .foregroundColor(isSelected ? .white : Theme.Colors.primary)
                Text(type.displayName)
                    .font(Theme.Typography.headline)
                    .foregroundColor(isSelected ? .white : Theme.Colors.label)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 140)
            .background(
                isSelected
                    ? Theme.Colors.primary
                    : Theme.Colors.secondaryBackground
            )
            .cornerRadius(Theme.CornerRadius.xxl)
            .overlay(
                RoundedRectangle(cornerRadius: Theme.CornerRadius.xxl)
                    .stroke(
                        isSelected ? Color.clear : Theme.Colors.primary.opacity(0.3),
                        lineWidth: 2
                    )
            )
        }
    }
}

// Renders the Google "G" logo using brand colours without requiring an asset.
struct GoogleLogoMark: View {
    var body: some View {
        ZStack {
            // Blue arc (right side)
            Circle()
                .trim(from: 0.08, to: 0.5)
                .stroke(Color(hex: "4285F4"), lineWidth: 4)
            // Red arc (top)
            Circle()
                .trim(from: 0.5, to: 0.75)
                .stroke(Color(hex: "EA4335"), lineWidth: 4)
            // Yellow arc (bottom-left)
            Circle()
                .trim(from: 0.75, to: 1.0)
                .stroke(Color(hex: "FBBC04"), lineWidth: 4)
            // Green arc (bottom-right)
            Circle()
                .trim(from: 0.0, to: 0.08)
                .stroke(Color(hex: "34A853"), lineWidth: 4)
            // Horizontal bar for the G cutout
            Rectangle()
                .fill(Color(hex: "4285F4"))
                .frame(width: 7, height: 4)
                .offset(x: 3, y: 0)
        }
        .rotationEffect(.degrees(-45))
    }
}

struct SocialSignInButton: View {
    let title: String
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.Spacing.sm) {
                Image(systemName: icon)
                Text(title).font(Theme.Typography.headline)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .foregroundColor(Theme.Colors.label)
            .background(Theme.Colors.secondaryBackground)
            .cornerRadius(Theme.CornerRadius.xxl)
            .overlay(
                RoundedRectangle(cornerRadius: Theme.CornerRadius.xxl)
                    .stroke(Theme.Colors.tertiaryLabel, lineWidth: 1)
            )
        }
    }
}

struct CheckboxToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .top, spacing: Theme.Spacing.sm) {
            Image(systemName: configuration.isOn ? "checkmark.square.fill" : "square")
                .foregroundColor(
                    configuration.isOn
                        ? Theme.Colors.primary
                        : Theme.Colors.secondaryLabel
                )
                .onTapGesture {
                    configuration.isOn.toggle()
                    hapticFeedback(.light)
                }
            configuration.label
        }
    }
}
