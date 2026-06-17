//
//  QualityCheckView.swift
//  BuildLedger
//
//  Screen 6 — Quality Criteria. Review work against criteria: level, completeness,
//  photo evidence and a comment. Buttons 'Run Review' / 'Add Evidence'.
//

import SwiftUI

struct QualityCheckView: View {
    @EnvironmentObject private var store: ProjectStore
    @Environment(\.colorScheme) private var scheme

    @State private var showAdd = false
    @State private var editing: QualityCriterion?
    @State private var reviewScore: Double? = nil
    @State private var toast = false
    @State private var toastMsg = ""

    private var passed: Int { store.data.quality.filter { $0.passed }.count }
    private var total: Int { store.data.quality.count }

    var body: some View {
        BLScreen(
            title: "Quality Criteria",
            primary: BLAction(title: "Run Review", icon: "checkmark.seal.fill") { runReview() },
            secondary: BLAction(title: "Add Evidence", icon: "plus") { showAdd = true }
        ) {
            if let score = reviewScore { reviewBanner(score) }

            BLCard(accent: BLColor.success) {
                HStack {
                    Text("Criteria passed").font(BLFont.body(14)).foregroundColor(BLColor.secondaryText(scheme))
                    Spacer()
                    Text("\(passed)/\(total)").font(BLFont.title(20)).foregroundColor(BLColor.success)
                }
            }

            if store.data.quality.isEmpty {
                BLEmptyState(icon: "checkmark.seal", title: "No criteria",
                             message: "Add quality criteria to review the work.")
            } else {
                ForEach(store.data.quality) { c in criterionCard(c) }
            }
        }
        .sheet(isPresented: $showAdd) {
            QualityEditSheet { store.addQuality($0); toastMsg = "Criterion added"; toast = true }
        }
        .sheet(item: $editing) { c in
            QualityEditSheet(criterion: c) { store.updateQuality($0); toastMsg = "Criterion updated"; toast = true }
        }
        .blToast(isShown: $toast, message: toastMsg)
    }

    private func reviewBanner(_ score: Double) -> some View {
        let ready = score >= 1.0
        return BLCard(accent: ready ? BLColor.success : BLColor.warning) {
            HStack(spacing: 14) {
                Image(systemName: ready ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                    .font(.system(size: 30)).foregroundColor(ready ? BLColor.success : BLColor.warning)
                VStack(alignment: .leading, spacing: 3) {
                    Text(ready ? "Review passed" : "Review incomplete")
                        .font(BLFont.headline(16)).foregroundColor(BLColor.primaryText(scheme))
                    Text("\(Int(score * 100))% of criteria met")
                        .font(BLFont.caption(12)).foregroundColor(BLColor.secondaryText(scheme))
                }
                Spacer()
            }
        }
        .transition(.scale.combined(with: .opacity))
    }

    private func criterionCard(_ c: QualityCriterion) -> some View {
        BLCard(padding: 14, accent: c.passed ? BLColor.success : BLColor.secondaryText(scheme)) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Button {
                        var x = c; x.passed.toggle(); store.updateQuality(x)
                        UISelectionFeedbackGenerator().selectionChanged()
                    } label: {
                        Image(systemName: c.passed ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 22)).foregroundColor(c.passed ? BLColor.success : BLColor.secondaryText(scheme))
                    }
                    Text(c.label).font(BLFont.headline(15)).foregroundColor(BLColor.primaryText(scheme))
                    Spacer()
                }
                HStack(spacing: 10) {
                    Button { var x = c; x.hasEvidence.toggle(); store.updateQuality(x) } label: {
                        Label(c.hasEvidence ? "Evidence ✓" : "Add evidence",
                              systemImage: "camera.fill")
                            .font(BLFont.caption(12))
                            .foregroundColor(c.hasEvidence ? BLColor.success : BLColor.info)
                    }
                    Spacer()
                    Button { editing = c } label: {
                        Image(systemName: "square.and.pencil").foregroundColor(BLColor.secondaryText(scheme))
                    }
                    Button { withAnimation { store.deleteQuality(c) } } label: {
                        Image(systemName: "trash").foregroundColor(BLColor.danger)
                    }
                }
                if !c.comment.isEmpty {
                    Text(c.comment).font(BLFont.body(13)).foregroundColor(BLColor.secondaryText(scheme))
                }
            }
        }
    }

    private func runReview() {
        guard total > 0 else { toastMsg = "Add criteria first"; toast = true; return }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
            reviewScore = Double(passed) / Double(total)
        }
        UINotificationFeedbackGenerator().notificationOccurred(passed == total ? .success : .warning)
    }
}

// MARK: - Editor

struct QualityEditSheet: View {
    @Environment(\.presentationMode) private var presentation
    var criterion: QualityCriterion?
    var onSave: (QualityCriterion) -> Void

    @State private var label = ""
    @State private var passed = false
    @State private var hasEvidence = false
    @State private var comment = ""

    var body: some View {
        BLFormScaffold(
            title: criterion == nil ? "Add Criterion" : "Edit Criterion",
            saveDisabled: label.trimmingCharacters(in: .whitespaces).isEmpty,
            onCancel: { presentation.wrappedValue.dismiss() },
            onSave: { save() }
        ) {
            BLTextRow(label: "Criterion", placeholder: "e.g. Surfaces level and even", text: $label, icon: "checkmark.seal")
            BLToggleRow(label: "Passed", isOn: $passed)
            BLToggleRow(label: "Photo evidence captured", isOn: $hasEvidence)
            BLTextRow(label: "Comment", placeholder: "Optional", text: $comment)
        }
        .onAppear {
            if let c = criterion { label = c.label; passed = c.passed; hasEvidence = c.hasEvidence; comment = c.comment }
        }
    }

    private func save() {
        var c = criterion ?? QualityCriterion(label: "")
        c.label = label.trimmingCharacters(in: .whitespaces)
        c.passed = passed; c.hasEvidence = hasEvidence; c.comment = comment
        onSave(c)
        presentation.wrappedValue.dismiss()
    }
}
