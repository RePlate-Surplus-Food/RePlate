import SwiftUI

// Star rating with lift + magnify on hover — equivalent of Bencho PeekRating.
struct PeekRating: View {
    @Binding var value: Int
    var count: Int   = 5
    var size: CGFloat = 28

    @State private var hoverIndex: Int? = nil

    var body: some View {
        HStack(spacing: 6) {
            ForEach(1...count, id: \.self) { i in
                starView(for: i)
            }
        }
    }

    private func starView(for index: Int) -> some View {
        let isFilled  = index <= (hoverIndex ?? value)
        let isHovered = hoverIndex == index

        return Image(systemName: isFilled ? "star.fill" : "star")
            .font(.system(size: size, weight: .semibold))
            .foregroundColor(isFilled ? .rOlive : .rTextSecondary.opacity(0.35))
            .scaleEffect(isHovered ? 1.35 : 1.0)
            .offset(y: isHovered ? -5 : 0)
            .shadow(color: isHovered ? Color.rOlive.opacity(0.35) : .clear, radius: 8, y: 3)
            .animation(.spring(response: 0.28, dampingFraction: 0.6), value: isHovered)
            .animation(.spring(response: 0.28, dampingFraction: 0.6), value: isFilled)
            .contentShape(Rectangle().size(CGSize(width: size + 8, height: size + 16)))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if hoverIndex != index {
                            hoverIndex = index
                            Haptics.impact(.light)
                        }
                    }
                    .onEnded { _ in
                        value      = index
                        hoverIndex = nil
                        Haptics.impact(.medium)
                    }
            )
    }
}
