//
//  BudgetSplitView.swift
//  BuildLedger
//
//  Screen 16 — Budget by Room. Per-room/stage limits vs committed spend, flagging
//  overruns before they bite. Buttons 'Set Limit' / 'Compare'. Tab root for Budget.
//

import SwiftUI

struct BudgetSplitView: View {
    @EnvironmentObject private var store: ProjectStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme

    @State private var showAdd = false
    @State private var editing: BudgetLimit?
    @State private var showCompare = false
    @State private var toast = false
    @State private var toastMsg = ""

    private func spent(_ l: BudgetLimit) -> Double {
        if let rid = l.roomId { return store.roomSpend(rid) }
        return l.spent
    }
    private var totalLimits: Double { store.data.limits.reduce(0) { $0 + $1.limit } }

    var body: some View {
        BLScreen(
            title: "Budget by Room",
            primary: BLAction(title: "Set Limit", icon: "plus") { showAdd = true },
            secondary: BLAction(title: showCompare ? "Hide Compare" : "Compare", icon: "chart.bar.xaxis") {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { showCompare.toggle() }
            }
        ) {
            // Total budget
            BLCard(accent: store.isOverBudget ? BLColor.danger : BLColor.safety) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("TOTAL BUDGET").font(BLFont.label(10)).tracking(1)
                                .foregroundColor(BLColor.secondaryText(scheme))
                            Text(settings.money(store.totalBudget)).font(BLFont.title(24))
                                .foregroundColor(BLColor.primaryText(scheme))
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("Allocated").font(BLFont.caption(11)).foregroundColor(BLColor.secondaryText(scheme))
                            Text(settings.money(totalLimits)).font(BLFont.headline(16))
                                .foregroundColor(totalLimits > store.totalBudget ? BLColor.danger : BLColor.success)
                        }
                    }
                    BLProgressBar(value: store.budgetUsedFraction,
                                  tint: store.isOverBudget ? BLColor.danger : BLColor.safety)
                    Text("\(settings.money(store.committedSpend)) committed · \(settings.money(store.budgetRemaining)) remaining")
                        .font(BLFont.caption(12)).foregroundColor(BLColor.secondaryText(scheme))
                }
            }

            if showCompare && !store.data.limits.isEmpty { compareCard }

            BLSectionHeader(title: "Limits", systemImage: "slider.horizontal.below.rectangle")
            if store.data.limits.isEmpty {
                BLEmptyState(icon: "chart.pie", title: "No limits set",
                             message: "Set a limit per room or stage to catch overruns early.")
            } else {
                ForEach(store.data.limits) { limit in limitCard(limit) }
            }
        }
        .sheet(isPresented: $showAdd) {
            LimitEditSheet(rooms: store.data.rooms, currency: settings.currencyCode) {
                store.addLimit($0); toastMsg = "Limit set"; toast = true
            }
        }
        .sheet(item: $editing) { l in
            LimitEditSheet(limit: l, rooms: store.data.rooms, currency: settings.currencyCode) {
                store.updateLimit($0); toastMsg = "Limit updated"; toast = true
            }
        }
        .blToast(isShown: $toast, message: toastMsg)
    }

    private var compareCard: some View {
        BLCard(accent: BLColor.info) {
            VStack(alignment: .leading, spacing: 10) {
                BLSectionHeader(title: "Limit vs Spend", systemImage: "chart.bar.xaxis")
                BLBarChart(
                    data: store.data.limits.map { ($0.name, $0.limit, spent($0)) },
                    tint: BLColor.safety, secondaryTint: BLColor.danger)
                    .frame(height: 150)
                HStack(spacing: 16) {
                    legend(BLColor.safety, "Limit")
                    legend(BLColor.danger, "Spent")
                }
            }
        }
        .transition(.scale.combined(with: .opacity))
    }

    private func legend(_ c: Color, _ t: String) -> some View {
        HStack(spacing: 5) {
            RoundedRectangle(cornerRadius: 2).fill(c).frame(width: 12, height: 12)
            Text(t).font(BLFont.caption(11)).foregroundColor(BLColor.secondaryText(scheme))
        }
    }

    private func limitCard(_ limit: BudgetLimit) -> some View {
        let s = spent(limit)
        let frac = limit.limit <= 0 ? 0 : s / limit.limit
        let over = s > limit.limit
        return BLCard(padding: 14, accent: over ? BLColor.danger : BLColor.success) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(limit.name).font(BLFont.headline(16)).foregroundColor(BLColor.primaryText(scheme))
                    Spacer()
                    if over { BLChip(text: "Over", color: BLColor.danger, filled: true) }
                }
                BLProgressBar(value: frac, tint: over ? BLColor.danger : BLColor.success, height: 9)
                HStack {
                    Text("\(settings.money(s)) of \(settings.money(limit.limit))")
                        .font(BLFont.caption(12)).foregroundColor(BLColor.secondaryText(scheme))
                    Spacer()
                    Text(over ? "+\(settings.money(s - limit.limit))" : "\(Int(frac * 100))%")
                        .font(BLFont.caption(12)).foregroundColor(over ? BLColor.danger : BLColor.secondaryText(scheme))
                    Button { editing = limit } label: {
                        Image(systemName: "square.and.pencil").foregroundColor(BLColor.secondaryText(scheme))
                    }.padding(.leading, 6)
                    Button { withAnimation { store.deleteLimit(limit) } } label: {
                        Image(systemName: "trash").foregroundColor(BLColor.danger)
                    }
                }
            }
        }
    }
}

// MARK: - Editor

struct LimitEditSheet: View {
    @Environment(\.presentationMode) private var presentation
    @EnvironmentObject private var settings: AppSettings
    var limit: BudgetLimit?
    var rooms: [Room]
    var currency: String
    var onSave: (BudgetLimit) -> Void

    @State private var name = ""
    @State private var roomId: UUID?
    @State private var amount: Double = 0
    @State private var spent: Double = 0

    var body: some View {
        BLFormScaffold(
            title: limit == nil ? "Set Limit" : "Edit Limit",
            saveDisabled: name.trimmingCharacters(in: .whitespaces).isEmpty,
            onCancel: { presentation.wrappedValue.dismiss() },
            onSave: { save() }
        ) {
            BLTextRow(label: "Name", placeholder: "e.g. Kitchen / Rough work", text: $name, icon: "tag")
            BLRoomPicker(rooms: rooms, selection: $roomId)
            Text(roomId == nil
                 ? "Not linked to a room — track spend manually below."
                 : "Linked to a room — spend is read from that room's committed materials.")
                .font(BLFont.caption(11)).foregroundColor(BLColor.secondaryText(.dark))
            BLNumberField(label: "Limit", value: $amount, suffix: currency)
            if roomId == nil {
                BLNumberField(label: "Spent so far", value: $spent, suffix: currency)
            }
        }
        .onAppear {
            if let l = limit { name = l.name; roomId = l.roomId; amount = l.limit; spent = l.spent }
        }
    }

    private func save() {
        var l = limit ?? BudgetLimit(name: "", limit: 0)
        l.name = name.trimmingCharacters(in: .whitespaces)
        l.roomId = roomId; l.limit = amount; l.spent = roomId == nil ? spent : 0
        // default name from room if blank
        if l.name.isEmpty, let rid = roomId, let r = rooms.first(where: { $0.id == rid }) { l.name = r.name }
        onSave(l)
        presentation.wrappedValue.dismiss()
    }
}
