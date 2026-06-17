//
//  IssueLogView.swift
//  BuildLedger
//
//  Screen 2 — Issues & Blockers. Log defects, delays, shortages and questions.
//  Open high-priority issues surface on the Dashboard Risk Center.
//  Buttons 'Add Issue' / 'Resolve'.
//

import SwiftUI

struct IssueLogView: View {
    @EnvironmentObject private var store: ProjectStore
    @Environment(\.colorScheme) private var scheme

    @State private var showAdd = false
    @State private var editing: Issue?
    @State private var filterOpenOnly = true
    @State private var toast = false
    @State private var toastMsg = ""

    private var open: [Issue] { store.data.issues.filter { !$0.resolved } }
    private var shown: [Issue] {
        filterOpenOnly ? open
            : store.data.issues.sorted { !$0.resolved && $1.resolved }
    }

    var body: some View {
        BLScreen(
            title: "Issues & Blockers",
            primary: BLAction(title: "Add Issue", icon: "plus") { showAdd = true },
            secondary: BLAction(title: "Resolve All", icon: "checkmark.circle") { resolveAll() }
        ) {
            HStack(spacing: 8) {
                filterPill("Open (\(open.count))", on: filterOpenOnly) { filterOpenOnly = true }
                filterPill("All (\(store.data.issues.count))", on: !filterOpenOnly) { filterOpenOnly = false }
            }

            if shown.isEmpty {
                BLEmptyState(icon: "checkmark.seal", title: "No issues",
                             message: filterOpenOnly ? "No open blockers — nice." : "Nothing logged yet.")
            } else {
                ForEach(shown) { issue in issueCard(issue) }
            }
        }
        .sheet(isPresented: $showAdd) {
            IssueEditSheet(rooms: store.data.rooms) { store.addIssue($0); toastMsg = "Issue logged"; toast = true }
        }
        .sheet(item: $editing) { i in
            IssueEditSheet(issue: i, rooms: store.data.rooms) { store.updateIssue($0); toastMsg = "Issue updated"; toast = true }
        }
        .blToast(isShown: $toast, message: toastMsg)
    }

    private func filterPill(_ text: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button { withAnimation { action() } } label: {
            Text(text).font(BLFont.caption(13))
                .foregroundColor(on ? BLColor.graphite : BLColor.secondaryText(scheme))
                .padding(.vertical, 8).padding(.horizontal, 14)
                .background(Capsule().fill(on ? BLColor.safety : BLColor.cardAlt(scheme)))
        }
    }

    private func issueCard(_ issue: Issue) -> some View {
        BLCard(padding: 14, accent: issue.resolved ? BLColor.success : issue.priority.color) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    Image(systemName: issue.kind.icon)
                        .foregroundColor(issue.resolved ? BLColor.success : issue.priority.color)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(issue.title).font(BLFont.headline(16))
                            .foregroundColor(BLColor.primaryText(scheme))
                            .strikethrough(issue.resolved)
                        Text("\(issue.kind.label) · \(store.roomName(issue.roomId))")
                            .font(BLFont.caption(11)).foregroundColor(BLColor.secondaryText(scheme))
                    }
                    Spacer()
                    BLChip(text: issue.priority.label, color: issue.priority.color)
                }
                if !issue.detail.isEmpty {
                    Text(issue.detail).font(BLFont.body(13)).foregroundColor(BLColor.secondaryText(scheme))
                }
                HStack(spacing: 12) {
                    Button { withAnimation { store.toggleIssueResolved(issue) } } label: {
                        Label(issue.resolved ? "Reopen" : "Resolve",
                              systemImage: issue.resolved ? "arrow.uturn.backward" : "checkmark.circle.fill")
                            .font(BLFont.caption(12))
                            .foregroundColor(issue.resolved ? BLColor.warning : BLColor.success)
                    }
                    Spacer()
                    Button { editing = issue } label: {
                        Image(systemName: "square.and.pencil").foregroundColor(BLColor.secondaryText(scheme))
                    }
                    Button { withAnimation { store.deleteIssue(issue) } } label: {
                        Image(systemName: "trash").foregroundColor(BLColor.danger)
                    }
                }
            }
        }
    }

    private func resolveAll() {
        guard !open.isEmpty else { toastMsg = "No open issues"; toast = true; return }
        for i in open { store.toggleIssueResolved(i) }
        toastMsg = "All issues resolved"; toast = true
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}

// MARK: - Editor

struct IssueEditSheet: View {
    @Environment(\.presentationMode) private var presentation
    var issue: Issue?
    var rooms: [Room]
    var onSave: (Issue) -> Void

    @State private var title = ""
    @State private var detail = ""
    @State private var kind: IssueKind = .defect
    @State private var priority: Priority = .medium
    @State private var roomId: UUID?

    var body: some View {
        BLFormScaffold(
            title: issue == nil ? "Add Issue" : "Edit Issue",
            saveDisabled: title.trimmingCharacters(in: .whitespaces).isEmpty,
            onCancel: { presentation.wrappedValue.dismiss() },
            onSave: { save() }
        ) {
            BLTextRow(label: "Title", placeholder: "e.g. Tiles back-ordered", text: $title, icon: "exclamationmark.bubble")
            BLTextRow(label: "Detail", placeholder: "What's the blocker?", text: $detail)
            BLEnumPicker(label: "Type", options: IssueKind.allCases, selection: $kind, title: { $0.label })
            BLEnumPicker(label: "Priority", options: Priority.allCases, selection: $priority,
                         title: { $0.label }, tint: { $0.color })
            BLRoomPicker(rooms: rooms, selection: $roomId)
        }
        .onAppear {
            if let i = issue {
                title = i.title; detail = i.detail; kind = i.kind
                priority = i.priority; roomId = i.roomId
            }
        }
    }

    private func save() {
        var i = issue ?? Issue(title: "")
        i.title = title.trimmingCharacters(in: .whitespaces)
        i.detail = detail; i.kind = kind; i.priority = priority; i.roomId = roomId
        onSave(i)
        presentation.wrappedValue.dismiss()
    }
}
