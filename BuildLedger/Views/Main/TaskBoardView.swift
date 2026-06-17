//
//  TaskBoardView.swift
//  BuildLedger
//
//  Screen 18 — Project Tasks. Kanban across planned / active / blocked / done.
//  Each task is tied to a room and stage. Buttons 'New Task' / 'Set Due Date'.
//  Also hosts TaskEditSheet, reused by Dashboard and Crew Planner.
//

import SwiftUI

struct TaskBoardView: View {
    @EnvironmentObject private var store: ProjectStore
    @Environment(\.colorScheme) private var scheme

    @State private var editing: WorkTask?
    @State private var showAdd = false
    @State private var showSchedule = false
    @State private var toast = false
    @State private var toastMsg = ""

    var body: some View {
        BLScreen(
            title: "Project Tasks",
            primary: BLAction(title: "New Task", icon: "plus") { showAdd = true },
            secondary: BLAction(title: "Set Due Date", icon: "calendar.badge.plus") { showSchedule = true },
            scroll: false
        ) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 14) {
                    ForEach(WorkStatus.allCases) { status in
                        column(status)
                    }
                }
                .padding(16)
                .padding(.bottom, 110)
            }
        }
        .sheet(isPresented: $showAdd) {
            TaskEditSheet(rooms: store.data.rooms, stages: store.data.stages) {
                store.addTask($0); toastMsg = "Task added"; toast = true
            }.environmentObject(store)
        }
        .sheet(item: $editing) { task in
            TaskEditSheet(task: task, rooms: store.data.rooms, stages: store.data.stages) {
                store.updateTask($0); toastMsg = "Task updated"; toast = true
            }.environmentObject(store)
        }
        .sheet(isPresented: $showSchedule) {
            TaskScheduleSheet().environmentObject(store)
        }
        .blToast(isShown: $toast, message: toastMsg)
    }

    private func column(_ status: WorkStatus) -> some View {
        let items = store.data.tasks.filter { $0.status == status }
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: status.icon).foregroundColor(status.color)
                Text(status.label).font(BLFont.headline(15)).foregroundColor(BLColor.primaryText(scheme))
                Text("\(items.count)").font(BLFont.label(11))
                    .foregroundColor(.white).padding(.horizontal, 7).padding(.vertical, 2)
                    .background(Capsule().fill(status.color))
            }
            if items.isEmpty {
                Text("No tasks").font(BLFont.caption(12))
                    .foregroundColor(BLColor.secondaryText(scheme))
                    .frame(maxWidth: .infinity, minHeight: 60)
                    .background(RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [4,4]))
                        .foregroundColor(BLColor.hairline(scheme)))
            } else {
                ForEach(items) { task in
                    taskCard(task)
                }
            }
        }
        .frame(width: 250, alignment: .leading)
    }

    private func taskCard(_ task: WorkTask) -> some View {
        BLCard(padding: 12, accent: task.status.color) {
            VStack(alignment: .leading, spacing: 8) {
                Text(task.title).font(BLFont.headline(15))
                    .foregroundColor(BLColor.primaryText(scheme))
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 6) {
                    Circle().fill(store.room(task.roomId)?.color ?? BLColor.secondaryText(scheme))
                        .frame(width: 8, height: 8)
                    Text(store.roomName(task.roomId)).font(BLFont.caption(11))
                        .foregroundColor(BLColor.secondaryText(scheme))
                }
                HStack {
                    Label(task.role.label, systemImage: task.role.icon)
                        .font(BLFont.caption(11)).foregroundColor(BLColor.secondaryText(scheme))
                    Spacer()
                    if let due = task.dueDate {
                        Text(due, formatter: DateFmt.short)
                            .font(BLFont.caption(11)).foregroundColor(BLColor.info)
                    }
                }
                HStack(spacing: 8) {
                    ForEach(nextStatuses(task.status), id: \.self) { ns in
                        Button {
                            withAnimation { store.setTaskStatus(task, ns) }
                            UISelectionFeedbackGenerator().selectionChanged()
                        } label: {
                            Text(moveLabel(ns)).font(BLFont.label(10))
                                .foregroundColor(ns.color)
                                .padding(.vertical, 5).padding(.horizontal, 9)
                                .background(Capsule().fill(ns.color.opacity(0.15)))
                        }
                    }
                    Spacer()
                    Button { editing = task } label: {
                        Image(systemName: "square.and.pencil").foregroundColor(BLColor.secondaryText(scheme))
                    }
                    Button { withAnimation { store.deleteTask(task) } } label: {
                        Image(systemName: "trash").foregroundColor(BLColor.danger)
                    }
                }
            }
        }
    }

    private func nextStatuses(_ s: WorkStatus) -> [WorkStatus] {
        switch s {
        case .planned: return [.active, .blocked]
        case .active:  return [.done, .blocked]
        case .blocked: return [.active]
        case .done:    return [.active]
        }
    }
    private func moveLabel(_ s: WorkStatus) -> String {
        switch s {
        case .active: return "▶ Start"
        case .done:   return "✓ Done"
        case .blocked: return "⛔ Block"
        case .planned: return "Plan"
        }
    }
}

// MARK: - Task editor (add / edit) — reused across screens

struct TaskEditSheet: View {
    @Environment(\.presentationMode) private var presentation
    @EnvironmentObject private var store: ProjectStore

