//
//  CostEstimateView.swift
//  BuildLedger
//
//  Screen 15 — Estimate Builder. Lines for labor and materials with subtotal,
//  surplus allowance, delivery and a total forecast vs budget.
//  Buttons 'Add Line' / 'Save Estimate'.
//

import SwiftUI

struct CostEstimateView: View {
    @EnvironmentObject private var store: ProjectStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme

    @State private var showAdd = false
    @State private var editing: EstimateLine?
    @State private var toast = false

    private var labor: Double { store.data.estimate.filter { $0.category == "Labor" }.reduce(0) { $0 + $1.lineTotal } }
    private var material: Double { store.data.estimate.filter { $0.category == "Material" }.reduce(0) { $0 + $1.lineTotal } }
    private var subtotal: Double { labor + material }
    private var surplusAmount: Double { material * store.data.estimateSurplus / 100 }
    private var total: Double { subtotal + surplusAmount + store.data.estimateDelivery }

    var body: some View {
        BLScreen(
            title: "Estimate Builder",
            primary: BLAction(title: "Add Line", icon: "plus") { showAdd = true },
            secondary: BLAction(title: "Save Estimate", icon: "tray.and.arrow.down.fill") {
                store.persist(); toast = true
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
        ) {
            summaryCard

            BLSectionHeader(title: "Lines", systemImage: "list.number")
            if store.data.estimate.isEmpty {
                BLEmptyState(icon: "doc.text.magnifyingglass", title: "No lines",
                             message: "Add labor and material lines to build the estimate.")
            } else {
                ForEach(store.data.estimate) { line in lineCard(line) }
            }
        }
        .sheet(isPresented: $showAdd) {
            EstimateEditSheet(currency: settings.currencyCode) { store.addEstimate($0) }
        }
        .sheet(item: $editing) { l in
            EstimateEditSheet(line: l, currency: settings.currencyCode) { store.updateEstimate($0) }
        }
        .blToast(isShown: $toast, message: "Estimate saved")
    }

    private var summaryCard: some View {
        BLCard(accent: total > store.totalBudget ? BLColor.danger : BLColor.success) {
            VStack(alignment: .leading, spacing: 12) {
                BLSectionHeader(title: "Forecast", systemImage: "function")
                row("Labor", labor, BLColor.info)
                row("Materials", material, BLColor.safety)
                Divider().background(BLColor.hairline(scheme))

                // surplus stepper
                HStack {
                    Text("Surplus on materials").font(BLFont.body(14)).foregroundColor(BLColor.secondaryText(scheme))
                    Spacer()
                    Stepper("\(Int(store.data.estimateSurplus))%",
                            value: Binding(get: { store.data.estimateSurplus },
                                           set: { store.data.estimateSurplus = $0 }),
                            in: 0...50, step: 5)
                        .labelsHidden()
                    Text("\(Int(store.data.estimateSurplus))%").font(BLFont.mono(14)).foregroundColor(BLColor.primaryText(scheme))
                        .frame(width: 44, alignment: .trailing)
                }
                row("Surplus amount", surplusAmount, BLColor.warning)

                // delivery
                HStack {
                    Text("Delivery / logistics").font(BLFont.body(14)).foregroundColor(BLColor.secondaryText(scheme))
                    Spacer()
                    Text(settings.money(store.data.estimateDelivery)).font(BLFont.mono(14)).foregroundColor(BLColor.primaryText(scheme))
                }
                Slider(value: Binding(get: { store.data.estimateDelivery },
                                      set: { store.data.estimateDelivery = $0 }),
                       in: 0...2000, step: 25).accentColor(BLColor.safety)

                VStack(alignment: .leading, spacing: 8) {
                    Divider().background(BLColor.hairline(scheme))
                    HStack {
                        Text("TOTAL FORECAST").font(BLFont.label(11)).tracking(1).foregroundColor(BLColor.secondaryText(scheme))
                        Spacer()
                        Text(settings.money(total)).font(BLFont.title(22))
                            .foregroundColor(total > store.totalBudget ? BLColor.danger : BLColor.success)
                    }
                    Text(total > store.totalBudget
                         ? "Over budget by \(settings.money(total - store.totalBudget))"
                         : "Within budget · \(settings.money(store.totalBudget - total)) headroom")
                        .font(BLFont.caption(12)).foregroundColor(BLColor.secondaryText(scheme))
                }
            }
        }
    }

    private func row(_ label: String, _ value: Double, _ tint: Color) -> some View {
        HStack {
            Text(label).font(BLFont.body(14)).foregroundColor(BLColor.secondaryText(scheme))
            Spacer()
            Text(settings.money(value)).font(BLFont.mono(15)).foregroundColor(tint)
        }
    }

    private func lineCard(_ line: EstimateLine) -> some View {
        BLListRow(accent: line.category == "Labor" ? BLColor.info : BLColor.safety) {
            VStack(alignment: .leading, spacing: 2) {
                Text(line.name).font(BLFont.headline(15)).foregroundColor(BLColor.primaryText(scheme))
                Text("\(line.category) · \(line.quantity, specifier: "%.0f") × \(settings.money(line.unitCost))")
                    .font(BLFont.caption(11)).foregroundColor(BLColor.secondaryText(scheme))
            }
        } trailing: {
            HStack(spacing: 10) {
                Text(settings.money(line.lineTotal)).font(BLFont.mono(14)).foregroundColor(BLColor.primaryText(scheme))
                Button { editing = line } label: {
                    Image(systemName: "square.and.pencil").foregroundColor(BLColor.secondaryText(scheme))
                }
                Button { withAnimation { store.deleteEstimate(line) } } label: {
                    Image(systemName: "trash").foregroundColor(BLColor.danger)
                }
            }
        }
    }
}

// MARK: - Editor

struct EstimateEditSheet: View {
    @Environment(\.presentationMode) private var presentation
    @EnvironmentObject private var settings: AppSettings
    var line: EstimateLine?
    var currency: String
    var onSave: (EstimateLine) -> Void

    @State private var name = ""
    @State private var category = "Labor"
    @State private var quantity: Double = 1
    @State private var unitCost: Double = 0

    var body: some View {
        BLFormScaffold(
            title: line == nil ? "Add Line" : "Edit Line",
            saveDisabled: name.trimmingCharacters(in: .whitespaces).isEmpty,
            onCancel: { presentation.wrappedValue.dismiss() },
            onSave: { save() }
        ) {
            BLTextRow(label: "Name", placeholder: "e.g. Flooring labor", text: $name, icon: "doc.text")
            BLEnumPicker(label: "Category", options: ["Labor", "Material"], selection: $category, title: { $0 })
            BLNumberField(label: "Quantity", value: $quantity)
            BLNumberField(label: "Unit cost", value: $unitCost, suffix: currency)
            BLCard(accent: BLColor.safety) {
                HStack {
                    Text("Line total").font(BLFont.body(14)).foregroundColor(BLColor.secondaryText(.dark))
                    Spacer()
                    Text(settings.money(quantity * unitCost)).font(BLFont.mono(16)).foregroundColor(BLColor.safety)
                }
            }
        }
        .onAppear {
            if let l = line { name = l.name; category = l.category; quantity = l.quantity; unitCost = l.unitCost }
        }
    }

    private func save() {
        var l = line ?? EstimateLine(name: "")
        l.name = name.trimmingCharacters(in: .whitespaces)
        l.category = category; l.quantity = quantity; l.unitCost = unitCost
        onSave(l)
        presentation.wrappedValue.dismiss()
    }
}
