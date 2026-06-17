//
//  PunchListView.swift
//  BuildLedger
//
//  Screen 7 — Final Punch List. The list of last-mile snags; the project isn't
//  done until they're closed. Buttons 'Add Punch Item' / 'Mark Closed'.
//

import SwiftUI

struct PunchListView: View {
    @EnvironmentObject private var store: ProjectStore
    @Environment(\.colorScheme) private var scheme

    @State private var showAdd = false
    @State private var newTitle = ""
    @State private var toast = false
    @State private var toastMsg = ""

    private var open: [PunchItem] { store.data.punch.filter { !$0.closed } }
    private var closed: [PunchItem] { store.data.punch.filter { $0.closed } }

    var body: some View {
        BLScreen(
            title: "Final Punch List",
            primary: BLAction(title: "Add Punch Item", icon: "plus") { showAdd = true },
            secondary: BLAction(title: "Mark Closed", icon: "checkmark.circle") { closeAll() }
        ) {
            BLCard(accent: open.isEmpty ? BLColor.success : BLColor.warning) {
                HStack {
                    Image(systemName: open.isEmpty ? "checkmark.seal.fill" : "list.bullet.rectangle")
                        .font(.system(size: 26)).foregroundColor(open.isEmpty ? BLColor.success : BLColor.warning)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(open.isEmpty ? "Punch list clear" : "\(open.count) item(s) open")
                            .font(BLFont.headline(16)).foregroundColor(BLColor.primaryText(scheme))
                        Text(open.isEmpty ? "Ready to close out the project" : "Close these before sign-off")
                            .font(BLFont.caption(12)).foregroundColor(BLColor.secondaryText(scheme))
                    }
                    Spacer()
                }
            }

            if store.data.punch.isEmpty {
                BLEmptyState(icon: "checklist", title: "No punch items",
                             message: "Add small snags to track until they're fixed.")
            } else {
                if !open.isEmpty { BLSectionHeader(title: "Open", systemImage: "circle") }
                ForEach(open) { punchRow($0) }
                if !closed.isEmpty {
                    BLSectionHeader(title: "Closed", systemImage: "checkmark.circle")
                    ForEach(closed) { punchRow($0) }
                }
            }
        }
        .sheet(isPresented: $showAdd) {
            PunchEditSheet(rooms: store.data.rooms) { store.addPunch($0); toastMsg = "Punch item added"; toast = true }
        }
        .blToast(isShown: $toast, message: toastMsg)
    }

    private func punchRow(_ item: PunchItem) -> some View {
        BLListRow(accent: item.closed ? BLColor.success : BLColor.warning) {
            HStack(spacing: 10) {
                Button {
                    var x = item; x.closed.toggle(); store.updatePunch(x)
                    UISelectionFeedbackGenerator().selectionChanged()
                } label: {
                    Image(systemName: item.closed ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 20)).foregroundColor(item.closed ? BLColor.success : BLColor.secondaryText(scheme))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title).font(BLFont.headline(15))
                        .foregroundColor(BLColor.primaryText(scheme)).strikethrough(item.closed)
                    Text(store.roomName(item.roomId)).font(BLFont.caption(11))
                        .foregroundColor(BLColor.secondaryText(scheme))
                }
            }
        } trailing: {
            Button { withAnimation { store.deletePunch(item) } } label: {
                Image(systemName: "trash").foregroundColor(BLColor.danger)
            }
        }
    }

    private func closeAll() {
        guard !open.isEmpty else { toastMsg = "Nothing open to close"; toast = true; return }
        for i in open { var x = i; x.closed = true; store.updatePunch(x) }
        toastMsg = "All items closed"; toast = true
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}

// MARK: - Editor

struct PunchEditSheet: View {
    @Environment(\.presentationMode) private var presentation
    var rooms: [Room]
    var onSave: (PunchItem) -> Void

    @State private var title = ""
    @State private var roomId: UUID?

    var body: some View {
        BLFormScaffold(
            title: "Add Punch Item",
            saveDisabled: title.trimmingCharacters(in: .whitespaces).isEmpty,
            onCancel: { presentation.wrappedValue.dismiss() },
            onSave: {
                onSave(PunchItem(title: title.trimmingCharacters(in: .whitespaces), roomId: roomId))
                presentation.wrappedValue.dismiss()
            }
        ) {
            BLTextRow(label: "Item", placeholder: "e.g. Touch up skirting paint", text: $title, icon: "checklist")
            BLRoomPicker(rooms: rooms, selection: $roomId)
        }
    }
}
