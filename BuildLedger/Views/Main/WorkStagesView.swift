//
//  WorkStagesView.swift
//  BuildLedger
//
//  Screen 17 — Build Stages. Ordered stages (preparation → rough → finish →
//  verify) with status that feeds the Timeline. Buttons 'Add Stage' / 'Move Next'.
//

import SwiftUI

struct WorkStagesView: View {
    @EnvironmentObject private var store: ProjectStore
    @Environment(\.colorScheme) private var scheme

    @State private var showAdd = false
    @State private var editing: Stage?
    @State private var toast = false
    @State private var toastMsg = ""

    private var ordered: [Stage] { store.data.stages.sorted { $0.order < $1.order } }

    var body: some View {
        BLScreen(
            title: "Build Stages",
            primary: BLAction(title: "Add Stage", icon: "plus") { showAdd = true },
            secondary: BLAction(title: "Move Next", icon: "forward.fill") { moveNext() }
        ) {
            if ordered.isEmpty {
                BLEmptyState(icon: "list.bullet.indent", title: "No stages",
                             message: "Add build stages to sequence the work.")
            } else {
                ForEach(Array(ordered.enumerated()), id: \.element.id) { idx, stage in
                    stageCard(stage, index: idx)
                }
            }
        }
        .sheet(isPresented: $showAdd) {
            StageEditSheet(order: store.data.stages.count) { store.addStage($0); toastMsg = "Stage added"; toast = true }
        }
        .sheet(item: $editing) { s in
            StageEditSheet(stage: s, order: s.order) { store.updateStage($0); toastMsg = "Stage updated"; toast = true }
        }
        .blToast(isShown: $toast, message: toastMsg)
    }

    private func stageCard(_ stage: Stage, index: Int) -> some View {
        let progress = store.stageProgress(stage.id)
        let taskCount = store.data.tasks.filter { $0.stageId == stage.id }.count
        return BLCard(padding: 14, accent: stage.status.color) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle().fill(stage.status.color.opacity(0.16)).frame(width: 42, height: 42)
                        Image(systemName: stage.kind.icon).foregroundColor(stage.status.color)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("STAGE \(index + 1)").font(BLFont.label(9)).tracking(1)
                            .foregroundColor(BLColor.secondaryText(scheme))
                        Text(stage.name).font(BLFont.headline(16)).foregroundColor(BLColor.primaryText(scheme))
                    }
                    Spacer()
                    BLChip(text: stage.status.label, color: stage.status.color, filled: true)
                }
                BLProgressBar(value: progress, tint: stage.status.color, height: 7)
                HStack {
                    Text("\(taskCount) tasks · \(Int(progress * 100))% done")
                        .font(BLFont.caption(11)).foregroundColor(BLColor.secondaryText(scheme))
                    Spacer()
                    if stage.status != .done {
                        Button { withAnimation { store.advanceStage(stage) } } label: {
                            Label("Advance", systemImage: "chevron.right.circle.fill")
                                .font(BLFont.caption(12)).foregroundColor(BLColor.safety)
                        }
                    }
                    Button { editing = stage } label: {
                        Image(systemName: "square.and.pencil").foregroundColor(BLColor.secondaryText(scheme))
                    }
                    Button { withAnimation { store.deleteStage(stage) } } label: {
                        Image(systemName: "trash").foregroundColor(BLColor.danger)
                    }
                }
            }
        }
    }

    private func moveNext() {
        if let next = ordered.first(where: { $0.status != .done }) {
            withAnimation { store.advanceStage(next) }
            toastMsg = "\(next.name) advanced"; toast = true
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } else {
            toastMsg = "All stages complete"; toast = true
        }
    }
}

// MARK: - Editor

struct StageEditSheet: View {
    @Environment(\.presentationMode) private var presentation
    var stage: Stage?
    var order: Int
    var onSave: (Stage) -> Void

    @State private var name = ""
    @State private var kind: StageKind = .preparation
    @State private var status: WorkStatus = .planned

    var body: some View {
        BLFormScaffold(
            title: stage == nil ? "Add Stage" : "Edit Stage",
            saveDisabled: name.trimmingCharacters(in: .whitespaces).isEmpty,
            onCancel: { presentation.wrappedValue.dismiss() },
            onSave: { save() }
        ) {
            BLTextRow(label: "Name", placeholder: "e.g. Rough Work", text: $name, icon: "hammer")
            BLEnumPicker(label: "Kind", options: StageKind.allCases, selection: $kind, title: { $0.label })
            BLEnumPicker(label: "Status", options: WorkStatus.allCases, selection: $status,
                         title: { $0.label }, tint: { $0.color })
        }
        .onAppear {
            if let s = stage { name = s.name; kind = s.kind; status = s.status }
            else { name = kind.label }
        }
    }

    private func save() {
        var s = stage ?? Stage(name: "", order: order)
        s.name = name.trimmingCharacters(in: .whitespaces)
        s.kind = kind; s.status = status
        onSave(s)
        presentation.wrappedValue.dismiss()
    }
}
