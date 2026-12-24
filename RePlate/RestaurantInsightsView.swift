//
//  RestaurantInsightsView.swift
//  RePlate
//
//  Created by Jyotika Sadani on 5/30/26.
//  Analytics & impact dashboard for restaurant accounts.
//

import SwiftUI
import Charts

struct RestaurantInsightsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selectedPeriod = 0 // 0 = This Week, 1 = This Month
    @State private var orders: [Impact.Row] = []

    // MARK: Figures, all from completed orders
    private var periodStart: Date {
        let today = Calendar.current.startOfDay(for: Date())
        return Calendar.current.date(byAdding: .day, value: selectedPeriod == 0 ? -6 : -27, to: today) ?? today
    }
    private var inPeriod: [Impact.Row] { orders.filter { $0.createdAt >= periodStart } }
    private var totals: Impact { Impact.total(inPeriod) }

    /// Seven days, or four weeks, oldest first.
    private var chartData: [(day: String, meals: Int)] {
        let cal = Calendar.current
        let step = selectedPeriod == 0 ? 1 : 7
        let count = selectedPeriod == 0 ? 7 : 4
        let format = DateFormatter()
        format.dateFormat = selectedPeriod == 0 ? "EEE" : "MMM d"
        return (0..<count).map { index in
            let from = cal.date(byAdding: .day, value: index * step, to: periodStart) ?? periodStart
            let to = cal.date(byAdding: .day, value: step, to: from) ?? from
            let meals = inPeriod.filter { $0.createdAt >= from && $0.createdAt < to }.reduce(0) { $0 + $1.quantity }
            return (format.string(from: from), meals)
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                header
                mainContent
            }
            .padding(.bottom, 100)
        }
        .oliveScreen()
        .task { orders = await Impact.restaurantRows() }
    }

    // MARK: - Header
    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            OliveIconButton(icon: "xmark", label: "Close") { dismiss() }
                .padding(.horizontal, 20)
                .padding(.top, 16)
            OliveHeader(title: "Insights", caption: "Your impact and performance") {
                ShareLink(item: shareText) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundColor(Theme.Colors.label)
                        .frame(width: 44, height: 44)
                        .background(Theme.Colors.creamCard, in: Circle())
                }
                .accessibilityLabel("Share report")
            }
            OliveSegmented(options: ["This Week", "This Month"], selection: $selectedPeriod)
                .padding(.horizontal, 20)
        }
    }

    private var periodName: String { selectedPeriod == 0 ? "last 7 days" : "last 28 days" }

    private var shareText: String {
        "Olive, \(periodName): \(totals.meals) meals rescued, $\(String(format: "%.2f", totals.money)) earned, about \(Int(totals.co2)) kg CO₂ avoided."
    }

    private var salesCSV: String {
        "Date,Meals,Revenue\n" + inPeriod.map {
            "\(ISO8601DateFormatter().string(from: $0.createdAt)),\($0.quantity),\(String(format: "%.2f", $0.totalAmount))"
        }.joined(separator: "\n")
    }

    // MARK: - Main Content
    private var mainContent: some View {
        VStack(spacing: 24) {
            chartCard
            statsGrid
            ShareLink(item: salesCSV, subject: Text("Olive sales")) {
                Label("Export sales (CSV)", systemImage: "tablecells")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Theme.Colors.primaryLight)
                    .frame(minHeight: 44)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 36)
    }

    // MARK: - Chart Card
    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(totals.meals)")
                    .font(.system(size: 32, weight: .heavy))
                    .foregroundColor(Theme.Colors.label)
                Text("Meals rescued, \(periodName)")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Theme.Colors.secondaryLabel)
            }

            Chart {
                ForEach(chartData, id: \.day) { point in
                    BarMark(
                        x: .value("Day", point.day),
                        y: .value("Meals", point.meals)
                    )
                    .foregroundStyle(Theme.Colors.primary)
                    .cornerRadius(6)
                }
            }
            .chartYScale(domain: 0...max(5, chartData.map(\.meals).max() ?? 0))
            .chartXAxis {
                AxisMarks(values: .automatic) { _ in
                    AxisValueLabel()
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Theme.Colors.secondaryLabel)
                }
            }
            .frame(height: 140)
        }
        .padding(20)
        .background(Theme.Colors.creamCard)
        .clipShape(RoundedRectangle(cornerRadius: 26))
        .shadow(color: Color.black.opacity(0.08), radius: 16, y: 6)
    }

    // MARK: - Stats Grid
    private var statsGrid: some View {
        LazyVGrid(
            columns: [GridItem(.flexible()), GridItem(.flexible())],
            spacing: 14
        ) {
            insightStatCell(icon: "bag.fill", value: "\(totals.meals)", label: "Meals Saved", accent: false)
            insightStatCell(icon: "dollarsign.circle.fill", value: String(format: "$%.0f", totals.money), label: "Revenue", accent: true)
            insightStatCell(icon: "leaf.fill", value: "\(Int(totals.co2))kg", label: "CO₂ (est.)", accent: false)
            insightStatCell(icon: "checkmark.circle.fill", value: "\(totals.pickups)", label: "Pickups", accent: true)
        }
    }

    private func insightStatCell(
        icon: String, value: String, label: String, accent: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(
                            accent
                                ? Theme.Colors.accent.opacity(0.35)
                                : Theme.Colors.primary.opacity(0.12)
                        )
                        .frame(width: 36, height: 36)
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(
                            accent
                                ? Theme.Colors.primary
                                : Theme.Colors.primary
                        )
                }
                Spacer()
                Text(label.uppercased())
                    .font(.system(size: 8, weight: .bold))
                    .foregroundColor(Theme.Colors.secondaryLabel)
                    .tracking(0.4)
                    .multilineTextAlignment(.trailing)
            }
            Text(value)
                .font(.system(size: 22, weight: .heavy))
                .foregroundColor(Theme.Colors.label)
        }
        .padding(16)
        .background(Theme.Colors.creamCard)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .shadow(color: Color.black.opacity(0.06), radius: 10, y: 3)
    }
}
