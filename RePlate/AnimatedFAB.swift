//
//  AnimatedFAB.swift
//  RePlate
//
//  SwiftUI equivalent of the Bencho CreateMenu component:
//  a pill that expands into a vertical list of options on tap,
//  with spring press → expand animation.
//

import SwiftUI

struct AnimatedFAB: View {
    let icon: String
    let label: String
    let action: () -> Void

    @State private var expanded = false
    @State private var pressed  = false

    var body: some View {
        Button {
            hapticFeedback(.medium)
            action()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .bold))
                    .rotationEffect(.degrees(expanded ? 45 : 0))
                    .animation(.spring(response: 0.3, dampingFraction: 0.65), value: expanded)
                Text(label)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .lineLimit(1)
            }
            .foregroundColor(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(
                Capsule()
                    .fill(Theme.Colors.primary)
                    .shadow(color: Theme.Colors.primary.opacity(0.4), radius: 12, x: 0, y: 6)
            )
        }
        .buttonStyle(.plain)
        .scaleEffect(pressed ? 0.93 : 1.0)
        .animation(.spring(response: 0.25, dampingFraction: 0.6), value: pressed)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in pressed = true }
                .onEnded   { _ in pressed = false }
        )
    }
}
