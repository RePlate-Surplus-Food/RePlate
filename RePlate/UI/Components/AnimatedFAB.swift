import SwiftUI

// Spring-animated pill FAB — equivalent of Bencho CreateMenu.
// Presses in with spring, label visible, olive background.
struct AnimatedFAB: View {
    let icon: String
    let label: String
    let action: () -> Void

    @State private var pressed = false

    var body: some View {
        Button { action() } label: {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .bold))
                Text(label)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
            }
            .foregroundColor(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(
                Capsule()
                    .fill(Color.rOlive)
                    .shadow(color: Color.rOlive.opacity(0.40), radius: 12, x: 0, y: 6)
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
