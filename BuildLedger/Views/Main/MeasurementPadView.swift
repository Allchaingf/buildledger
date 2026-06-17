//
//  MeasurementPadView.swift
//  BuildLedger
//
//  Screen 13 — Measurements. Capture length/width/height + surplus per area and
//  compute floor area, wall area and material-with-waste. Saved to a room.
//  Buttons 'Add Measure' / 'Calculate'.
//

import SwiftUI

struct MeasurementPadView: View {
    @EnvironmentObject private var store: ProjectStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme

    var roomFilter: UUID? = nil

    @State private var showAdd = false
    @State private var editing: Measurement?
    @State private var showCalc = false
    @State private var toast = false
    @State private var toastMsg = ""

    private var items: [Measurement] {
        roomFilter == nil ? store.data.measurements
            : store.data.measurements.filter { $0.roomId == roomFilter }
    }
    private var totalFloor: Double { items.reduce(0) { $0 + $1.area } }
    private var totalWall: Double { items.reduce(0) { $0 + $1.wallArea } }
    private var totalSurplus: Double { items.reduce(0) { $0 + $1.areaWithSurplus } }

    var body: some View {
        BLScreen(
            title: "Measurements",
            primary: BLAction(title: "Add Measure", icon: "plus") { showAdd = true },
            secondary: BLAction(title: showCalc ? "Hide Calc" : "Calculate", icon: "function") {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { showCalc.toggle() }
            }
        ) {
            if showCalc { calcPanel }

            if items.isEmpty {
                BLEmptyState(icon: "ruler", title: "No measurements",
                             message: "Add a measure to calculate areas and material with waste allowance.")
            } else {
                ForEach(items) { m in
                    measurementCard(m)
                }
            }
        }
        .sheet(isPresented: $showAdd) {
            MeasurementEditSheet(rooms: store.data.rooms, defaultRoom: roomFilter) {
                store.addMeasurement($0); toastMsg = "Measurement saved"; toast = true
            }
        }
        .sheet(item: $editing) { m in
            MeasurementEditSheet(measurement: m, rooms: store.data.rooms, defaultRoom: roomFilter) {
                store.updateMeasurement($0); toastMsg = "Measurement updated"; toast = true
            }
        }
        .blToast(isShown: $toast, message: toastMsg)
    }

    private var calcPanel: some View {
        BLCard(accent: BLColor.info) {
            VStack(alignment: .leading, spacing: 10) {
                BLSectionHeader(title: "Calculated totals", systemImage: "function")
                calcRow("Floor area", totalFloor, settings.units.areaUnit, BLColor.info)
                calcRow("Wall area", totalWall, settings.units.areaUnit, BLColor.safety)
                calcRow("Floor + surplus", totalSurplus, settings.units.areaUnit, BLColor.success)
                Text("Surplus covers cutting waste so you order enough material.")
                    .font(BLFont.caption(11)).foregroundColor(BLColor.secondaryText(scheme))
            }
        }
    }

    private func calcRow(_ label: String, _ value: Double, _ unit: String, _ tint: Color) -> some View {
        HStack {
            Text(label).font(BLFont.body(14)).foregroundColor(BLColor.secondaryText(scheme))
            Spacer()
            Text("\(value, specifier: "%.2f") \(unit)")
                .font(BLFont.mono(15)).foregroundColor(tint)
        }
    }

