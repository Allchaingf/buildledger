//
//  TimelineCalendarView.swift
//  BuildLedger
//
//  Screen 5 — Project Timeline. Milestones and deadlines with a live target-end
//  date. Shifting dates shows the impact on the final handover.
//  Buttons 'Add Milestone' / 'Shift Dates'. Tab root for Timeline.
//

import SwiftUI

struct TimelineCalendarView: View {
    @EnvironmentObject private var store: ProjectStore
    @Environment(\.colorScheme) private var scheme

    @State private var showAdd = false
    @State private var editing: Milestone?
    @State private var showShift = false
    @State private var toast = false
    @State private var toastMsg = ""

    private var sorted: [Milestone] { store.data.milestones.sorted { $0.date < $1.date } }
    private var daysToEnd: Int {
        Int(store.data.targetEndDate.timeIntervalSinceNow / 86400)
    }

    var body: some View {
        BLScreen(
            title: "Project Timeline",
            primary: BLAction(title: "Add Milestone", icon: "plus") { showAdd = true },
            secondary: BLAction(title: "Shift Dates", icon: "arrow.left.and.right") { showShift = true }
        ) {
            // Target end card
            BLCard(accent: BLColor.safety) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("TARGET HANDOVER").font(BLFont.label(10)).tracking(1)
                            .foregroundColor(BLColor.secondaryText(scheme))
                        Text(store.data.targetEndDate, formatter: DateFmt.medium)
                            .font(BLFont.title(20)).foregroundColor(BLColor.primaryText(scheme))
                    }
                    Spacer()
                    VStack(spacing: 2) {
                        Text("\(max(0, daysToEnd))").font(BLFont.display(30))
                            .foregroundColor(daysToEnd < 0 ? BLColor.danger : BLColor.safety)
                        Text("DAYS LEFT").font(BLFont.label(9)).tracking(1)
                            .foregroundColor(BLColor.secondaryText(scheme))
                    }
                }
            }

            BLSectionHeader(title: "Milestones", systemImage: "flag.checkered")
            if sorted.isEmpty {
                BLEmptyState(icon: "calendar", title: "No milestones",
                             message: "Add stages and deadlines to map out the build.")
            } else {
                timeline
            }
        }
        .sheet(isPresented: $showAdd) {
            MilestoneEditSheet(stages: store.data.stages) { store.addMilestone($0); toastMsg = "Milestone added"; toast = true }
        }
        .sheet(item: $editing) { m in
            MilestoneEditSheet(milestone: m, stages: store.data.stages) { store.updateMilestone($0); toastMsg = "Milestone updated"; toast = true }
        }
        .sheet(isPresented: $showShift) {
            ShiftDatesSheet(currentEnd: store.data.targetEndDate) { days in
                store.shiftMilestones(by: days)
                toastMsg = "Dates shifted by \(days) days"; toast = true
            }
        }
        .blToast(isShown: $toast, message: toastMsg)
    }

    private var timeline: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(sorted.enumerated()), id: \.element.id) { idx, m in
                HStack(alignment: .top, spacing: 14) {
                    VStack(spacing: 0) {
                        Circle().fill(m.done ? BLColor.success : BLColor.safety)
                            .frame(width: 16, height: 16)
                            .overlay(Circle().stroke(BLColor.surface(scheme), lineWidth: 3))
                        if idx < sorted.count - 1 {
                            Rectangle().fill(BLColor.hairline(scheme)).frame(width: 2, height: 56)
                        }
                    }
                    BLCard(padding: 12, accent: m.done ? BLColor.success : store.stage(m.stageId)?.status.color ?? BLColor.info) {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(m.title).font(BLFont.headline(15))
                                    .foregroundColor(BLColor.primaryText(scheme))
                                    .strikethrough(m.done)
                                Spacer()
                                Button { var x = m; x.done.toggle(); store.updateMilestone(x) } label: {
                                    Image(systemName: m.done ? "checkmark.circle.fill" : "circle")
                                        .foregroundColor(m.done ? BLColor.success : BLColor.secondaryText(scheme))
                                }
                            }
                            HStack {
                                Text(m.date, formatter: DateFmt.medium).font(BLFont.caption(12))
                                    .foregroundColor(BLColor.secondaryText(scheme))
                                if m.stageId != nil {
                                    Text("· \(store.stageName(m.stageId))").font(BLFont.caption(11))
                                        .foregroundColor(BLColor.secondaryText(scheme))
                                }
                                Spacer()
                                Button { editing = m } label: {
                                    Image(systemName: "square.and.pencil").foregroundColor(BLColor.secondaryText(scheme))
                                }
                                Button { withAnimation { store.deleteMilestone(m) } } label: {
                                    Image(systemName: "trash").foregroundColor(BLColor.danger)
                                }
                            }
                        }
                    }
                    .padding(.bottom, 12)
                }
            }
        }
    }
}

