//
//  ProgressAnalyticsView.swift
//  BuildLedger
//
//  Screen 8 — Progress Trends. Completion by room and stage, with an optional
//  stage filter and plan-vs-done compare. Buttons 'Filter Stage' / 'Compare'.
//

import SwiftUI

struct ProgressAnalyticsView: View {
    @EnvironmentObject private var store: ProjectStore
    @Environment(\.colorScheme) private var scheme

    @State private var showStageFilter = false
    @State private var stageFilter: UUID? = nil
    @State private var compare = false

    private var tasks: [WorkTask] {
        stageFilter == nil ? store.data.tasks : store.data.tasks.filter { $0.stageId == stageFilter }
    }
    private var doneCount: Int { tasks.filter { $0.status == .done }.count }

    var body: some View {
        BLScreen(
            title: "Progress Trends",
            primary: BLAction(title: "Filter Stage", icon: "line.horizontal.3.decrease.circle") {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { showStageFilter.toggle() }
            },
            secondary: BLAction(title: compare ? "Hide Compare" : "Compare", icon: "chart.bar.xaxis") {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { compare.toggle() }
            }
        ) {
            if showStageFilter { stageFilterBar }

            // Overall
            BLCard(accent: BLColor.success) {
                VStack(alignment: .leading, spacing: 10) {
                    BLSectionHeader(title: "Overall completion", systemImage: "chart.line.uptrend.xyaxis")
                    HStack(alignment: .bottom, spacing: 10) {
                        Text("\(tasks.isEmpty ? 0 : Int(Double(doneCount) / Double(tasks.count) * 100))%")
                            .font(BLFont.display(40)).foregroundColor(BLColor.success)
                        Text("\(doneCount)/\(tasks.count) tasks")
                            .font(BLFont.caption(13)).foregroundColor(BLColor.secondaryText(scheme))
                            .padding(.bottom, 8)
                        Spacer()
                    }
                    BLProgressBar(value: tasks.isEmpty ? 0 : Double(doneCount) / Double(tasks.count),
                                  tint: BLColor.success)
                }
            }

            // Status breakdown
            BLCard {
                VStack(alignment: .leading, spacing: 12) {
                    BLSectionHeader(title: "By status", systemImage: "square.stack.3d.up")
                    ForEach(WorkStatus.allCases) { status in
                        let count = tasks.filter { $0.status == status }.count
                        HStack(spacing: 10) {
                            Image(systemName: status.icon).foregroundColor(status.color).frame(width: 22)
                            Text(status.label).font(BLFont.body(14)).foregroundColor(BLColor.primaryText(scheme))
                                .frame(width: 70, alignment: .leading)
                            GeometryReader { geo in
                                Capsule().fill(status.color.opacity(0.25))
                                    .overlay(
                                        Capsule().fill(status.color)
                                            .frame(width: tasks.isEmpty ? 0 :
                                                    geo.size.width * CGFloat(count) / CGFloat(max(1, tasks.count))),
                                        alignment: .leading
                                    )
                            }.frame(height: 14)
                            Text("\(count)").font(BLFont.mono(13)).foregroundColor(BLColor.secondaryText(scheme))
                                .frame(width: 26, alignment: .trailing)
                        }
                    }
                }
            }

            // Per-room chart
            if !store.data.rooms.isEmpty {
                BLCard(accent: BLColor.info) {
                    VStack(alignment: .leading, spacing: 10) {
                        BLSectionHeader(title: "By room", systemImage: "house")
                        BLBarChart(data: store.data.rooms.map { room in
                            let rt = tasks.filter { $0.roomId == room.id }
                            let done = Double(rt.filter { $0.status == .done }.count)
                            return (room.name, done, compare ? Double(rt.count) : nil)
                        }, tint: BLColor.success, secondaryTint: BLColor.info)
                        .frame(height: 150)
                        if compare {
                            HStack(spacing: 16) {
                                legend(BLColor.success, "Done"); legend(BLColor.info, "Total")
                            }
                        }
                    }
                }
            }

            // Per-stage chart
            if !store.data.stages.isEmpty {
                BLCard(accent: BLColor.safety) {
                    VStack(alignment: .leading, spacing: 10) {
                        BLSectionHeader(title: "By stage", systemImage: "list.bullet.indent")
                        BLBarChart(data: store.data.stages.sorted { $0.order < $1.order }.map { stage in
                            let st = store.data.tasks.filter { $0.stageId == stage.id }
                            let done = Double(st.filter { $0.status == .done }.count)
                            return (stage.name, done, compare ? Double(st.count) : nil)
                        }, tint: BLColor.safety, secondaryTint: BLColor.info)
                        .frame(height: 150)
                    }
                }
            }
        }
    }

    private var stageFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                pill("All stages", on: stageFilter == nil) { stageFilter = nil }
                ForEach(store.data.stages.sorted { $0.order < $1.order }) { s in
                    pill(s.name, on: stageFilter == s.id) { stageFilter = s.id }
                }
            }
        }
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    private func pill(_ text: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button { withAnimation { action() } } label: {
            Text(text).font(BLFont.caption(13))
                .foregroundColor(on ? BLColor.graphite : BLColor.primaryText(scheme))
                .padding(.vertical, 8).padding(.horizontal, 14)
                .background(Capsule().fill(on ? BLColor.safety : BLColor.cardAlt(scheme)))
        }
    }

    private func legend(_ c: Color, _ t: String) -> some View {
        HStack(spacing: 5) {
            RoundedRectangle(cornerRadius: 2).fill(c).frame(width: 12, height: 12)
            Text(t).font(BLFont.caption(11)).foregroundColor(BLColor.secondaryText(scheme))
        }
    }
}
