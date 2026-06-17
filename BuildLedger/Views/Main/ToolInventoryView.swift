//
//  ToolInventoryView.swift
//  BuildLedger
//
//  Screen 21 — Tools & Equipment. Track tools, rentals and consumables by status
//  (available / needed / missing). Buttons 'Add Tool' / 'Set Status'.
//

import SwiftUI

struct ToolInventoryView: View {
    @EnvironmentObject private var store: ProjectStore
    @Environment(\.colorScheme) private var scheme

    @State private var showAdd = false
    @State private var editing: Tool?
    @State private var filter: ToolStatus? = nil
    @State private var toast = false
    @State private var toastMsg = ""

    private var shown: [Tool] {
        filter == nil ? store.data.tools : store.data.tools.filter { $0.status == filter }
    }

    var body: some View {
        BLScreen(
            title: "Tools & Equipment",
            primary: BLAction(title: "Add Tool", icon: "plus") { showAdd = true },
            secondary: BLAction(title: "Set Status", icon: "arrow.triangle.2.circlepath") { cycleNeeded() }
        ) {
            // status filter + counts
            HStack(spacing: 8) {
                statusPill(nil, "All", store.data.tools.count)
                ForEach(ToolStatus.allCases) { s in
                    statusPill(s, s.label, store.data.tools.filter { $0.status == s }.count)
                }
            }

            if shown.isEmpty {
                BLEmptyState(icon: "wrench.and.screwdriver", title: "No tools",
                             message: "Add tools and equipment, then track availability.")
            } else {
                ForEach(shown) { tool in toolCard(tool) }
            }
        }
        .sheet(isPresented: $showAdd) {
            ToolEditSheet { store.addTool($0); toastMsg = "Tool added"; toast = true }
        }
        .sheet(item: $editing) { t in
            ToolEditSheet(tool: t) { store.updateTool($0); toastMsg = "Tool updated"; toast = true }
        }
        .blToast(isShown: $toast, message: toastMsg)
    }

    private func statusPill(_ s: ToolStatus?, _ label: String, _ count: Int) -> some View {
        let on = filter == s
        let color = s?.color ?? BLColor.safety
        return Button { withAnimation { filter = s } } label: {
            HStack(spacing: 5) {
                Text(label).font(BLFont.caption(12))
                Text("\(count)").font(BLFont.label(10))
            }
            .foregroundColor(on ? BLColor.graphite : BLColor.primaryText(scheme))
            .padding(.vertical, 8).padding(.horizontal, 12)
            .background(Capsule().fill(on ? color : BLColor.cardAlt(scheme)))
        }
    }

    private func toolCard(_ tool: Tool) -> some View {
        BLCard(padding: 14, accent: tool.status.color) {
            HStack(spacing: 12) {
                Image(systemName: tool.isRental ? "shippingbox.fill" : "wrench.fill")
                    .foregroundColor(tool.status.color)
                    .frame(width: 40, height: 40)
                    .background(RoundedRectangle(cornerRadius: 10).fill(tool.status.color.opacity(0.15)))
                VStack(alignment: .leading, spacing: 2) {
                    Text(tool.name).font(BLFont.headline(16)).foregroundColor(BLColor.primaryText(scheme))
                    HStack(spacing: 6) {
                        if tool.isRental { BLChip(text: "Rental", color: BLColor.info) }
                        if !tool.notes.isEmpty {
                            Text(tool.notes).font(BLFont.caption(11)).foregroundColor(BLColor.secondaryText(scheme)).lineLimit(1)
                        }
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 8) {
                    Button { cycleStatus(tool); UISelectionFeedbackGenerator().selectionChanged() } label: {
                        BLChip(text: tool.status.label, color: tool.status.color, filled: true)
                    }
                    HStack(spacing: 10) {
                        Button { editing = tool } label: {
                            Image(systemName: "square.and.pencil").foregroundColor(BLColor.secondaryText(scheme))
                        }
                        Button { withAnimation { store.deleteTool(tool) } } label: {
                            Image(systemName: "trash").foregroundColor(BLColor.danger)
                        }
                    }
                }
            }
        }
    }

    private func cycleStatus(_ tool: Tool) {
        var t = tool
        switch t.status {
        case .available: t.status = .needed
        case .needed:    t.status = .missing
        case .missing:   t.status = .available
        }
        store.updateTool(t)
    }

    private func cycleNeeded() {
        let missing = store.data.tools.filter { $0.status == .missing }
        if let first = missing.first {
            var t = first; t.status = .available; store.updateTool(t)
            toastMsg = "\(t.name) marked available"; toast = true
        } else {
            toastMsg = "No missing tools"; toast = true
        }
    }
}

// MARK: - Editor

struct ToolEditSheet: View {
    @Environment(\.presentationMode) private var presentation
    var tool: Tool?
    var onSave: (Tool) -> Void

    @State private var name = ""
    @State private var status: ToolStatus = .available
    @State private var isRental = false
    @State private var notes = ""

    var body: some View {
        BLFormScaffold(
            title: tool == nil ? "Add Tool" : "Edit Tool",
            saveDisabled: name.trimmingCharacters(in: .whitespaces).isEmpty,
            onCancel: { presentation.wrappedValue.dismiss() },
            onSave: { save() }
        ) {
            BLTextRow(label: "Name", placeholder: "e.g. Tile cutter", text: $name, icon: "wrench")
            BLEnumPicker(label: "Status", options: ToolStatus.allCases, selection: $status,
                         title: { $0.label }, tint: { $0.color })
            BLToggleRow(label: "Rental / consumable", isOn: $isRental)
            BLTextRow(label: "Notes", placeholder: "Optional", text: $notes)
        }
        .onAppear {
            if let t = tool { name = t.name; status = t.status; isRental = t.isRental; notes = t.notes }
        }
    }

    private func save() {
        var t = tool ?? Tool(name: "")
        t.name = name.trimmingCharacters(in: .whitespaces)
        t.status = status; t.isRental = isRental; t.notes = notes
        onSave(t)
        presentation.wrappedValue.dismiss()
    }
}
