import SwiftUI
import PhotosUI

struct PostSurplusView: View {
    @StateObject private var listingService = ListingService.shared
    @StateObject private var auth = AuthService.shared
    @Environment(\.dismiss) var dismiss

    // Form state
    @State private var currentStep = 0
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var selectedImageData: Data?
    @State private var title = ""
    @State private var description = ""
    @State private var category: FoodCategory = .other
    @State private var quantity = 1
    @State private var originalPrice: Double = 0
    @State private var discountedPrice: Double = 0
    @State private var isFree = false
    @State private var pickupStart = Date().addingTimeInterval(3600)
    @State private var pickupEnd = Date().addingTimeInterval(7200)

    // AI state
    @State private var isRecognizing = false
    @State private var isSuggesting = false
    @State private var isPosting = false
    @State private var showSuccess = false
    @State private var errorMessage: String?

    private let steps = ["Photo", "Details", "Pricing", "Pickup", "Preview"]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Progress indicator
                progressBar

                // Step content — avoid paging TabView zero-frame issues
                Group {
                    if currentStep == 0 { stepPhoto }
                    else if currentStep == 1 { stepDetails }
                    else if currentStep == 2 { stepPricing }
                    else if currentStep == 3 { stepPickup }
                    else { stepPreview }
                }
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing),
                    removal: .move(edge: .leading)
                ))
                .animation(.easeInOut(duration: 0.25), value: currentStep)

                // Navigation
                navigationBar
            }
            .background(Color.rBackground.ignoresSafeArea())
            .navigationTitle("Post Surplus")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .sheet(isPresented: $showSuccess) {
                postSuccessView
            }
        }
    }

    // MARK: - Progress
    private var progressBar: some View {
        VStack(spacing: RSpace.xs) {
            HStack(spacing: 4) {
                ForEach(0..<steps.count, id: \.self) { idx in
                    Capsule()
                        .fill(idx <= currentStep ? AnyShapeStyle(Color.rOlive) : AnyShapeStyle(Color.rDivider))
                        .frame(height: 4)
                        .animation(.spring(response: 0.4), value: currentStep)
                }
            }
            .padding(.horizontal, RSpace.lg)

            HStack {
                Text("Step \(currentStep + 1) of \(steps.count)")
                    .font(RFont.caption1)
                    .foregroundColor(.rTextSecondary)
                Spacer()
                Text(steps[currentStep])
                    .font(RFont.caption1.weight(.semibold))
                    .foregroundStyle(Color.rOlive)
            }
            .padding(.horizontal, RSpace.lg)
        }
        .padding(.vertical, RSpace.xs)
    }

    // MARK: - Step 1: Photo
    private var stepPhoto: some View {
        ScrollView {
            VStack(spacing: RSpace.lg) {
                stepHeader(title: "Add a Photo", subtitle: "A great photo gets 3x more claims")

                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    ZStack {
                        if let data = selectedImageData, let img = UIImage(data: data) {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFill()
                                .frame(height: 240)
                                .clipped()
                        } else {
                            VStack(spacing: RSpace.sm) {
                                Image(systemName: "camera.fill")
                                    .font(.system(size: 44))
                                    .foregroundStyle(Color.rOlive)
                                Text("Tap to add photo")
                                    .font(RFont.headline)
                                    .foregroundColor(.rTextSecondary)
                                Text("or take a new one")
                                    .font(RFont.footnote)
                                    .foregroundColor(.rTextSecondary)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 240)
                            .background(Color.rSurface)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: RRadius.lg))
                    .overlay(
                        RoundedRectangle(cornerRadius: RRadius.lg)
                            .stroke(style: StrokeStyle(lineWidth: 2, dash: [8]))
                            .foregroundColor(.rDivider)
                    )
                }
                .onChange(of: selectedPhotoItem) {
                    Task { await loadPhoto(selectedPhotoItem) }
                }

                if isRecognizing {
                    HStack(spacing: RSpace.xs) {
                        ProgressView().tint(.rOlive)
                        Text("AI recognizing food...")
                            .font(RFont.subheadline)
                            .foregroundStyle(Color.rOlive)
                    }
                    .padding(RSpace.sm)
                    .background(Color.rMauve.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: RRadius.sm))
                }

                Text("Tip: Use natural lighting for the best results. Blurry or dark photos reduce claims by 60%.")
                    .font(RFont.footnote)
                    .foregroundColor(.rTextSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, RSpace.lg)
            }
            .padding(RSpace.lg)
        }
    }

    private func loadPhoto(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        if let data = try? await item.loadTransferable(type: Data.self) {
            selectedImageData = data
            isRecognizing = true
            if let result = await listingService.recognizeFood(imageData: data) {
                title = result.title
                category = result.category
            }
            isRecognizing = false
        }
    }

    // MARK: - Step 2: Details
    private var stepDetails: some View {
        ScrollView {
            VStack(spacing: RSpace.lg) {
                stepHeader(title: "Item Details", subtitle: "What are you sharing?")

                VStack(spacing: RSpace.sm) {
                    RTextField(label: "Title", placeholder: "e.g. Fresh Sourdough Bread", text: $title, icon: "textformat")
                    RTextField(label: "Description", placeholder: "Describe the item, ingredients, or any notes...", text: $description, icon: "text.alignleft")

                    // Category picker
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Category")
                            .font(RFont.footnote)
                            .foregroundColor(.rTextSecondary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: RSpace.xs) {
                                ForEach(FoodCategory.allCases, id: \.self) { cat in
                                    let sel = category == cat
                                    Button(action: { Haptics.selection(); category = cat }) {
                                        HStack(spacing: 4) {
                                            Text(cat.icon)
                                            Text(cat.rawValue).font(RFont.caption1)
                                        }
                                        .foregroundColor(sel ? .white : .rTextSecondary)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(sel ? AnyShapeStyle(Color.rOlive) : AnyShapeStyle(Color.rCard))
                                        .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    // Quantity
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Quantity Available")
                            .font(RFont.footnote)
                            .foregroundColor(.rTextSecondary)
                        HStack(spacing: RSpace.md) {
                            Button(action: { if quantity > 1 { quantity -= 1 }; Haptics.selection() }) {
                                Image(systemName: "minus.circle.fill")
                                    .font(.title2)
                                    .foregroundStyle(Color.rOlive)
                            }
                            Text("\(quantity)")
                                .font(RFont.title2)
                                .foregroundColor(.rTextPrimary)
                                .frame(width: 44)
                            Button(action: { quantity += 1; Haptics.selection() }) {
                                Image(systemName: "plus.circle.fill")
                                    .font(.title2)
                                    .foregroundStyle(Color.rOlive)
                            }
                            Spacer()
                            Text(quantity == 1 ? "1 serving" : "\(quantity) servings")
                                .font(RFont.subheadline)
                                .foregroundColor(.rTextSecondary)
                        }
                        .padding(RSpace.sm)
                        .background(Color.rCard)
                        .clipShape(RoundedRectangle(cornerRadius: RRadius.sm))
                    }
                }
            }
            .padding(RSpace.lg)
        }
    }

    // MARK: - Step 3: Pricing
    private var stepPricing: some View {
        ScrollView {
            VStack(spacing: RSpace.lg) {
                stepHeader(title: "Set Your Price", subtitle: "Lower prices = more claims. Free listings get 5x more traction.")

                VStack(spacing: RSpace.sm) {
                    // Free toggle
                    Toggle(isOn: $isFree) {
                        HStack(spacing: RSpace.sm) {
                            Image(systemName: "gift.fill")
                                .foregroundStyle(Color.rOlive)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Offer for free").font(RFont.headline)
                                Text("100% food rescue. Zero waste.").font(RFont.caption1).foregroundColor(.rTextSecondary)
                            }
                        }
                    }
                    .toggleStyle(SwitchToggleStyle(tint: .rOlive))
                    .padding(RSpace.md)
                    .background(Color.rCard)
                    .clipShape(RoundedRectangle(cornerRadius: RRadius.md))

                    if !isFree {
                        // Original price
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Original Value")
                                .font(RFont.footnote)
                                .foregroundColor(.rTextSecondary)
                            HStack {
                                Text("$").font(RFont.body).foregroundColor(.rTextSecondary)
                                TextField("0.00", value: $originalPrice, format: .number)
                                    .font(RFont.body)
                                    .keyboardType(.decimalPad)
                                Spacer()
                            }
                            .padding(RSpace.sm)
                            .background(Color.rCard)
                            .clipShape(RoundedRectangle(cornerRadius: RRadius.sm))
                            .overlay(RoundedRectangle(cornerRadius: RRadius.sm).stroke(Color.rDivider, lineWidth: 1))
                        }

                        // Discounted price
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("Your Price")
                                    .font(RFont.footnote)
                                    .foregroundColor(.rTextSecondary)
                                Spacer()
                                if isSuggesting {
                                    ProgressView().tint(.rOlive).scaleEffect(0.7)
                                } else {
                                    Button("AI Suggest") {
                                        isSuggesting = true
                                        Task {
                                            let price = await listingService.suggestPrice(category: category, originalPrice: originalPrice)
                                            discountedPrice = price
                                            isSuggesting = false
                                        }
                                    }
                                    .font(RFont.caption1.weight(.semibold))
                                    .foregroundStyle(Color.rOlive)
                                }
                            }
                            HStack {
                                Text("$").font(RFont.body).foregroundColor(.rTextSecondary)
                                TextField("0.00", value: $discountedPrice, format: .number)
                                    .font(RFont.body)
                                    .keyboardType(.decimalPad)
                                Spacer()
                            }
                            .padding(RSpace.sm)
                            .background(Color.rCard)
                            .clipShape(RoundedRectangle(cornerRadius: RRadius.sm))
                            .overlay(RoundedRectangle(cornerRadius: RRadius.sm).stroke(Color.rOlive, lineWidth: 2))
                        }

                        if originalPrice > 0 && discountedPrice > 0 {
                            discountPreview
                        }
                    }
                }
            }
            .padding(RSpace.lg)
        }
    }

    private var discountPreview: some View {
        let savings = originalPrice - discountedPrice
        let pct = originalPrice > 0 ? Int((savings / originalPrice) * 100) : 0
        return HStack(spacing: RSpace.md) {
            VStack(spacing: 2) {
                Text("-\(pct)%")
                    .font(RFont.title2)
                    .foregroundStyle(Color.rOlive)
                Text("Discount").font(RFont.caption1).foregroundColor(.rTextSecondary)
            }
            Divider().frame(height: 40)
            VStack(spacing: 2) {
                Text(savings.currencyFormatted)
                    .font(RFont.title2)
                    .foregroundColor(.rSuccess)
                Text("Customer saves").font(RFont.caption1).foregroundColor(.rTextSecondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(RSpace.md)
        .background(Color.rMauve.opacity(0.15))
        .clipShape(RoundedRectangle(cornerRadius: RRadius.sm))
    }

    // MARK: - Step 4: Pickup
    private var stepPickup: some View {
        ScrollView {
            VStack(spacing: RSpace.lg) {
                stepHeader(title: "Pickup Window", subtitle: "When can customers collect?")

                VStack(alignment: .leading, spacing: RSpace.sm) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Pickup Starts")
                            .font(RFont.footnote)
                            .foregroundColor(.rTextSecondary)
                        DatePicker("", selection: $pickupStart, in: Date()..., displayedComponents: [.date, .hourAndMinute])
                            .datePickerStyle(.compact)
                            .labelsHidden()
                    }
                    .padding(RSpace.sm)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.rCard)
                    .clipShape(RoundedRectangle(cornerRadius: RRadius.sm))

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Pickup Ends")
                            .font(RFont.footnote)
                            .foregroundColor(.rTextSecondary)
                        DatePicker("", selection: $pickupEnd, in: pickupStart..., displayedComponents: [.date, .hourAndMinute])
                            .datePickerStyle(.compact)
                            .labelsHidden()
                    }
                    .padding(RSpace.sm)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.rCard)
                    .clipShape(RoundedRectangle(cornerRadius: RRadius.sm))

                    // Quick presets
                    Text("Quick presets").font(RFont.footnote).foregroundColor(.rTextSecondary)
                    HStack(spacing: RSpace.xs) {
                        presetButton("1 hour") { pickupEnd = pickupStart.addingTimeInterval(3600) }
                        presetButton("2 hours") { pickupEnd = pickupStart.addingTimeInterval(7200) }
                        presetButton("End of day") {
                            var comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
                            comps.hour = 22; comps.minute = 0
                            pickupEnd = Calendar.current.date(from: comps) ?? pickupEnd
                        }
                    }
                }
            }
            .padding(RSpace.lg)
        }
    }

    private func presetButton(_ label: String, action: @escaping () -> Void) -> some View {
        Button(action: { Haptics.selection(); action() }) {
            Text(label)
                .font(RFont.caption1)
                .foregroundStyle(Color.rOlive)
                .padding(.horizontal, RSpace.sm)
                .padding(.vertical, 8)
                .background(Color.rMauve.opacity(0.15))
                .clipShape(Capsule())
        }
    }

    // MARK: - Step 5: Preview
    private var stepPreview: some View {
        ScrollView {
            VStack(spacing: RSpace.lg) {
                stepHeader(title: "Preview & Post", subtitle: "This is how customers will see your listing")

                // Preview card
                VStack(alignment: .leading, spacing: 0) {
                    // Image
                    ZStack {
                        Color.rOlive
                        if let data = selectedImageData, let img = UIImage(data: data) {
                            Image(uiImage: img).resizable().scaledToFill()
                        } else {
                            Text(category.icon).font(.system(size: 60))
                        }
                    }
                    .frame(height: 180)
                    .clipped()

                    VStack(alignment: .leading, spacing: RSpace.xs) {
                        Text(title.isEmpty ? "Your item title" : title)
                            .font(RFont.headline)
                        Text(category.rawValue)
                            .font(RFont.caption1)
                            .foregroundColor(.rTextSecondary)
                        HStack {
                            if isFree {
                                Text("Free")
                                    .font(RFont.title3)
                                    .foregroundStyle(Color.rOlive)
                            } else {
                                Text(discountedPrice.currencyFormatted)
                                    .font(RFont.title3)
                                    .foregroundStyle(Color.rOlive)
                                if originalPrice > 0 {
                                    Text(originalPrice.currencyFormatted)
                                        .font(RFont.footnote)
                                        .foregroundColor(.rTextSecondary)
                                        .strikethrough()
                                }
                            }
                            Spacer()
                            Text("\(quantity) available")
                                .font(RFont.caption1)
                                .foregroundColor(.rTextSecondary)
                        }
                    }
                    .padding(RSpace.sm)
                }
                .background(Color.rCard)
                .clipShape(RoundedRectangle(cornerRadius: RRadius.lg))
                .rCardShadow()

                if let err = errorMessage {
                    Text(err).font(RFont.footnote).foregroundColor(.rError)
                }
            }
            .padding(RSpace.lg)
        }
    }

    // MARK: - Navigation Bar
    private var navigationBar: some View {
        HStack(spacing: RSpace.sm) {
            if currentStep > 0 {
                RSecondaryButton("Back", icon: "chevron.left") {
                    withAnimation { currentStep -= 1 }
                }
            }
            if currentStep < steps.count - 1 {
                RPrimaryButton(
                    "Next",
                    icon: "chevron.right",
                    isDisabled: !canAdvance
                ) {
                    withAnimation { currentStep += 1 }
                }
            } else {
                RPrimaryButton("Post Listing 🚀", isLoading: isPosting) {
                    Task { await postListing() }
                }
            }
        }
        .padding(RSpace.lg)
        .background(Color.rBackground)
    }

    private var canAdvance: Bool {
        switch currentStep {
        case 0: return true
        case 1: return !title.isEmpty
        case 2: return isFree || discountedPrice > 0
        case 3: return pickupEnd > pickupStart
        default: return true
        }
    }

    // MARK: - Post
    private func postListing() async {
        guard let user = auth.currentUser else { return }
        isPosting = true
        errorMessage = nil
        let listing = Listing(
            id: "",
            restaurantId: user.id,
            restaurantName: user.name,
            restaurantLogoURL: nil,
            title: title,
            description: description,
            category: category,
            imageURLs: [],
            originalPrice: originalPrice,
            discountedPrice: isFree ? 0 : discountedPrice,
            isFree: isFree,
            quantity: quantity,
            quantityClaimed: 0,
            pickupStart: pickupStart,
            pickupEnd: pickupEnd,
            status: .active,
            latitude: 37.7749,
            longitude: -122.4194,
            address: "Restaurant Address",
            distanceMeters: nil,
            createdAt: Date(),
            tags: []
        )
        do {
            try await listingService.createListing(listing)
            isPosting = false
            Haptics.notification(.success)
            showSuccess = true
        } catch {
            errorMessage = error.localizedDescription
            isPosting = false
        }
    }

    private func stepHeader(title: String, subtitle: String) -> some View {
        VStack(spacing: 6) {
            Text(title).font(RFont.title2).foregroundColor(.rTextPrimary)
            Text(subtitle).font(RFont.subheadline).foregroundColor(.rTextSecondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private var postSuccessView: some View {
        VStack(spacing: RSpace.xl) {
            Spacer()
            ZStack {
                Circle().fill(Color.rOlive).frame(width: 120, height: 120)
                Text("🚀").font(.system(size: 56))
            }
            VStack(spacing: RSpace.xs) {
                Text("Listing Posted!").font(RFont.largeTitle).foregroundColor(.rTextPrimary)
                Text("Customers nearby can now see and claim your food.").font(RFont.body).foregroundColor(.rTextSecondary).multilineTextAlignment(.center)
            }
            RPrimaryButton("Back to Dashboard", icon: "house.fill") { dismiss() }
                .padding(.horizontal, RSpace.lg)
            Spacer()
        }
        .background(Color.rBackground.ignoresSafeArea())
        .onAppear { Haptics.notification(.success) }
    }
}

// MARK: - Manage Listing
struct ManageListingView: View {
    let listing: Listing
    @StateObject private var listingService = ListingService.shared
    @State private var showDeleteConfirm = false
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: RSpace.lg) {
                    ListingCard(listing: listing)

                    VStack(spacing: RSpace.sm) {
                        RPrimaryButton("Mark as Ready") { }
                        RSecondaryButton("Edit Listing", icon: "pencil") { }
                        Button(action: { showDeleteConfirm = true }) {
                            Text("Delete Listing")
                                .font(RFont.headline)
                                .foregroundColor(.rError)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(Color.rError.opacity(0.08))
                                .clipShape(RoundedRectangle(cornerRadius: RRadius.md))
                        }
                    }
                    .padding(.horizontal, RSpace.lg)
                }
                .padding(RSpace.lg)
            }
            .navigationTitle("Manage Listing")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
            .confirmationDialog("Delete this listing?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    Task {
                        try? await listingService.deleteListing(id: listing.id)
                        dismiss()
                    }
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }
}
