//
//  CrewPlannerView.swift
//  BuildLedger
//
//  Screen 19 — Work Assignments. Note who's responsible as plain text (owner /
//  contractor / helper) — a local label, never an account. Buttons 'Assign Task'
//  / 'Set Role'.
//

import SwiftUI

struct CrewPlannerView: View {
    @EnvironmentObject private var store: ProjectStore
    @Environment(\.colorScheme) private var scheme

    @State private var showAdd = false
    @State private var showAssign = false
    @State private var toast = false
    @State private var toastMsg = ""

    var body: some View {
        BLScreen(
            title: "Work Assignments",
            primary: BLAction(title: "Assign Task", icon: "person.badge.plus") { showAdd = true },
            secondary: BLAction(title: "Set Role", icon: "person.2.fill") { showAssign = true }
        ) {
            if store.data.tasks.isEmpty {
                BLEmptyState(icon: "person.2", title: "No assignments",
                             message: "Add a task and note who's responsible — no account needed.")
            } else {
                ForEach(CrewRole.allCases) { role in
                    let tasks = store.data.tasks.filter { $0.role == role }
                    if !tasks.isEmpty {
                        roleSection(role, tasks)
                    }
                }
            }
        }
        .sheet(isPresented: $showAdd) {
            TaskEditSheet(rooms: store.data.rooms, stages: store.data.stages) {
                store.addTask($0); toastMsg = "Task assigned"; toast = true
            }.environmentObject(store)
        }
        .sheet(isPresented: $showAssign) { CrewAssignSheet().environmentObject(store) }
        .blToast(isShown: $toast, message: toastMsg)
    }

    private func roleSection(_ role: CrewRole, _ tasks: [WorkTask]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: role.icon).foregroundColor(BLColor.safety)
                Text(role.label.uppercased()).font(BLFont.label(11)).tracking(1)
                    .foregroundColor(BLColor.secondaryText(scheme))
                Text("\(tasks.count)").font(BLFont.label(10)).foregroundColor(.white)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Capsule().fill(BLColor.safety))
                Spacer()
            }
            ForEach(tasks) { task in
                BLListRow(accent: task.status.color) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(task.title).font(BLFont.headline(15)).foregroundColor(BLColor.primaryText(scheme))
                        Text(task.assignee.isEmpty ? "Unassigned" : task.assignee)
                            .font(BLFont.caption(12))
                            .foregroundColor(task.assignee.isEmpty ? BLColor.danger : BLColor.secondaryText(scheme))
                    }
                } trailing: {
                    BLChip(text: store.roomName(task.roomId), color: store.room(task.roomId)?.color ?? BLColor.info)
                }
            }
        }
    }
}

// MARK: - Bulk assign sheet

struct CrewAssignSheet: View {
    @Environment(\.presentationMode) private var presentation
    @EnvironmentObject private var store: ProjectStore
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        BLFormScaffold(title: "Assign Roles", saveTitle: "Done",
                       onCancel: { presentation.wrappedValue.dismiss() },
                       onSave: { presentation.wrappedValue.dismiss() }) {
            if store.data.tasks.isEmpty {
                BLEmptyState(icon: "person.2", title: "No tasks", message: "Add tasks first.")
            }
            ForEach(store.data.tasks) { task in
                BLCard(padding: 14, accent: task.status.color) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(task.title).font(BLFont.headline(15)).foregroundColor(BLColor.primaryText(scheme))
                        BLTextField(placeholder: "Responsible (text only)",
                                    text: Binding(
                                        get: { task.assignee },
                                        set: { var t = task; t.assignee = $0; store.updateTask(t) }),
                                    icon: "person")
                        BLEnumPicker(label: "Role", options: CrewRole.allCases,
                                     selection: Binding(
                                        get: { task.role },
                                        set: { var t = task; t.role = $0; store.updateTask(t) }),
                                     title: { $0.label })
                    }
                }
            }
        }
    }
}
