//
//  PaymentMethodsView.swift
//  RePlate
//
//  SECURITY: No card data is stored or handled by the app.
//  Cards are entered in Stripe's payment sheet at checkout.
//

import SwiftUI

struct PaymentMethodsView: View {
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                Image(systemName: "lock.shield")
                    .font(.system(size: 44))
                    .foregroundColor(Theme.Colors.primary)
                Text("You pay at checkout")
                    .font(Theme.display(24, .semibold))
                    .foregroundColor(Theme.Colors.label)
                Text("When you reserve a paid item, Stripe asks for your card securely. Olive never sees or stores your card number.")
                    .font(.system(size: 16))
                    .foregroundColor(Theme.Colors.secondaryLabel)
                    .multilineTextAlignment(.center)
            }
            .padding(32)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.Colors.pageBackground)
            .navigationTitle("Payment Methods")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
