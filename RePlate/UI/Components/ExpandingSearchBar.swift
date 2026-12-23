import SwiftUI

// Spring-expanding search bar — equivalent of Bencho Seek.
// Collapses to a 44pt circle icon; springs open to a full pill with text field.
struct ExpandingSearchBar: View {
    let placeholder: String
    let onSearch: (String) -> Void

    @State private var text     = ""
    @State private var expanded = false
    @FocusState private var focused: Bool

    private let h: CGFloat = 44

    var body: some View {
        HStack(spacing: 0) {
            // Magnifier — tap to expand/collapse
            Button {
                withAnimation(.spring(response: 0.38, dampingFraction: 0.72)) {
                    if expanded {
                        expanded = false
                        focused  = false
                        text     = ""
                    } else {
                        expanded = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { focused = true }
                    }
                }
                Haptics.impact(.light)
            } label: {
                ZStack {
                    if !expanded {
                        Circle()
                            .fill(Color.rCard)
                            .rShadow()
                            .frame(width: h, height: h)
                    }
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(expanded ? .rOlive : .rTextSecondary)
                        .frame(width: h, height: h)
                }
            }
            .buttonStyle(.plain)

            if expanded {
                TextField(placeholder, text: $text)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(.rTextPrimary)
                    .focused($focused)
                    .submitLabel(.search)
                    .onSubmit { onSearch(text) }
                    .transition(.move(edge: .leading).combined(with: .opacity))

                if !text.isEmpty {
                    Button {
                        text = ""
                        Haptics.impact(.light)
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 15))
                            .foregroundColor(.rTextSecondary)
                    }
                    .buttonStyle(.plain)
                    .padding(.trailing, 10)
                    .transition(.opacity.combined(with: .scale))
                }
            }
        }
        .frame(height: h)
        .padding(.horizontal, expanded ? 4 : 0)
        .background(
            Capsule()
                .fill(expanded ? Color.rCard : Color.clear)
                .shadow(color: expanded ? Color.black.opacity(0.07) : .clear, radius: 8, y: 2)
        )
        .animation(.spring(response: 0.38, dampingFraction: 0.72), value: expanded)
    }
}
