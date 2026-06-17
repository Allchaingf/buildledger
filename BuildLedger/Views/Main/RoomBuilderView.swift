//
//  RoomBuilderView.swift
//  BuildLedger
//
//  Screen 12 — Rooms & Zones. Cards with area, status, priority and color: the
//  backbone of the project structure. Buttons 'Create Room' / 'Edit Details'.
//  Includes RoomDetailView (per-room hub) and the RoomEditSheet editor.
//

import SwiftUI

struct RoomBuilderView: View {
    @EnvironmentObject private var store: ProjectStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme

    @State private var showAdd = false
    @State private var editing: Room?
    @State private var goIntake = false
    @State private var toast = false
    @State private var toastMsg = ""

    var body: some View {
        BLScreen(
            title: "Rooms & Zones",
            primary: BLAction(title: "Create Room", icon: "plus") { showAdd = true },
            secondary: BLAction(title: "Edit Details", icon: "square.dashed") { goIntake = true }
        ) {
            NavigationLink(destination: ProjectIntakeView(), isActive: $goIntake) { EmptyView() }
                .hidden().frame(height: 0)

            if store.data.rooms.isEmpty {
                BLEmptyState(icon: "square.dashed", title: "No rooms yet",
                             message: "Create rooms and zones to separate tasks, materials and costs.")
            } else {
                let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(store.data.rooms) { room in
                        NavigationLink(destination: RoomDetailView(room: room)) {
                            roomCard(room)
                        }.buttonStyle(PlainButtonStyle())
                    }
                }
            }
        }
        .sheet(isPresented: $showAdd) {
            RoomEditSheet { store.addRoom($0); toastMsg = "Room created"; toast = true }
        }
        .sheet(item: $editing) { room in
            RoomEditSheet(room: room) { store.updateRoom($0); toastMsg = "Room updated"; toast = true }
        }
        .blToast(isShown: $toast, message: toastMsg)
    }

    private func roomCard(_ room: Room) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: room.kind.icon).foregroundColor(room.color)
                    .frame(width: 38, height: 38)
                    .background(RoundedRectangle(cornerRadius: 10).fill(room.color.opacity(0.16)))
                Spacer()
                Button { editing = room } label: {
                    Image(systemName: "slider.horizontal.3").foregroundColor(BLColor.secondaryText(scheme))
                }
            }
            Text(room.name).font(BLFont.headline(16)).foregroundColor(BLColor.primaryText(scheme))
                .lineLimit(1)
            HStack(spacing: 6) {
                BLChip(text: room.status.label, color: room.status.color)
                BLChip(text: room.priority.label, color: room.priority.color)
            }
            BLProgressBar(value: store.roomProgress(room.id), tint: room.color, height: 7)
            HStack {
                Text("\(room.area, specifier: "%.0f") \(settings.units.areaUnit)")
                    .font(BLFont.caption(11)).foregroundColor(BLColor.secondaryText(scheme))
                Spacer()
                Text(settings.money(store.roomSpend(room.id)))
                    .font(BLFont.caption(11)).foregroundColor(BLColor.secondaryText(scheme))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: BLMetric.radius).fill(BLColor.card(scheme)))
        .overlay(RoundedRectangle(cornerRadius: BLMetric.radius).stroke(room.color.opacity(0.35), lineWidth: 1))
        .shadow(color: Color.black.opacity(scheme == .dark ? 0.3 : 0.05), radius: 10, y: 5)
    }
}

// MARK: - Room detail hub

struct RoomDetailView: View {
    @EnvironmentObject private var store: ProjectStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme
    var room: Room
    @State private var editing: Room?

    private var live: Room { store.room(room.id) ?? room }

