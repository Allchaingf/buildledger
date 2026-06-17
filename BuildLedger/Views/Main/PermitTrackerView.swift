//
//  PermitTrackerView.swift
//  BuildLedger
//
//  Screen 4 — Documents & Permits. A local list of permits, warranties, contracts
//  and their expiry dates (nothing uploaded). Buttons 'Add Document' / 'Set Expiry'.
//

import SwiftUI

struct PermitTrackerView: View {
    @EnvironmentObject private var store: ProjectStore
    @Environment(\.colorScheme) private var scheme

    @State private var showAdd = false
    @State private var editing: PermitDoc?
    @State private var showExpiry = false
    @State private var toast = false
    @State private var toastMsg = ""

    var body: some View {
        BLScreen(
            title: "Documents & Permits",
            primary: BLAction(title: "Add Document", icon: "doc.badge.plus") { showAdd = true },
            secondary: BLAction(title: "Set Expiry", icon: "calendar") { showExpiry = true }
        ) {
            if store.data.permits.isEmpty {
                BLEmptyState(icon: "doc.text", title: "No documents",
                             message: "Add permits, warranties and contracts with expiry dates.")
            } else {
                ForEach(store.data.permits) { doc in docCard(doc) }
            }
        }
        .sheet(isPresented: $showAdd) {
            PermitEditSheet { store.addPermit($0); toastMsg = "Document added"; toast = true }
        }
        .sheet(item: $editing) { d in
            PermitEditSheet(doc: d) { store.updatePermit($0); toastMsg = "Document updated"; toast = true }
        }
        .sheet(isPresented: $showExpiry) { PermitExpirySheet().environmentObject(store) }
        .blToast(isShown: $toast, message: toastMsg)
    }

    private func docCard(_ doc: PermitDoc) -> some View {
        let tint = doc.isExpired ? BLColor.danger : (doc.isExpiringSoon ? BLColor.warning : BLColor.info)
        return BLCard(padding: 14, accent: tint) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    Image(systemName: "doc.text.fill").foregroundColor(tint)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(doc.name).font(BLFont.headline(16)).foregroundColor(BLColor.primaryText(scheme))
                        Text(doc.category).font(BLFont.caption(11)).foregroundColor(BLColor.secondaryText(scheme))
                    }
                    Spacer()
                    if let exp = doc.expiry {
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(exp, formatter: DateFmt.medium).font(BLFont.caption(12))
                                .foregroundColor(tint)
                            Text(doc.isExpired ? "Expired" : (doc.isExpiringSoon ? "Soon" : "Valid"))
                                .font(BLFont.label(9)).foregroundColor(tint)
                        }
                    } else {
                        Text("No expiry").font(BLFont.caption(11)).foregroundColor(BLColor.secondaryText(scheme))
                    }
                }
                if !doc.notes.isEmpty {
                    Text(doc.notes).font(BLFont.body(13)).foregroundColor(BLColor.secondaryText(scheme))
                }
                HStack {
                    Spacer()
                    Button { editing = doc } label: {
                        Image(systemName: "square.and.pencil").foregroundColor(BLColor.secondaryText(scheme))
                    }
                    Button { withAnimation { store.deletePermit(doc) } } label: {
                        Image(systemName: "trash").foregroundColor(BLColor.danger)
                    }
                }
            }
        }
    }
}

// MARK: - Editor

struct PermitEditSheet: View {
    @Environment(\.presentationMode) private var presentation
    var doc: PermitDoc?
    var onSave: (PermitDoc) -> Void

    @State private var name = ""
    @State private var category = "Permit"
    @State private var hasExpiry = false
    @State private var expiry = Date().addingTimeInterval(86400 * 90)
    @State private var notes = ""

    private let categories = ["Permit", "Warranty", "Contract", "Invoice", "Inspection"]

    var body: some View {
        BLFormScaffold(
            title: doc == nil ? "Add Document" : "Edit Document",
            saveDisabled: name.trimmingCharacters(in: .whitespaces).isEmpty,
            onCancel: { presentation.wrappedValue.dismiss() },
            onSave: { save() }
        ) {
            BLTextRow(label: "Name", placeholder: "e.g. Renovation permit", text: $name, icon: "doc")
            BLEnumPicker(label: "Category", options: categories, selection: $category, title: { $0 })
            BLToggleRow(label: "Has expiry date", isOn: $hasExpiry)
            if hasExpiry { BLDateRow(label: "Expires", date: $expiry) }
            BLTextRow(label: "Notes", placeholder: "Optional", text: $notes)
        }
        .onAppear {
            if let d = doc {
                name = d.name; category = d.category; notes = d.notes
                if let e = d.expiry { hasExpiry = true; expiry = e }
            }
        }
    }

    private func save() {
        var d = doc ?? PermitDoc(name: "")
        d.name = name.trimmingCharacters(in: .whitespaces)
        d.category = category; d.expiry = hasExpiry ? expiry : nil; d.notes = notes
        onSave(d)
        presentation.wrappedValue.dismiss()
    }
}

// MARK: - Bulk expiry manager

struct PermitExpirySheet: View {
    @Environment(\.presentationMode) private var presentation
    @EnvironmentObject private var store: ProjectStore
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        BLFormScaffold(title: "Set Expiry Dates", saveTitle: "Done",
                       onCancel: { presentation.wrappedValue.dismiss() },
                       onSave: { presentation.wrappedValue.dismiss() }) {
            if store.data.permits.isEmpty {
                BLEmptyState(icon: "calendar", title: "No documents", message: "Add a document first.")
            }
            ForEach(store.data.permits) { doc in
                let binding = Binding<Date>(
                    get: { doc.expiry ?? Date().addingTimeInterval(86400 * 30) },
                    set: { var d = doc; d.expiry = $0; store.updatePermit(d) })
                BLCard(padding: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(doc.name).font(BLFont.headline(15)).foregroundColor(BLColor.primaryText(scheme))
                        HStack {
                            DatePicker("", selection: binding, displayedComponents: .date)
                                .labelsHidden().accentColor(BLColor.safety)
                            Spacer()
                            if doc.expiry != nil {
                                Button {
                                    var d = doc; d.expiry = nil; store.updatePermit(d)
                                } label: {
                                    Text("Clear").font(BLFont.caption(12)).foregroundColor(BLColor.danger)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