    var task: WorkTask?
    var rooms: [Room]
    var stages: [Stage]
    var onSave: (WorkTask) -> Void

    @State private var title = ""
    @State private var detail = ""
    @State private var roomId: UUID?
    @State private var stageId: UUID?
    @State private var status: WorkStatus = .planned
    @State private var assignee = ""
    @State private var role: CrewRole = .owner
    @State private var hasDue = false
    @State private var due = Date().addingTimeInterval(86400 * 2)
    @State private var notify = false

    var body: some View {
        BLFormScaffold(
            title: task == nil ? "New Task" : "Edit Task",
            saveDisabled: title.trimmingCharacters(in: .whitespaces).isEmpty,
            onCancel: { presentation.wrappedValue.dismiss() },
            onSave: { save() }
        ) {
            BLTextRow(label: "Title", placeholder: "e.g. Tile kitchen wall", text: $title, icon: "checklist")
            BLTextRow(label: "Detail", placeholder: "Optional notes", text: $detail)
            BLRoomPicker(rooms: rooms, selection: $roomId)
            BLFieldCard("Stage") {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        stageChip(nil, "No stage")
                        ForEach(stages.sorted { $0.order < $1.order }) { s in
                            stageChip(s.id, s.name)
                        }
                    }
                }
            }
            BLEnumPicker(label: "Status", options: WorkStatus.allCases, selection: $status,
                         title: { $0.label }, tint: { $0.color })
            BLTextRow(label: "Assignee (text only — no account)", placeholder: "e.g. Owner / Contractor A", text: $assignee, icon: "person")
            BLEnumPicker(label: "Role", options: CrewRole.allCases, selection: $role, title: { $0.label })
            BLToggleRow(label: "Set due date", isOn: $hasDue)
            if hasDue {
                BLDateRow(label: "Due", date: $due)
                BLToggleRow(label: "Local reminder",
                            subtitle: "Schedules an on-device notification", isOn: $notify)
            }
        }
        .onAppear(perform: load)
    }

    private func stageChip(_ id: UUID?, _ name: String) -> some View {
        let selected = stageId == id
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { stageId = id }
        } label: {
            Text(name).font(BLFont.caption(13))
                .foregroundColor(selected ? BLColor.graphite : BLColor.primaryText(.light))
                .padding(.vertical, 9).padding(.horizontal, 14)
                .background(Capsule().fill(selected ? BLColor.safety : BLColor.cardAlt(.light)))
        }
    }

    private func load() {
        guard let t = task else { return }
        title = t.title; detail = t.detail; roomId = t.roomId; stageId = t.stageId
        status = t.status; assignee = t.assignee; role = t.role
        if let d = t.dueDate { hasDue = true; due = d }
        notify = t.notify
    }

    private func save() {
        var t = task ?? WorkTask(title: "")
        t.title = title.trimmingCharacters(in: .whitespaces)
        t.detail = detail; t.roomId = roomId; t.stageId = stageId
        t.status = status; t.assignee = assignee; t.role = role
        t.dueDate = hasDue ? due : nil
        t.notify = hasDue && notify
        if t.notify { NotificationManager.shared.requestAuthorization { _ in } }
        onSave(t)
        presentation.wrappedValue.dismiss()
    }
}

// MARK: - Bulk scheduling sheet ('Set Due Date')

struct TaskScheduleSheet: View {
    @Environment(\.presentationMode) private var presentation
    @EnvironmentObject private var store: ProjectStore
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        BLFormScaffold(title: "Set Due Dates", saveTitle: "Done",
                       onCancel: { presentation.wrappedValue.dismiss() },
                       onSave: { presentation.wrappedValue.dismiss() }) {
            if store.data.tasks.isEmpty {
                BLEmptyState(icon: "calendar", title: "No tasks", message: "Add tasks first.")
            }
            ForEach(store.data.tasks) { task in
                schedulingRow(task)
            }
        }
    }

    private func schedulingRow(_ task: WorkTask) -> some View {
        let binding = Binding<Date>(
            get: { task.dueDate ?? Date().addingTimeInterval(86400) },
            set: { newDate in
                var t = task; t.dueDate = newDate; store.updateTask(t)
            })
        return BLCard(padding: 14, accent: task.status.color) {
            VStack(alignment: .leading, spacing: 8) {
                Text(task.title).font(BLFont.headline(15)).foregroundColor(BLColor.primaryText(scheme))
                HStack {
                    DatePicker("", selection: binding, displayedComponents: .date)
                        .labelsHidden().accentColor(BLColor.safety)
                    Spacer()
                    if task.dueDate != nil {
                        Button {
                            var t = task; t.dueDate = nil; t.notify = false; store.updateTask(t)
                        } label: {
                            Text("Clear").font(BLFont.caption(12)).foregroundColor(BLColor.danger)
                        }
                    }
                }
                Toggle(isOn: Binding(
                    get: { task.notify },
                    set: { on in
                        var t = task; t.notify = on
                        if on, t.dueDate == nil { t.dueDate = Date().addingTimeInterval(86400) }
                        store.updateTask(t)
                        if on { NotificationManager.shared.requestAuthorization { _ in } }
                    })) {
                    Text("Local reminder").font(BLFont.caption(12))
                        .foregroundColor(BLColor.secondaryText(scheme))
                }
                .toggleStyle(SwitchToggleStyle(tint: BLColor.safety))
            }
        }
    }
}
