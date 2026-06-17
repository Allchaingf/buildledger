//
//  ReportBuilderView.swift
//  BuildLedger
//
//  Screen 10 — Build Report. Compose a report from progress, budget, risks and
//  tasks, preview it, then export a real PDF via the share sheet.
//  Buttons 'Generate Report' / 'Export PDF'.
//

import SwiftUI

struct ReportBuilderView: View {
    @EnvironmentObject private var store: ProjectStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme

    @State private var incProgress = true
    @State private var incBudget = true
    @State private var incRisks = true
    @State private var incTasks = true
    @State private var incMaterials = false

    @State private var generated: [ReportPDF.Section] = []
    @State private var pdfURL: URL?
    @State private var showShare = false
    @State private var toast = false
    @State private var toastMsg = ""

    var body: some View {
        BLScreen(
            title: "Build Report",
            primary: BLAction(title: "Generate Report", icon: "doc.text.magnifyingglass") { generate() },
            secondary: BLAction(title: "Export PDF", icon: "square.and.arrow.up") { exportPDF() }
        ) {
            BLCard(accent: BLColor.safety) {
                VStack(alignment: .leading, spacing: 12) {
                    BLSectionHeader(title: "Sections to include", systemImage: "checklist")
                    toggle("Progress summary", $incProgress)
                    toggle("Budget & forecast", $incBudget)
                    toggle("Risks & blockers", $incRisks)
                    toggle("Task list", $incTasks)
                    toggle("Materials", $incMaterials)
                }
            }

            if generated.isEmpty {
                BLEmptyState(icon: "doc.richtext", title: "No report yet",
                             message: "Pick sections and tap Generate Report to preview, then Export PDF.")
            } else {
                BLSectionHeader(title: "Preview", systemImage: "eye")
                ForEach(Array(generated.enumerated()), id: \.offset) { _, section in
                    BLCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(section.title).font(BLFont.headline(15)).foregroundColor(BLColor.safety)
                            ForEach(Array(section.lines.enumerated()), id: \.offset) { _, line in
                                HStack(alignment: .top, spacing: 8) {
                                    Text("•").foregroundColor(BLColor.secondaryText(scheme))
                                    Text(line).font(BLFont.body(13)).foregroundColor(BLColor.primaryText(scheme))
                                }
                            }
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showShare) {
            if let url = pdfURL { ShareSheet(items: [url]) }
        }
        .blToast(isShown: $toast, message: toastMsg)
    }

    private func toggle(_ label: String, _ binding: Binding<Bool>) -> some View {
        Button { withAnimation { binding.wrappedValue.toggle() } } label: {
            HStack {
                Image(systemName: binding.wrappedValue ? "checkmark.square.fill" : "square")
                    .foregroundColor(binding.wrappedValue ? BLColor.safety : BLColor.secondaryText(scheme))
                Text(label).font(BLFont.body(15)).foregroundColor(BLColor.primaryText(scheme))
                Spacer()
            }
        }
    }

    private func buildSections() -> [ReportPDF.Section] {
        var sections: [ReportPDF.Section] = []

        if incProgress {
            let doneCount = store.data.tasks.filter { $0.status == .done }.count
            let totalCount = store.data.tasks.count
            let pct = Int(store.taskProgress * 100)
            var lines = [
                "Overall completion: \(pct)% (\(doneCount)/\(totalCount) tasks)",
                "Rooms: \(store.data.rooms.count) · Stages: \(store.data.stages.count)",
                "Open punch items: \(store.openPunch)"
            ]
            for room in store.data.rooms {
                let rp = Int(store.roomProgress(room.id) * 100)
                lines.append("\(room.name): \(rp)% done")
            }
            sections.append(.init(title: "Progress Summary", lines: lines))
        }

        if incBudget {
            let status = store.isOverBudget ? "Status: FORECAST OVER BUDGET" : "Status: on track"
            sections.append(.init(title: "Budget & Forecast", lines: [
                "Total budget: \(settings.money(store.totalBudget))",
                "Committed: \(settings.money(store.committedSpend))",
                "Forecast: \(settings.money(store.forecastSpend))",
                "Remaining: \(settings.money(store.budgetRemaining))",
                status
            ]))
        }

        if incRisks {
            let openIssues = store.data.issues.filter { !$0.resolved }
            var lines: [String] = []
            if openIssues.isEmpty {
                lines.append("No open issues.")
            } else {
                for issue in openIssues {
                    let room = store.roomName(issue.roomId)
                    lines.append("[\(issue.priority.label)] \(issue.kind.label): \(issue.title) - \(room)")
                }
            }
            if store.hazards > 0 { lines.append("Safety hazards flagged: \(store.hazards)") }
            sections.append(.init(title: "Risks & Blockers", lines: lines))
        }

        if incTasks {
            var lines: [String] = []
            if store.data.tasks.isEmpty {
                lines.append("No tasks.")
            } else {
                for task in store.data.tasks {
                    let who = task.assignee.isEmpty ? "unassigned" : task.assignee
                    lines.append("[\(task.status.label)] \(task.title) - \(store.roomName(task.roomId)) (\(who))")
                }
            }
            sections.append(.init(title: "Task List", lines: lines))
        }

        if incMaterials {
            var lines: [String] = []
            if store.data.materials.isEmpty {
                lines.append("No materials.")
            } else {
                for m in store.data.materials {
                    lines.append("\(m.name): \(Int(m.quantity)) \(m.unit) - \(settings.money(m.lineTotal)) [\(m.status.label)]")
                }
            }
            sections.append(.init(title: "Materials", lines: lines))
        }

        return sections
    }

    private func generate() {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
            generated = buildSections()
        }
        toastMsg = generated.isEmpty ? "Select at least one section" : "Report generated"
        toast = true
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private func exportPDF() {
        let sections = generated.isEmpty ? buildSections() : generated
        guard !sections.isEmpty else { toastMsg = "Select sections first"; toast = true; return }
        if generated.isEmpty { generated = sections }
        let url = ReportPDF.generate(
            projectTitle: settings.projectName,
            generatedOn: DateFmt.medium.string(from: Date()),
            sections: sections)
        if let url = url {
            pdfURL = url
            showShare = true
        } else {
            toastMsg = "Could not build PDF"; toast = true
        }
    }
}

// MARK: - Analytics hub (reached from Dashboard 'Analytics' + More)

struct AnalyticsHubView: View {
    @EnvironmentObject private var store: ProjectStore
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        BLScreen(title: "Analytics") {
            let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
            LazyVGrid(columns: columns, spacing: 12) {
                NavigationLink(destination: ProgressAnalyticsView()) {
                    BLNavTile(title: "Progress Trends", icon: "chart.line.uptrend.xyaxis", tint: BLColor.success)
                }.buttonStyle(PlainButtonStyle())
                NavigationLink(destination: CostAnalyticsView()) {
                    BLNavTile(title: "Cost Trends", icon: "chart.bar.fill", tint: BLColor.safety)
                }.buttonStyle(PlainButtonStyle())
                NavigationLink(destination: ReportBuilderView()) {
                    BLNavTile(title: "Build Report", icon: "doc.text.fill", tint: BLColor.info)
                }.buttonStyle(PlainButtonStyle())
                NavigationLink(destination: BudgetSplitView()) {
                    BLNavTile(title: "Budget by Room", icon: "dollarsign.circle.fill", tint: BLColor.warning)
                }.buttonStyle(PlainButtonStyle())
            }
        }
    }
}
