//
//  PeekRating.swift
//  RePlate
//
//  SwiftUI equivalent of the Bencho PeekRating component:
//  stars lift + magnify on hover/tap with spring physics.
//  Filled stars show in olive, empty in a muted cream tint.
//

import SwiftUI

struct PeekRating: View {
    @Binding var value: Int
    var count: Int = 5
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
            .foregroundColor(isFilled ? Theme.Colors.primary : Theme.Colors.secondaryLabel.opacity(0.4))
            .scaleEffect(isHovered ? 1.35 : 1.0)
            .offset(y: isHovered ? -5 : 0)
            .shadow(
                color: isHovered ? Theme.Colors.primary.opacity(0.35) : .clear,
                radius: isHovered ? 8 : 0, y: 3
            )
            .animation(.spring(response: 0.28, dampingFraction: 0.6), value: isHovered)
            .animation(.spring(response: 0.28, dampingFraction: 0.6), value: isFilled)
            .contentShape(Rectangle().size(CGSize(width: size + 8, height: size + 16)))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if hoverIndex != index {
                            hoverIndex = index
                            hapticFeedback(.light)
                        }
                    }
                    .onEnded { _ in
                        value      = index
                        hoverIndex = nil
                        hapticFeedback(.medium)
                    }
            )
    }
}

#Preview {
    struct Preview: View {
        @State var r = 3
        var body: some View {
            PeekRating(value: $r)
                .padding()
                .background(Theme.Colors.pageBackground)
        }
    }
    return Preview()
}