    var body: some View {
        BLScreen(title: live.name) {
            BLCard(accent: live.color) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: live.kind.icon).font(.system(size: 22, weight: .bold))
                            .foregroundColor(live.color)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(live.name).font(BLFont.title(20)).foregroundColor(BLColor.primaryText(scheme))
                            Text("\(live.kind.label) · \(live.area, specifier: "%.0f") \(settings.units.areaUnit)")
                                .font(BLFont.caption(12)).foregroundColor(BLColor.secondaryText(scheme))
                        }
                        Spacer()
                        Button { editing = live } label: {
                            Image(systemName: "square.and.pencil").foregroundColor(BLColor.safety)
                        }
                    }
                    HStack(spacing: 8) {
                        BLChip(text: live.status.label, color: live.status.color, filled: true)
                        BLChip(text: "\(live.priority.label) priority", color: live.priority.color)
                    }
                    BLProgressBar(value: store.roomProgress(live.id), tint: live.color)
                    Text("\(Int(store.roomProgress(live.id) * 100))% of room tasks done")
                        .font(BLFont.caption(11)).foregroundColor(BLColor.secondaryText(scheme))
                    if !live.notes.isEmpty {
                        Text(live.notes).font(BLFont.body(14)).foregroundColor(BLColor.secondaryText(scheme))
                    }
                }
            }

            let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
            LazyVGrid(columns: columns, spacing: 12) {
                NavigationLink(destination: MeasurementPadView(roomFilter: live.id)) {
                    BLNavTile(title: "Measurements", icon: "ruler.fill", tint: BLColor.info,
                              badge: store.data.measurements.filter { $0.roomId == live.id }.count)
                }.buttonStyle(PlainButtonStyle())
                NavigationLink(destination: MaterialListView(roomFilter: live.id)) {
                    BLNavTile(title: "Materials", icon: "shippingbox.fill", tint: BLColor.safety,
                              badge: store.data.materials.filter { $0.roomId == live.id }.count)
                }.buttonStyle(PlainButtonStyle())
                NavigationLink(destination: QualityCheckView()) {
                    BLNavTile(title: "Quality Check", icon: "checkmark.seal.fill", tint: BLColor.success)
                }.buttonStyle(PlainButtonStyle())
                NavigationLink(destination: PunchListView()) {
                    BLNavTile(title: "Punch List", icon: "checkmark.rectangle", tint: BLColor.warning,
                              badge: store.data.punch.filter { $0.roomId == live.id && !$0.closed }.count)
                }.buttonStyle(PlainButtonStyle())
            }

            BLSectionHeader(title: "Room tasks", systemImage: "checklist")
            let tasks = store.data.tasks.filter { $0.roomId == live.id }
            if tasks.isEmpty {
                Text("No tasks assigned to this room.")
                    .font(BLFont.caption(13)).foregroundColor(BLColor.secondaryText(scheme))
            } else {
                ForEach(tasks) { t in
                    BLListRow(accent: t.status.color) {
                        Text(t.title).font(BLFont.headline(15)).foregroundColor(BLColor.primaryText(scheme))
                    } trailing: {
                        BLChip(text: t.status.label, color: t.status.color)
                    }
                }
            }
        }
        .sheet(item: $editing) { r in
            RoomEditSheet(room: r) { store.updateRoom($0) }
        }
    }
}

// MARK: - Room editor

struct RoomEditSheet: View {
    @Environment(\.presentationMode) private var presentation
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme

    var room: Room?
    var onSave: (Room) -> Void

    @State private var name = ""
    @State private var kind: AreaKind = .room
    @State private var area: Double = 0
    @State private var status: WorkStatus = .planned
    @State private var priority: Priority = .medium
    @State private var colorHex = Room.palette[0]
    @State private var notes = ""

    var body: some View {
        BLFormScaffold(
            title: room == nil ? "Create Room" : "Edit Room",
            saveDisabled: name.trimmingCharacters(in: .whitespaces).isEmpty,
            onCancel: { presentation.wrappedValue.dismiss() },
            onSave: { save() }
        ) {
            BLTextRow(label: "Name", placeholder: "e.g. Master Bedroom", text: $name, icon: "house")
            BLEnumPicker(label: "Kind", options: AreaKind.allCases, selection: $kind, title: { $0.label })
            BLNumberField(label: "Area", value: $area, suffix: settings.units.areaUnit)
            BLEnumPicker(label: "Status", options: WorkStatus.allCases, selection: $status,
                         title: { $0.label }, tint: { $0.color })
            BLEnumPicker(label: "Priority", options: Priority.allCases, selection: $priority,
                         title: { $0.label }, tint: { $0.color })
            BLFieldCard("Color tag") {
                HStack(spacing: 10) {
                    ForEach(Room.palette, id: \.self) { hex in
                        Circle().fill(Color(hex: hex))
                            .frame(width: 30, height: 30)
                            .overlay(Circle().stroke(Color.white, lineWidth: colorHex == hex ? 3 : 0))
                            .overlay(Circle().stroke(BLColor.hairline(scheme), lineWidth: 1))
                            .onTapGesture { withAnimation { colorHex = hex } }
                    }
                }
            }
            BLTextRow(label: "Notes", placeholder: "Optional", text: $notes)
        }
        .onAppear(perform: load)
    }

    private func load() {
        guard let r = room else { return }
        name = r.name; kind = r.kind; area = r.area; status = r.status
        priority = r.priority; colorHex = r.colorHex; notes = r.notes
    }

    private func save() {
        var r = room ?? Room(name: "")
        r.name = name.trimmingCharacters(in: .whitespaces)
        r.kind = kind; r.area = area; r.status = status
        r.priority = priority; r.colorHex = colorHex; r.notes = notes
        onSave(r)
        presentation.wrappedValue.dismiss()
    }
}
