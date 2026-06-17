//
//  ProjectIntakeView.swift
//  BuildLedger
//
//  Screen 11 — New Work Area. Stage one or more areas (room / wall / floor /
//  exterior / utility) as a draft scope, then commit them all to the project.
//  Buttons 'Add Area' / 'Save Scope'.
//

import SwiftUI

struct ProjectIntakeView: View {
    @EnvironmentObject private var store: ProjectStore
    @Environment(\.colorScheme) private var scheme
    @Environment(\.presentationMode) private var presentation

    @State private var draft: [Room] = []
    @State private var name = ""
    @State private var kind: AreaKind = .room
    @State private var toast = false

    var body: some View {
        BLScreen(
            title: "New Work Area",
            subtitle: "Build a scope of areas, then save them into the project at once.",
            primary: BLAction(title: "Save Scope", icon: "tray.and.arrow.down.fill") { saveScope() },
            secondary: BLAction(title: "Add Area", icon: "plus") { addArea() }
        ) {
            BLCard {
                VStack(alignment: .leading, spacing: 12) {
                    BLSectionHeader(title: "New area", systemImage: "square.dashed")
                    BLTextField(placeholder: "Area name (e.g. North wall)", text: $name, icon: "pencil")
                    BLEnumPicker(label: "Kind", options: AreaKind.allCases, selection: $kind, title: { $0.label })
                    BLPrimaryButton(title: "Add to scope", icon: "plus.circle.fill") { addArea() }
                }
            }

            BLSectionHeader(title: "Draft scope (\(draft.count))", systemImage: "list.bullet.rectangle")
            if draft.isEmpty {
                BLEmptyState(icon: "square.stack.3d.up.slash", title: "No areas staged",
                             message: "Add areas above, then Save Scope to commit them.")
            } else {
                ForEach(draft) { area in
                    BLListRow(accent: area.color) {
                        HStack(spacing: 10) {
                            Image(systemName: area.kind.icon).foregroundColor(area.color)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(area.name).font(BLFont.headline(15))
                                    .foregroundColor(BLColor.primaryText(scheme))
                                Text(area.kind.label).font(BLFont.caption(11))
                                    .foregroundColor(BLColor.secondaryText(scheme))
                            }
                        }
                    } trailing: {
                        Button { withAnimation { draft.removeAll { $0.id == area.id } } } label: {
                            Image(systemName: "minus.circle.fill").foregroundColor(BLColor.danger)
                        }
                    }
                }
            }
        }
        .blToast(isShown: $toast, message: "Scope saved to project")
    }

    private func addArea() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        let hex = Room.palette[(store.data.rooms.count + draft.count) % Room.palette.count]
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            draft.append(Room(name: trimmed, kind: kind, colorHex: hex))
        }
        name = ""
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func saveScope() {
        guard !draft.isEmpty else { return }
        for area in draft { store.addRoom(area) }
        draft.removeAll()
        toast = true
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            presentation.wrappedValue.dismiss()
        }
    }
}
