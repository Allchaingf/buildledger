//
//  SupplierCompareView.swift
//  BuildLedger
//
//  Screen 22 — Quote Compare. Compare supplier quotes by price, lead time,
//  delivery and notes; the chosen quote is logged to the project ledger.
//  Buttons 'Add Quote' / 'Choose Best'.
//

import SwiftUI

struct SupplierCompareView: View {
    @EnvironmentObject private var store: ProjectStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme

    @State private var showAdd = false
    @State private var editing: Quote?
    @State private var toast = false
    @State private var toastMsg = ""

    private var groups: [String: [Quote]] {
        Dictionary(grouping: store.data.quotes) { $0.item.isEmpty ? "General" : $0.item }
    }

    var body: some View {
        BLScreen(
            title: "Quote Compare",
            primary: BLAction(title: "Add Quote", icon: "plus") { showAdd = true },
            secondary: BLAction(title: "Choose Best", icon: "star.fill") { chooseBest() }
        ) {
            if store.data.quotes.isEmpty {
                BLEmptyState(icon: "doc.on.doc", title: "No quotes",
                             message: "Add supplier quotes to compare price, lead time and delivery.")
            } else {
                ForEach(groups.keys.sorted(), id: \.self) { item in
                    itemGroup(item, groups[item] ?? [])
                }
            }
        }
        .sheet(isPresented: $showAdd) {
            QuoteEditSheet(currency: settings.currencyCode) { store.addQuote($0); toastMsg = "Quote added"; toast = true }
        }
        .sheet(item: $editing) { q in
            QuoteEditSheet(quote: q, currency: settings.currencyCode) { store.updateQuote($0); toastMsg = "Quote updated"; toast = true }
        }
        .blToast(isShown: $toast, message: toastMsg)
    }

    private func itemGroup(_ item: String, _ quotes: [Quote]) -> some View {
        let cheapest = quotes.min { $0.price < $1.price }?.id
        let fastest = quotes.min { $0.leadDays < $1.leadDays }?.id
        return VStack(alignment: .leading, spacing: 8) {
            BLSectionHeader(title: item, systemImage: "shippingbox")
            ForEach(quotes.sorted { $0.price < $1.price }) { q in
                quoteCard(q, isCheapest: q.id == cheapest, isFastest: q.id == fastest)
            }
        }
    }

    private func quoteCard(_ q: Quote, isCheapest: Bool, isFastest: Bool) -> some View {
        BLCard(padding: 14, accent: q.chosen ? BLColor.success : BLColor.info) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(q.supplier).font(BLFont.headline(16)).foregroundColor(BLColor.primaryText(scheme))
                        Text(q.delivery).font(BLFont.caption(11)).foregroundColor(BLColor.secondaryText(scheme))
                    }
                    Spacer()
                    Text(settings.money(q.price)).font(BLFont.title(18)).foregroundColor(BLColor.primaryText(scheme))
                }
                HStack(spacing: 6) {
                    if isCheapest { BLChip(text: "Cheapest", color: BLColor.success) }
                    if isFastest { BLChip(text: "Fastest", color: BLColor.info) }
                    BLChip(text: "\(q.leadDays)d lead", color: BLColor.safety)
                    if q.chosen { BLChip(text: "Chosen ✓", color: BLColor.success, filled: true) }
                }
                if !q.notes.isEmpty {
                    Text(q.notes).font(BLFont.body(13)).foregroundColor(BLColor.secondaryText(scheme))
                }
                HStack(spacing: 12) {
                    Button { store.chooseQuote(q); toastMsg = "Choice logged"; toast = true } label: {
                        Label(q.chosen ? "Chosen" : "Choose this", systemImage: q.chosen ? "checkmark.circle.fill" : "circle")
                            .font(BLFont.caption(13)).foregroundColor(q.chosen ? BLColor.success : BLColor.info)
                    }
                    Spacer()
                    Button { editing = q } label: {
                        Image(systemName: "square.and.pencil").foregroundColor(BLColor.secondaryText(scheme))
                    }
                    Button { withAnimation { store.deleteQuote(q) } } label: {
                        Image(systemName: "trash").foregroundColor(BLColor.danger)
                    }
                }
            }
        }
    }

    private func chooseBest() {
        guard !store.data.quotes.isEmpty else { toastMsg = "No quotes"; toast = true; return }
        for (_, quotes) in groups {
            if let best = quotes.min(by: { $0.price < $1.price }) {
                store.chooseQuote(best)
            }
        }
        toastMsg = "Best price chosen per item"; toast = true
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}

// MARK: - Editor

struct QuoteEditSheet: View {
    @Environment(\.presentationMode) private var presentation
    var quote: Quote?
    var currency: String
    var onSave: (Quote) -> Void

    @State private var supplier = ""
    @State private var item = ""
    @State private var price: Double = 0
    @State private var leadDays: Double = 0
    @State private var delivery = "Pickup"
    @State private var notes = ""

    private let deliveryOptions = ["Pickup", "Delivery", "Courier"]

    var body: some View {
        BLFormScaffold(
            title: quote == nil ? "Add Quote" : "Edit Quote",
            saveDisabled: supplier.trimmingCharacters(in: .whitespaces).isEmpty,
            onCancel: { presentation.wrappedValue.dismiss() },
            onSave: { save() }
        ) {
            BLTextRow(label: "Supplier", placeholder: "e.g. BuildMart", text: $supplier, icon: "building.2")
            BLTextRow(label: "Item", placeholder: "e.g. Wall tiles", text: $item, icon: "shippingbox")
            BLNumberField(label: "Price", value: $price, suffix: currency)
            BLNumberField(label: "Lead time", value: $leadDays, suffix: "days")
            BLEnumPicker(label: "Delivery", options: deliveryOptions, selection: $delivery, title: { $0 })
            BLTextRow(label: "Notes", placeholder: "Optional", text: $notes)
        }
        .onAppear {
            if let q = quote {
                supplier = q.supplier; item = q.item; price = q.price
                leadDays = Double(q.leadDays); delivery = q.delivery; notes = q.notes
            }
        }
    }

    private func save() {
        var q = quote ?? Quote(supplier: "")
        q.supplier = supplier.trimmingCharacters(in: .whitespaces)
        q.item = item; q.price = price; q.leadDays = Int(leadDays)
        q.delivery = delivery; q.notes = notes
        onSave(q)
        presentation.wrappedValue.dismiss()
    }
}
