//
//  OliveComponents.swift
//  RePlate
//
//  Screen pieces taken from the Lovable design ("Olive Mobile App"): flat page colour,
//  large light titles, photo-first food cards, rounded list cards.
//

import SwiftUI

// MARK: - Headings

/// The top of every tab: a quiet line, then the screen's title set large and light.
struct OliveHeader<Trailing: View>: View {
    let title: String
    var caption: String? = nil
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                if let caption {
                    Text(caption)
                        .font(.system(size: 15))
                        .foregroundColor(Theme.Colors.secondaryLabel)
                }
                Text(title)
                    .font(Theme.display(34))
                    .tracking(-0.5)
                    .foregroundColor(Theme.Colors.label)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
            }
            Spacer(minLength: 8)
            trailing
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 12)
    }
}

extension OliveHeader where Trailing == EmptyView {
    init(title: String, caption: String? = nil) {
        self.init(title: title, caption: caption) { EmptyView() }
    }
}

/// Keeps a tab's scrolled content from showing through the status bar.
extension View {
    func oliveScreen() -> some View {
        background(Theme.Colors.pageBackground.ignoresSafeArea())
            .overlay(alignment: .top) {
                Theme.Colors.pageBackground
                    .frame(height: 0)
                    .ignoresSafeArea(edges: .top)
            }
    }

    func oliveCard(radius: CGFloat = 26) -> some View {
        background(Theme.Colors.creamCard, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}

struct OliveSectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(Theme.display(22, .semibold))
            .foregroundColor(Theme.Colors.label)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.top, 32)
            .padding(.bottom, 12)
            .accessibilityAddTraits(.isHeader)
    }
}

/// A round 44-point button for the corner of a header.
struct OliveIconButton: View {
    let icon: String
    let label: String
    var badge: Bool = false
    let action: () -> Void

