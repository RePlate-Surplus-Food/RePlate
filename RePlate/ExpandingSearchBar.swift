//
//  ExpandingSearchBar.swift
//  RePlate
//
//  SwiftUI equivalent of the Bencho Seek/Search component:
//  a 48pt circle icon that springs open into a full pill with text field.
//  Lens icon stays anchored at left inset throughout.
//

import SwiftUI

struct ExpandingSearchBar: View {
    let placeholder: String
    let onSearch: (String) -> Void

    @State private var text     = ""
    @State private var expanded = false
    @FocusState private var focused: Bool

    private let collapsedSize: CGFloat = 44
    private let expandedHeight: CGFloat = 44

    var body: some View {
        HStack(spacing: 0) {
            // Lens icon — always visible, tap collapses when expanded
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
                hapticFeedback(.light)
            } label: {
                ZStack {
                    if !expanded {
                        // Collapsed: circle background
                        Circle()
                            .fill(Theme.Colors.creamCard)
                            .shadow(color: Color.black.opacity(0.08), radius: 6, y: 2)
                            .frame(width: collapsedSize, height: collapsedSize)
                    }
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(expanded ? Theme.Colors.primary : Theme.Colors.secondaryLabel)
                        .frame(width: collapsedSize, height: expandedHeight)
                }
            }
            .buttonStyle(.plain)

            if expanded {
                TextField(placeholder, text: $text)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(Theme.Colors.label)
                    .focused($focused)
                    .submitLabel(.search)
                    .onSubmit { onSearch(text) }
                    .transition(.move(edge: .leading).combined(with: .opacity))

                if !text.isEmpty {
                    Button {
                        text = ""
                        hapticFeedback(.light)
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 15))
                            .foregroundColor(Theme.Colors.secondaryLabel)
                    }
                    .buttonStyle(.plain)
                    .padding(.trailing, 10)
                    .transition(.opacity.combined(with: .scale))
                }
            }
        }
        .frame(height: expandedHeight)
        .padding(.horizontal, expanded ? 4 : 0)
        .background(
            Capsule()
                .fill(expanded ? Theme.Colors.creamCard : Color.clear)
                .shadow(
                    color: expanded ? Color.black.opacity(0.08) : Color.clear,
                    radius: 8, y: 2
                )
        )
        .animation(.spring(response: 0.38, dampingFraction: 0.72), value: expanded)
        .onTapGesture {
            if !expanded {
                withAnimation(.spring(response: 0.38, dampingFraction: 0.72)) { expanded = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { focused = true }
            }
        }
    }
}
