//
//  SafetyChecklistView.swift
//  BuildLedger
//
//  Screen 20 — Safety Check. Electrical, ladders, dust, tools and access checks.
//  Flagged hazards feed the Dashboard Risk Center. Buttons 'Run Check' / 'Flag Hazard'.
//

import SwiftUI

struct SafetyChecklistView: View {
    @EnvironmentObject private var store: ProjectStore
    @Environment(\.colorScheme) private var scheme

    @State private var showAdd = false
    @State private var result: (checked: Int, total: Int, hazards: Int)? = nil
    @State private var toast = false
    @State private var toastMsg = ""

    private var checked: Int { store.data.safety.filter { $0.checked }.count }
    private var total: Int { store.data.safety.count }
    private var hazards: Int { store.data.safety.filter { $0.hazardFlagged }.count }

    var body: some View {
        BLScreen(
            title: "Safety Check",
            primary: BLAction(title: "Run Check", icon: "shield.lefthalf.fill") { runCheck() },
            secondary: BLAction(title: "Flag Hazard", icon: "exclamationmark.triangle.fill") { showAdd = true }
        ) {
            if let r = result { resultBanner(r) }

            // Safety stripe header
            HStack(spacing: 0) {
                ForEach(0..<8, id: \.self) { i in
                    Rectangle().fill(i % 2 == 0 ? BLColor.safety : BLColor.graphite)
                        .frame(height: 14)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 6))

            if store.data.safety.isEmpty {
                BLEmptyState(icon: "shield", title: "No safety items",
                             message: "Flag a hazard or reset sample data to populate the checklist.")
            } else {
                ForEach(store.data.safety) { item in safetyRow(item) }
            }
        }
        .sheet(isPresented: $showAdd) {
            SafetyEditSheet { store.addSafety($0); toastMsg = "Hazard flagged"; toast = true }
        }
        .blToast(isShown: $toast, message: toastMsg)
    }

    private func resultBanner(_ r: (checked: Int, total: Int, hazards: Int)) -> some View {
        let ok = r.hazards == 0 && r.checked == r.total
        return BLCard(accent: ok ? BLColor.success : BLColor.danger) {
            HStack(spacing: 14) {
                Image(systemName: ok ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                    .font(.system(size: 30)).foregroundColor(ok ? BLColor.success : BLColor.danger)
                VStack(alignment: .leading, spacing: 3) {
                    Text(ok ? "Site is safe to proceed" : "Safety attention needed")
                        .font(BLFont.headline(16)).foregroundColor(BLColor.primaryText(scheme))
                    Text("\(r.checked)/\(r.total) checks done · \(r.hazards) hazard(s)")
                        .font(BLFont.caption(12)).foregroundColor(BLColor.secondaryText(scheme))
                }
                Spacer()
            }
        }
        .transition(.scale.combined(with: .opacity))
    }

    private func safetyRow(_ item: SafetyItem) -> some View {
        BLCard(padding: 14, accent: item.hazardFlagged ? BLColor.danger : (item.checked ? BLColor.success : BLColor.secondaryText(scheme))) {
            HStack(spacing: 12) {
                Button {
                    var x = item; x.checked.toggle(); store.updateSafety(x)
                    UISelectionFeedbackGenerator().selectionChanged()
                } label: {
                    Image(systemName: item.checked ? "checkmark.square.fill" : "square")
                        .font(.system(size: 22)).foregroundColor(item.checked ? BLColor.success : BLColor.secondaryText(scheme))
                }
                Text(item.label).font(BLFont.body(15)).foregroundColor(BLColor.primaryText(scheme))
                Spacer()
                Button {
                    var x = item; x.hazardFlagged.toggle(); store.updateSafety(x)
                    UINotificationFeedbackGenerator().notificationOccurred(.warning)
                } label: {
                    Image(systemName: item.hazardFlagged ? "exclamationmark.triangle.fill" : "exclamationmark.triangle")
                        .foregroundColor(item.hazardFlagged ? BLColor.danger : BLColor.secondaryText(scheme))
                }
                Button { withAnimation { store.deleteSafety(item) } } label: {
                    Image(systemName: "trash").foregroundColor(BLColor.danger.opacity(0.7))
                }
            }
        }
    }

    private func runCheck() {
        guard total > 0 else { toastMsg = "No items to check"; toast = true; return }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
            result = (checked, total, hazards)
        }
        UINotificationFeedbackGenerator().notificationOccurred(hazards == 0 ? .success : .error)
    }
}

// MARK: - Editor

struct SafetyEditSheet: View {
    @Environment(\.presentationMode) private var presentation
    var onSave: (SafetyItem) -> Void

    @State private var label = ""
    @State private var flagged = true

    var body: some View {
        BLFormScaffold(
            title: "Flag Hazard",
            saveDisabled: label.trimmingCharacters(in: .whitespaces).isEmpty,
            onCancel: { presentation.wrappedValue.dismiss() },
            onSave: {
                onSave(SafetyItem(label: label.trimmingCharacters(in: .whitespaces), hazardFlagged: flagged))
                presentation.wrappedValue.dismiss()
            }
        ) {
            BLTextRow(label: "Hazard / check", placeholder: "e.g. Exposed wiring near sink", text: $label, icon: "exclamationmark.triangle")
            BLToggleRow(label: "Flag as active hazard",
                        subtitle: "Shows on Dashboard Risk Center", isOn: $flagged)
        }
    }
}