    var body: some View {
        Button {
            hapticFeedback(.light)
            action()
        } label: {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .medium))
                .foregroundColor(Theme.Colors.label)
                .frame(width: 44, height: 44)
                .background(Theme.Colors.creamCard, in: Circle())
                .overlay(alignment: .topTrailing) {
                    if badge {
                        Circle().fill(Theme.Colors.primary).frame(width: 10, height: 10)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

// MARK: - Controls

struct OliveChip: View {
    let label: String
    var selected: Bool = false
    let action: () -> Void

    var body: some View {
        Button {
            hapticFeedback(.light)
            action()
        } label: {
            Text(label)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(selected ? .white : Theme.Colors.label)
                .padding(.horizontal, 16)
                .frame(minWidth: 44, minHeight: 44)
                .background(selected ? Theme.Colors.primary : Theme.Colors.creamCard, in: Capsule())
                .overlay(Capsule().stroke(selected ? .clear : Theme.Colors.border, lineWidth: 0.5))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct OliveSegmented: View {
    let options: [String]
    @Binding var selection: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options.indices, id: \.self) { index in
                Button {
                    hapticFeedback(.light)
                    withAnimation(Theme.Animation.spring) { selection = index }
                } label: {
                    Text(options[index])
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(selection == index ? Theme.Colors.label : Theme.Colors.secondaryLabel)
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .background(selection == index ? Theme.Colors.creamCard : .clear, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selection == index ? .isSelected : [])
            }
        }
        .padding(4)
        .background(Theme.Colors.sand.opacity(0.7), in: Capsule())
    }
}

/// The large olive capsule used for a screen's main action.
struct OliveButton: View {
    let title: String
    var enabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button {
            hapticFeedback(.medium)
            action()
        } label: {
            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(enabled ? .white : Theme.Colors.secondaryLabel)
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(enabled ? Theme.Colors.primary : Theme.Colors.sand, in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}

// MARK: - Food

struct OlivePhoto: View {
    let url: String?
    var icon: String = "photo"
    var iconSize: CGFloat = 28
    /// Raises the placeholder icon when words are laid over the lower half.
    var iconLift: CGFloat = 0

    var body: some View {
        // The colour sets the size, so a wide picture can't stretch the layout around it.
        Theme.Colors.sand
            .overlay {
                AsyncImage(url: URL(string: url ?? "")) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                    } else {
                        Image(systemName: icon)
                            .font(.system(size: iconSize, weight: .light))
                            .foregroundColor(Theme.Colors.secondaryLabel.opacity(0.6))
                            .offset(y: -iconLift)
                    }
                }
            }
            .clipped()
    }
}

extension FoodListing {
    var priceText: String { isFree ? "Free" : String(format: "$%.2f", discountedPrice) }

    var offText: String? {
        if isFree { return "Free" }
        return discountPercentage > 0 ? "\(discountPercentage)% off" : nil
    }

    var pickupText: String {
        let time = Date.FormatStyle(date: .omitted, time: .shortened)
        return "\(pickupStartTime.formatted(time))–\(pickupEndTime.formatted(time))"
    }
}

/// A meal on Home: the photo is the card, with its name, price and pickup time laid over it.
struct OliveFoodCard: View {
    let listing: FoodListing
    var compact: Bool = false
    let onTap: () -> Void

    var body: some View {
        Button {
            hapticFeedback(.light)
            onTap()
        } label: {
            Color.clear
                .aspectRatio(compact ? 4.0 / 5.0 : 4.0 / 3.6, contentMode: .fit)
                .overlay { OlivePhoto(url: listing.imageURLs.first, icon: listing.category.icon, iconSize: compact ? 36 : 56,
                                      iconLift: compact ? 40 : 48) }
                .overlay {
                    LinearGradient(
                        stops: [.init(color: .clear, location: 0.35),
                                .init(color: Color(hex: "151515").opacity(0.82), location: 1)],
                        startPoint: .top, endPoint: .bottom
                    )
                }
                .overlay(alignment: .top) { badges }
                .overlay(alignment: .bottomLeading) { words }
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .padding(6)
                .oliveCard(radius: 34)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(listing.title), \(listing.priceText), \(listing.restaurantName)")
    }

    private var badges: some View {
        HStack(alignment: .top) {
            if let off = listing.offText {
                Text(off)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(Theme.Colors.onMint)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(Theme.Colors.mint, in: Capsule())
            }
            Spacer()
            if !compact {
                Text("\(listing.availableQuantity) left")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Color(hex: "151515"))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(.white.opacity(0.9), in: Capsule())
            }
        }
        .padding(12)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(listing.title)
                .font(Theme.display(compact ? 17 : 28, .semibold))
                .foregroundColor(.white)
                .multilineTextAlignment(.leading)
                .lineLimit(2)
            Text(compact ? listing.restaurantName : "\(listing.restaurantName) · \(listing.pickupText)")
                .font(.system(size: 13))
                .foregroundColor(.white.opacity(0.8))
                .lineLimit(1)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(listing.priceText)
                    .font(Theme.display(compact ? 17 : 22, .semibold))
                    .foregroundColor(.white)
                if !listing.isFree && listing.discountPercentage > 0 {
                    Text(String(format: "$%.2f", listing.originalPrice))
                        .font(.system(size: 13))
                        .strikethrough()
                        .foregroundColor(.white.opacity(0.7))
                }
            }
            .padding(.top, 6)
        }
        .padding(compact ? 12 : 16)
    }
}

/// One meal as a row: search results and a restaurant's own listings.
struct OliveListingRow: View {
    let listing: FoodListing
    let onTap: () -> Void

    var body: some View {
        Button {
            hapticFeedback(.light)
            onTap()
        } label: {
            HStack(spacing: 12) {
                OlivePhoto(url: listing.imageURLs.first, icon: listing.category.icon, iconSize: 20)
                    .frame(width: 56, height: 56)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(listing.title)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(Theme.Colors.label)
                        .lineLimit(1)
                    Text("\(listing.restaurantName) · \(listing.availableQuantity) left")
                        .font(.system(size: 13))
                        .foregroundColor(Theme.Colors.secondaryLabel)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                Text(listing.priceText)
                    .font(Theme.display(17, .semibold))
                    .foregroundColor(Theme.Colors.label)
            }
            .frame(minHeight: 72)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Lists

struct OliveStat: View {
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(Theme.display(28, .semibold))
                .monospacedDigit()
                .foregroundColor(Theme.Colors.label)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label)
                .font(.system(size: 13))
                .foregroundColor(Theme.Colors.secondaryLabel)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A settings-style row inside a card.
struct OliveRow: View {
    let icon: String
    let label: String
    var detail: String? = nil
    var destructive: Bool = false
    var action: (() -> Void)? = nil

    var body: some View {
        if let action {
            Button {
                hapticFeedback(.light)
                action()
            } label: { content }
            .buttonStyle(.plain)
        } else {
            content
        }
    }

    private var content: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundColor(destructive ? Theme.Colors.error : Theme.Colors.primaryLight)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 17))
                    .foregroundColor(destructive ? Theme.Colors.error : Theme.Colors.label)
                if let detail, !detail.isEmpty {
                    Text(detail)
                        .font(.system(size: 13))
                        .foregroundColor(Theme.Colors.secondaryLabel)
                }
            }
            Spacer(minLength: 8)
            if action != nil && !destructive {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Theme.Colors.tertiaryLabel)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(minHeight: 52)
        .contentShape(Rectangle())
    }
}

struct OliveDivider: View {
    var inset: CGFloat = 52
    var body: some View {
        Rectangle()
            .fill(Theme.Colors.border)
            .frame(height: 0.5)
            .padding(.leading, inset)
    }
}

struct OliveEmptyState: View {
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 8) {
            Text(title)
                .font(Theme.display(22, .semibold))
                .foregroundColor(Theme.Colors.label)
            Text(message)
                .font(.system(size: 15))
                .foregroundColor(Theme.Colors.secondaryLabel)
                .multilineTextAlignment(.center)
            if let actionTitle, let action {
                Button(actionTitle) {
                    hapticFeedback(.light)
                    action()
                }
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(Theme.Colors.primaryLight)
                .frame(minHeight: 44)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 40)
        .padding(.top, 48)
    }
}

