//
//  MaterialListView.swift
//  BuildLedger
//
//  Screen 14 — Materials. Quantity, unit, price, purchase status and remaining
//  stock. Tap the status pill to cycle To Buy → Ordered → Received.
//  Buttons 'Add Material' / 'Mark Ordered'.
//

import SwiftUI

struct MaterialListView: View {
    @EnvironmentObject private var store: ProjectStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme

    var roomFilter: UUID? = nil

    @State private var showAdd = false
    @State private var editing: Material?
    @State private var toast = false
    @State private var toastMsg = ""

    private var items: [Material] {
        roomFilter == nil ? store.data.materials
            : store.data.materials.filter { $0.roomId == roomFilter }
    }
    private var totalCost: Double { items.reduce(0) { $0 + $1.lineTotal } }
    private var toBuyCount: Int { items.filter { $0.status == .toBuy }.count }

    var body: some View {
        BLScreen(
            title: "Materials",
            primary: BLAction(title: "Add Material", icon: "plus") { showAdd = true },
            secondary: BLAction(title: "Mark Ordered", icon: "cart.fill.badge.plus") { markAllOrdered() }
        ) {
            BLCard(accent: BLColor.safety) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Total material cost").font(BLFont.caption(12))
                            .foregroundColor(BLColor.secondaryText(scheme))
                        Text(settings.money(totalCost)).font(BLFont.title(22))
                            .foregroundColor(BLColor.primaryText(scheme))
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 3) {
                        Text("\(toBuyCount) to buy").font(BLFont.caption(12))
                            .foregroundColor(BLColor.danger)
                        Text("\(items.count) items").font(BLFont.caption(12))
                            .foregroundColor(BLColor.secondaryText(scheme))
                    }
                }
            }

            if items.isEmpty {
                BLEmptyState(icon: "shippingbox", title: "No materials",
                             message: "Add materials with quantity and price to track purchases.")
            } else {
                ForEach(items) { m in materialCard(m) }
            }
        }
        .sheet(isPresented: $showAdd) {
            MaterialEditSheet(rooms: store.data.rooms, defaultRoom: roomFilter) {
                store.addMaterial($0); toastMsg = "Material added"; toast = true
            }
        }
        .sheet(item: $editing) { m in
            MaterialEditSheet(material: m, rooms: store.data.rooms, defaultRoom: roomFilter) {
                store.updateMaterial($0); toastMsg = "Material updated"; toast = true
            }
        }
        .blToast(isShown: $toast, message: toastMsg)
    }

    private func materialCard(_ m: Material) -> some View {
        BLCard(padding: 14, accent: m.status.color) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(m.name).font(BLFont.headline(16)).foregroundColor(BLColor.primaryText(scheme))
                        Text(store.roomName(m.roomId)).font(BLFont.caption(11))
                            .foregroundColor(BLColor.secondaryText(scheme))
                    }
                    Spacer()
                    Button { store.cycleMaterialStatus(m); UISelectionFeedbackGenerator().selectionChanged() } label: {
                        BLChip(text: m.status.label, color: m.status.color, filled: true)
                    }
                }
                HStack {
                    Text("\(m.quantity, specifier: "%.0f") \(m.unit) × \(settings.money(m.unitPrice))")
                        .font(BLFont.caption(12)).foregroundColor(BLColor.secondaryText(scheme))
                    Spacer()
                    Text(settings.money(m.lineTotal)).font(BLFont.mono(15))
                        .foregroundColor(BLColor.primaryText(scheme))
                }
                if m.remaining > 0 {
                    Text("Remaining stock: \(m.remaining, specifier: "%.0f") \(m.unit)")
                        .font(BLFont.caption(11)).foregroundColor(BLColor.success)
                }
                HStack {
                    Spacer()
                    Button { editing = m } label: {
                        Image(systemName: "square.and.pencil").foregroundColor(BLColor.secondaryText(scheme))
                    }
                    Button { withAnimation { store.deleteMaterial(m) } } label: {
                        Image(systemName: "trash").foregroundColor(BLColor.danger)
                    }
                }
            }
        }
    }

    private func markAllOrdered() {
        var changed = false
        for m in items where m.status == .toBuy {
            var x = m; x.status = .ordered; store.updateMaterial(x); changed = true
        }
        if changed {
            toastMsg = "Marked to-buy as ordered"; toast = true
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } else {
            toastMsg = "Nothing left to order"; toast = true
        }
    }
}

// MARK: - Editor

struct MaterialEditSheet: View {
    @Environment(\.presentationMode) private var presentation
    @EnvironmentObject private var settings: AppSettings

    var material: Material?
    var rooms: [Room]
    var defaultRoom: UUID?
    var onSave: (Material) -> Void

    @State private var name = ""
    @State private var roomId: UUID?
    @State private var quantity: Double = 1
    @State private var unit = "pcs"
    @State private var unitPrice: Double = 0
    @State private var status: MaterialStatus = .toBuy
    @State private var remaining: Double = 0

    private let units = ["pcs", "m²", "m", "L", "kg", "bag", "box", "roll"]

    var body: some View {
        BLFormScaffold(
            title: material == nil ? "Add Material" : "Edit Material",
            saveDisabled: name.trimmingCharacters(in: .whitespaces).isEmpty,
            onCancel: { presentation.wrappedValue.dismiss() },
            onSave: { save() }
        ) {
            BLTextRow(label: "Name", placeholder: "e.g. Oak laminate", text: $name, icon: "shippingbox")
            BLRoomPicker(rooms: rooms, selection: $roomId)
            BLNumberField(label: "Quantity", value: $quantity)
            BLEnumPicker(label: "Unit", options: units, selection: $unit, title: { $0 })
            BLNumberField(label: "Unit price", value: $unitPrice, suffix: settings.currencyCode)
            BLNumberField(label: "Remaining stock", value: $remaining)
            BLEnumPicker(label: "Status", options: MaterialStatus.allCases, selection: $status,
                         title: { $0.label }, tint: { $0.color })

            BLCard(accent: BLColor.safety) {
                HStack {
                    Text("Line total").font(BLFont.body(14)).foregroundColor(BLColor.secondaryText(.dark))
                    Spacer()
                    Text(settings.money(quantity * unitPrice)).font(BLFont.mono(16))
                        .foregroundColor(BLColor.safety)
                }
            }
        }
        .onAppear {
            if let m = material {
                name = m.name; roomId = m.roomId; quantity = m.quantity
                unit = m.unit; unitPrice = m.unitPrice; status = m.status; remaining = m.remaining
            } else { roomId = defaultRoom }
        }
    }

    private func save() {
        var m = material ?? Material(name: "")
        m.name = name.trimmingCharacters(in: .whitespaces)
        m.roomId = roomId; m.quantity = quantity; m.unit = unit
        m.unitPrice = unitPrice; m.status = status; m.remaining = remaining
        onSave(m)
        presentation.wrappedValue.dismiss()
    }
}
