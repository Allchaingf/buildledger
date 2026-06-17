//
//  CostAnalyticsView.swift
//  BuildLedger
//
//  Screen 9 — Cost Trends. Plan vs actual, most expensive rooms, material overrun.
//  Buttons 'View Variance' / 'Filter'.
//

import SwiftUI

struct CostAnalyticsView: View {
    @EnvironmentObject private var store: ProjectStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme

    @State private var showVariance = false
    @State private var filterStatus: MaterialStatus? = nil
    @State private var showFilter = false

    private var materials: [Material] {
        filterStatus == nil ? store.data.materials : store.data.materials.filter { $0.status == filterStatus }
    }
    private var roomCosts: [(Room, Double)] {
        store.data.rooms.map { room -> (Room, Double) in
            let cost = store.data.materials
                .filter { $0.roomId == room.id }
                .reduce(0) { $0 + $1.lineTotal }
            return (room, cost)
        }
        .sorted { $0.1 > $1.1 }
    }

    var body: some View {
        BLScreen(
            title: "Cost Trends",
            primary: BLAction(title: showVariance ? "Hide Variance" : "View Variance", icon: "arrow.up.arrow.down") {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { showVariance.toggle() }
            },
            secondary: BLAction(title: "Filter", icon: "line.horizontal.3.decrease.circle") {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { showFilter.toggle() }
            }
        ) {
            if showFilter { filterBar }

            // Plan vs actual
            BLCard(accent: store.isOverBudget ? BLColor.danger : BLColor.success) {
                VStack(alignment: .leading, spacing: 12) {
                    BLSectionHeader(title: "Plan vs Actual", systemImage: "chart.bar.doc.horizontal")
                    costRow("Budget (plan)", store.totalBudget, BLColor.info)
                    costRow("Forecast", store.forecastSpend, BLColor.safety)
                    costRow("Committed (actual)", store.committedSpend, BLColor.success)
                    Divider().background(BLColor.hairline(scheme))
                    let variance = store.totalBudget - store.forecastSpend
                    HStack {
                        Text("VARIANCE").font(BLFont.label(11)).tracking(1).foregroundColor(BLColor.secondaryText(scheme))
                        Spacer()
                        Text("\(variance >= 0 ? "+" : "")\(settings.money(variance))")
                            .font(BLFont.title(20)).foregroundColor(variance >= 0 ? BLColor.success : BLColor.danger)
                    }
                }
            }

            if showVariance { varianceCard }

            // Most expensive rooms
            if !roomCosts.isEmpty {
                BLCard(accent: BLColor.safety) {
                    VStack(alignment: .leading, spacing: 10) {
                        BLSectionHeader(title: "Cost by room", systemImage: "house.fill")
                        BLBarChart(data: roomCosts.map { ($0.0.name, $0.1, nil) }, tint: BLColor.safety)
                            .frame(height: 150)
                        if let top = roomCosts.first, top.1 > 0 {
                            Text("Most expensive: \(top.0.name) at \(settings.money(top.1))")
                                .font(BLFont.caption(12)).foregroundColor(BLColor.secondaryText(scheme))
                        }
                    }
                }
            }

            // Material breakdown
            BLCard {
                VStack(alignment: .leading, spacing: 10) {
                    BLSectionHeader(title: "Materials\(filterStatus != nil ? " · \(filterStatus!.label)" : "")",
                                    systemImage: "shippingbox.fill")
                    let total = materials.reduce(0) { $0 + $1.lineTotal }
                    ForEach(materials.sorted { $0.lineTotal > $1.lineTotal }.prefix(6)) { m in
                        HStack {
                            Circle().fill(m.status.color).frame(width: 8, height: 8)
                            Text(m.name).font(BLFont.body(13)).foregroundColor(BLColor.primaryText(scheme)).lineLimit(1)
                            Spacer()
                            Text(settings.money(m.lineTotal)).font(BLFont.mono(13))
                                .foregroundColor(BLColor.secondaryText(scheme))
                        }
                    }
                    if materials.isEmpty {
                        Text("No materials for this filter.").font(BLFont.caption(12))
                            .foregroundColor(BLColor.secondaryText(scheme))
                    } else {
                        Divider().background(BLColor.hairline(scheme))
                        HStack {
                            Text("Subtotal").font(BLFont.headline(14)).foregroundColor(BLColor.primaryText(scheme))
                            Spacer()
                            Text(settings.money(total)).font(BLFont.mono(15)).foregroundColor(BLColor.safety)
                        }
                    }
                }
            }
        }
    }

    private var varianceCard: some View {
        BLCard(accent: BLColor.info) {
            VStack(alignment: .leading, spacing: 10) {
                BLSectionHeader(title: "Room variance (spend vs limit)", systemImage: "arrow.up.arrow.down")
                ForEach(store.data.limits) { limit in
                    let spent = limit.roomId != nil ? store.roomSpend(limit.roomId!) : limit.spent
                    let variance = limit.limit - spent
                    HStack {
                        Text(limit.name).font(BLFont.body(13)).foregroundColor(BLColor.primaryText(scheme))
                        Spacer()
                        Text("\(variance >= 0 ? "+" : "")\(settings.money(variance))")
                            .font(BLFont.mono(13)).foregroundColor(variance >= 0 ? BLColor.success : BLColor.danger)
                    }
                }
                if store.data.limits.isEmpty {
                    Text("Set budget limits to see variance.").font(BLFont.caption(12))
                        .foregroundColor(BLColor.secondaryText(scheme))
                }
            }
        }
        .transition(.scale.combined(with: .opacity))
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                pill("All", on: filterStatus == nil) { filterStatus = nil }
                ForEach(MaterialStatus.allCases) { s in
                    pill(s.label, on: filterStatus == s) { filterStatus = s }
                }
            }
        }.transition(.move(edge: .top).combined(with: .opacity))
    }

    private func pill(_ text: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button { withAnimation { action() } } label: {
            Text(text).font(BLFont.caption(13))
                .foregroundColor(on ? BLColor.graphite : BLColor.primaryText(scheme))
                .padding(.vertical, 8).padding(.horizontal, 14)
                .background(Capsule().fill(on ? BLColor.safety : BLColor.cardAlt(scheme)))
        }
    }

    private func costRow(_ label: String, _ value: Double, _ tint: Color) -> some View {
        HStack {
            Text(label).font(BLFont.body(14)).foregroundColor(BLColor.secondaryText(scheme))
            Spacer()
            Text(settings.money(value)).font(BLFont.mono(15)).foregroundColor(tint)
        }
    }
}