// MARK: - Orders

extension Order.OrderStatus {
    var isLive: Bool { self == .pending || self == .confirmed || self == .ready }
}

struct OliveStatusPill: View {
    let status: Order.OrderStatus

    var body: some View {
        let strong = status == .pending || status == .ready
        Text(status == .ready ? "Ready" : status.rawValue)
            .font(.system(size: 13, weight: .bold))
            .foregroundColor(strong ? Theme.Colors.onMint : Theme.Colors.label)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .background(strong ? Theme.Colors.mint : Theme.Colors.sand, in: Capsule())
    }
}

/// One order as a row: what, who and when, with its status.
struct OliveOrderRow: View {
    let order: Order
    /// The restaurant for a customer, the customer for a restaurant.
    let who: String
    let onTap: () -> Void

    var body: some View {
        Button {
            hapticFeedback(.light)
            onTap()
        } label: {
            HStack(spacing: 12) {
                OlivePhoto(url: order.listing?.imageURLs.first, icon: "bag", iconSize: 20)
                    .frame(width: 56, height: 56)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(order.quantity) × \(order.listing?.title ?? "Surplus bag")")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(Theme.Colors.label)
                        .lineLimit(1)
                    Text("\(who) · \(order.pickupWindowStart.formatted(date: .omitted, time: .shortened))")
                        .font(.system(size: 13))
                        .foregroundColor(Theme.Colors.secondaryLabel)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                OliveStatusPill(status: order.status)
            }
            .frame(minHeight: 72)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Olive branch

/// The olive branch from the opening screen: flat shapes, no shading.
/// `whole` draws it tip to tip; otherwise it runs off the right edge.
struct OliveBranch: View {
    var whole: Bool = false
    @Environment(\.colorScheme) private var scheme

    private static let a = CGPoint(x: 420, y: 10), b = CGPoint(x: 300, y: 40)
    private static let c = CGPoint(x: 150, y: 150), d = CGPoint(x: 40, y: 400)

    // Where each leaf sits along the branch, which side it grows on, how long it is, and its shade.
    private static let leaves: [(t: CGFloat, side: CGFloat, length: CGFloat, alt: Bool)] = [
        (0.10, -1, 96, true), (0.16, 1, 104, false), (0.28, -1, 112, false),
        (0.36, 1, 118, true), (0.48, -1, 120, true), (0.58, 1, 116, false),
        (0.70, -1, 108, false), (0.80, 1, 100, true), (0.90, -1, 88, true)
    ]

    // Where each olive hangs, how far it drops, its size, shade and tilt.
    private static let olives: [(t: CGFloat, drop: CGFloat, r: CGFloat, alt: Bool, tilt: CGFloat)] = [
        (0.22, 58, 25, false, -12), (0.43, 74, 29, true, 10),
        (0.53, 44, 22, false, -6), (0.75, 62, 26, true, 14)
    ]

    var body: some View {
        Canvas { context, size in
            let dark = scheme == .dark
            let stem = Color(hex: dark ? "cbc9ad" : "151515")
            let leaf = Color(hex: "656839")
            let leafAlt = Color(hex: dark ? "8fb3a6" : "bddbd0")
            let olive = Color(hex: dark ? "cbc9ad" : "656839")
            let oliveAlt = Color(hex: dark ? "9a9d5c" : "151515")
            let shine = Color(hex: dark ? "f7f8f1" : "e6e8da")

            let box = whole ? CGRect(x: -20, y: -50, width: 470, height: 530)
                            : CGRect(x: 0, y: 0, width: 390, height: 460)
            let scale = min(size.width / box.width, size.height / box.height)
            context.translateBy(x: (size.width - box.width * scale) / 2 - box.minX * scale,
                                y: (size.height - box.height * scale) / 2 - box.minY * scale)
            context.scaleBy(x: scale, y: scale)

            func drawLeaf(at point: CGPoint, angle: CGFloat, length l: CGFloat, width w: CGFloat, color: Color) {
                var path = Path()
                path.move(to: .zero)
                path.addCurve(to: CGPoint(x: l, y: 0),
                              control1: CGPoint(x: l * 0.3, y: -w), control2: CGPoint(x: l * 0.75, y: -w))
                path.addCurve(to: .zero,
                              control1: CGPoint(x: l * 0.75, y: w), control2: CGPoint(x: l * 0.3, y: w))
                let place = CGAffineTransform(translationX: point.x, y: point.y).rotated(by: angle)
                context.fill(path.applying(place), with: .color(color))
            }

            for item in Self.leaves {
                let spot = Self.along(item.t)
                drawLeaf(at: spot.point, angle: spot.angle + item.side * 48 * .pi / 180,
                         length: item.length, width: item.length * 0.2, color: item.alt ? leafAlt : leaf)
            }
            let end = Self.along(1)
            drawLeaf(at: end.point, angle: end.angle, length: 84, width: 16, color: leaf)

            var branch = Path()
            branch.move(to: Self.a)
            branch.addCurve(to: Self.d, control1: Self.b, control2: Self.c)
            context.stroke(branch, with: .color(stem), style: StrokeStyle(lineWidth: 5, lineCap: .round))

            for item in Self.olives {
                let p = Self.along(item.t).point
                let cy = p.y + item.drop
                var hang = Path()
                hang.move(to: p)
                hang.addLine(to: CGPoint(x: p.x, y: cy - item.r))
                context.stroke(hang, with: .color(stem), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))

                let tilt = CGAffineTransform(translationX: p.x, y: cy)
                    .rotated(by: item.tilt * .pi / 180)
                    .translatedBy(x: -p.x, y: -cy)
                let body = Path(ellipseIn: CGRect(x: p.x - item.r * 0.78, y: cy - item.r,
                                                  width: item.r * 1.56, height: item.r * 2))
                context.fill(body.applying(tilt), with: .color(item.alt ? oliveAlt : olive))
                let glint = Path(ellipseIn: CGRect(x: p.x - item.r * 0.46, y: cy - item.r * 0.64,
                                                   width: item.r * 0.32, height: item.r * 0.52))
                context.fill(glint.applying(tilt), with: .color(shine.opacity(0.55)))
            }
        }
        .accessibilityHidden(true)
    }

    /// A point on the branch's curve and the direction the branch runs there.
    private static func along(_ t: CGFloat) -> (point: CGPoint, angle: CGFloat) {
        let u = 1 - t
        func value(_ p0: CGFloat, _ p1: CGFloat, _ p2: CGFloat, _ p3: CGFloat) -> CGFloat {
            u * u * u * p0 + 3 * u * u * t * p1 + 3 * u * t * t * p2 + t * t * t * p3
        }
        func slope(_ p0: CGFloat, _ p1: CGFloat, _ p2: CGFloat, _ p3: CGFloat) -> CGFloat {
            3 * u * u * (p1 - p0) + 6 * u * t * (p2 - p1) + 3 * t * t * (p3 - p2)
        }
        let point = CGPoint(x: value(a.x, b.x, c.x, d.x), y: value(a.y, b.y, c.y, d.y))
        return (point, atan2(slope(a.y, b.y, c.y, d.y), slope(a.x, b.x, c.x, d.x)))
    }
}