    private func measurementCard(_ m: Measurement) -> some View {
        BLCard(padding: 14, accent: store.room(m.roomId)?.color ?? BLColor.info) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(m.label).font(BLFont.headline(16)).foregroundColor(BLColor.primaryText(scheme))
                    Spacer()
                    Text(store.roomName(m.roomId)).font(BLFont.caption(11))
                        .foregroundColor(BLColor.secondaryText(scheme))
                }
                HStack(spacing: 14) {
                    dim("L", m.length); dim("W", m.width); dim("H", m.height)
                    dim("+%", m.surplusPercent)
                }
                Divider().background(BLColor.hairline(scheme))
                HStack {
                    Text("Floor \(m.area, specifier: "%.1f")\(settings.units.areaUnit)")
                        .font(BLFont.caption(12)).foregroundColor(BLColor.info)
                    Spacer()
                    Text("Walls \(m.wallArea, specifier: "%.1f")\(settings.units.areaUnit)")
                        .font(BLFont.caption(12)).foregroundColor(BLColor.safety)
                    Spacer()
                    Text("≈\(m.areaWithSurplus, specifier: "%.1f")\(settings.units.areaUnit)")
                        .font(BLFont.caption(12)).foregroundColor(BLColor.success)
                }
                HStack {
                    Spacer()
                    Button { editing = m } label: {
                        Image(systemName: "square.and.pencil").foregroundColor(BLColor.secondaryText(scheme))
                    }
                    Button { withAnimation { store.deleteMeasurement(m) } } label: {
                        Image(systemName: "trash").foregroundColor(BLColor.danger)
                    }
                }
            }
        }
    }

    private func dim(_ label: String, _ value: Double) -> some View {
        VStack(spacing: 2) {
            Text("\(value, specifier: "%.1f")").font(BLFont.mono(14))
                .foregroundColor(BLColor.primaryText(scheme))
            Text(label).font(BLFont.label(9)).foregroundColor(BLColor.secondaryText(scheme))
        }
    }
}

// MARK: - Editor

struct MeasurementEditSheet: View {
    @Environment(\.presentationMode) private var presentation
    @EnvironmentObject private var settings: AppSettings

    var measurement: Measurement?
    var rooms: [Room]
    var defaultRoom: UUID?
    var onSave: (Measurement) -> Void

    @State private var label = ""
    @State private var roomId: UUID?
    @State private var length: Double = 0
    @State private var width: Double = 0
    @State private var height: Double = 0
    @State private var surplus: Double = 10

    private var liveArea: Double { length * width }
    private var liveWall: Double { 2 * (length + width) * height }

    var body: some View {
        BLFormScaffold(
            title: measurement == nil ? "Add Measurement" : "Edit Measurement",
            saveDisabled: label.trimmingCharacters(in: .whitespaces).isEmpty,
            onCancel: { presentation.wrappedValue.dismiss() },
            onSave: { save() }
        ) {
            BLTextRow(label: "Label", placeholder: "e.g. Floor / North wall", text: $label, icon: "ruler")
            BLRoomPicker(rooms: rooms, selection: $roomId)
            BLNumberField(label: "Length", value: $length, suffix: settings.units.lengthUnit)
            BLNumberField(label: "Width", value: $width, suffix: settings.units.lengthUnit)
            BLNumberField(label: "Height", value: $height, suffix: settings.units.lengthUnit)
            BLNumberField(label: "Surplus %", value: $surplus, suffix: "%")

            BLCard(accent: BLColor.success) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("LIVE CALCULATION").font(BLFont.label(10)).tracking(1)
                        .foregroundColor(BLColor.secondaryText(.dark))
                    HStack {
                        Text("Floor \(liveArea, specifier: "%.2f")\(settings.units.areaUnit)")
                            .font(BLFont.mono(14)).foregroundColor(BLColor.info)
                        Spacer()
                        Text("Walls \(liveWall, specifier: "%.2f")\(settings.units.areaUnit)")
                            .font(BLFont.mono(14)).foregroundColor(BLColor.safety)
                    }
                    Text("Floor + surplus ≈ \(liveArea * (1 + surplus/100), specifier: "%.2f")\(settings.units.areaUnit)")
                        .font(BLFont.mono(14)).foregroundColor(BLColor.success)
                }
            }
        }
        .onAppear {
            if let m = measurement {
                label = m.label; roomId = m.roomId; length = m.length
                width = m.width; height = m.height; surplus = m.surplusPercent
            } else { roomId = defaultRoom }
        }
    }

    private func save() {
        var m = measurement ?? Measurement(label: "")
        m.label = label.trimmingCharacters(in: .whitespaces)
        m.roomId = roomId; m.length = length; m.width = width
        m.height = height; m.surplusPercent = surplus
        onSave(m)
        presentation.wrappedValue.dismiss()
    }
}