// MARK: - Milestone editor

struct MilestoneEditSheet: View {
    @Environment(\.presentationMode) private var presentation
    var milestone: Milestone?
    var stages: [Stage]
    var onSave: (Milestone) -> Void

    @State private var title = ""
    @State private var date = Date().addingTimeInterval(86400 * 7)
    @State private var stageId: UUID?
    @State private var done = false

    var body: some View {
        BLFormScaffold(
            title: milestone == nil ? "Add Milestone" : "Edit Milestone",
            saveDisabled: title.trimmingCharacters(in: .whitespaces).isEmpty,
            onCancel: { presentation.wrappedValue.dismiss() },
            onSave: { save() }
        ) {
            BLTextRow(label: "Title", placeholder: "e.g. Rough work done", text: $title, icon: "flag")
            BLDateRow(label: "Date", date: $date)
            BLFieldCard("Linked stage") {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        chip(nil, "None")
                        ForEach(stages.sorted { $0.order < $1.order }) { s in chip(s.id, s.name) }
                    }
                }
            }
            BLToggleRow(label: "Completed", isOn: $done)
        }
        .onAppear {
            if let m = milestone { title = m.title; date = m.date; stageId = m.stageId; done = m.done }
        }
    }

    private func chip(_ id: UUID?, _ name: String) -> some View {
        let on = stageId == id
        return Button { withAnimation { stageId = id } } label: {
            Text(name).font(BLFont.caption(13))
                .foregroundColor(on ? BLColor.graphite : BLColor.primaryText(.light))
                .padding(.vertical, 9).padding(.horizontal, 14)
                .background(Capsule().fill(on ? BLColor.safety : BLColor.cardAlt(.light)))
        }
    }

    private func save() {
        var m = milestone ?? Milestone(title: "", date: date)
        m.title = title.trimmingCharacters(in: .whitespaces)
        m.date = date; m.stageId = stageId; m.done = done
        onSave(m)
        presentation.wrappedValue.dismiss()
    }
}

// MARK: - Shift dates

struct ShiftDatesSheet: View {
    @Environment(\.presentationMode) private var presentation
    @Environment(\.colorScheme) private var scheme
    var currentEnd: Date
    var onApply: (Int) -> Void

    @State private var days = 0

    private var projectedEnd: Date { currentEnd.addingTimeInterval(TimeInterval(days * 86400)) }

    var body: some View {
        BLFormScaffold(title: "Shift Dates", saveTitle: "Apply",
                       saveDisabled: days == 0,
                       onCancel: { presentation.wrappedValue.dismiss() },
                       onSave: { onApply(days); presentation.wrappedValue.dismiss() }) {
            BLCard(accent: BLColor.safety) {
                VStack(spacing: 14) {
                    Text("Shift all milestones & handover").font(BLFont.headline(15))
                        .foregroundColor(BLColor.primaryText(scheme))
                    HStack {
                        stepButton("-7") { days -= 7 }
                        stepButton("-1") { days -= 1 }
                        Text("\(days > 0 ? "+" : "")\(days)d")
                            .font(BLFont.display(28)).foregroundColor(days == 0 ? BLColor.secondaryText(scheme) : BLColor.safety)
                            .frame(minWidth: 80)
                        stepButton("+1") { days += 1 }
                        stepButton("+7") { days += 7 }
                    }
                }
            }
            BLCard(accent: days == 0 ? BLColor.info : (days > 0 ? BLColor.danger : BLColor.success)) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("PROJECTED HANDOVER").font(BLFont.label(10)).tracking(1)
                        .foregroundColor(BLColor.secondaryText(scheme))
                    Text(projectedEnd, formatter: DateFmt.medium)
                        .font(BLFont.title(20)).foregroundColor(BLColor.primaryText(scheme))
                    Text(days == 0 ? "No change" :
                            (days > 0 ? "Handover pushed \(days) days later" : "Handover pulled \(-days) days earlier"))
                        .font(BLFont.caption(12)).foregroundColor(BLColor.secondaryText(scheme))
                }
            }
        }
    }

    private func stepButton(_ label: String, action: @escaping () -> Void) -> some View {
        Button { withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { action() } } label: {
            Text(label).font(BLFont.headline(15)).foregroundColor(BLColor.primaryText(scheme))
                .frame(width: 46, height: 40)
                .background(RoundedRectangle(cornerRadius: 10).fill(BLColor.cardAlt(scheme)))
        }
    }
}
