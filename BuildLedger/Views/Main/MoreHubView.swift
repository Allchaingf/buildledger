//
//  MoreHubView.swift
//  BuildLedger
//
//  Directory hub — reaches every functional screen not already a tab root, grouped
//  by area. Tab root for "More".
//

import SwiftUI

struct MoreHubView: View {
    @EnvironmentObject private var store: ProjectStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        BLScreen(title: "More") {
            group("Plan & Structure") {
                link("New Work Area", "square.dashed", BLColor.info, AnyView(ProjectIntakeView()))
                link("Measurements", "ruler.fill", BLColor.info, AnyView(MeasurementPadView()))
                link("Build Stages", "list.bullet.indent", BLColor.safety, AnyView(WorkStagesView()))
                link("Project Tasks", "checklist", BLColor.success, AnyView(TaskBoardView()))
            }
            group("Costs & Materials") {
                link("Materials", "shippingbox.fill", BLColor.safety, AnyView(MaterialListView()),
                     badge: store.data.materials.filter { $0.status == .toBuy }.count)
                link("Estimate Builder", "function", BLColor.info, AnyView(CostEstimateView()))
                link("Cost Trends", "chart.bar.fill", BLColor.warning, AnyView(CostAnalyticsView()))
                link("Quote Compare", "doc.on.doc.fill", BLColor.info, AnyView(SupplierCompareView()))
            }
            group("Site & Quality") {
                link("Issues & Blockers", "exclamationmark.triangle.fill", BLColor.danger,
                     AnyView(IssueLogView()), badge: store.openIssues)
                link("Site Photos", "camera.fill", BLColor.info, AnyView(PhotoMarkupView()))
                link("Quality Criteria", "checkmark.seal.fill", BLColor.success, AnyView(QualityCheckView()))
                link("Punch List", "checkmark.rectangle", BLColor.warning, AnyView(PunchListView()),
                     badge: store.openPunch)
                link("Safety Check", "shield.lefthalf.fill", BLColor.success, AnyView(SafetyChecklistView()),
                     badge: store.hazards)
                link("Tools & Equipment", "wrench.and.screwdriver.fill", BLColor.safety, AnyView(ToolInventoryView()))
            }
            group("People & Docs") {
                link("Work Assignments", "person.2.fill", BLColor.info, AnyView(CrewPlannerView()))
                link("Documents & Permits", "doc.text.fill", BLColor.warning, AnyView(PermitTrackerView()))
            }
            group("Analytics & Output") {
                link("Progress Trends", "chart.line.uptrend.xyaxis", BLColor.success, AnyView(ProgressAnalyticsView()))
                link("Build Report", "doc.text.fill", BLColor.info, AnyView(ReportBuilderView()))
            }
            group("App") {
                link("App Preferences", "gearshape.fill", BLColor.secondaryText(scheme), AnyView(SettingsView()))
            }

            Text("BuildLedger · offline build journal · no account required")
                .font(BLFont.caption(11)).foregroundColor(BLColor.secondaryText(scheme))
                .frame(maxWidth: .infinity).padding(.top, 6)
        }
    }

    private func group<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            BLSectionHeader(title: title, systemImage: nil)
            LazyVGrid(columns: columns, spacing: 12) { content() }
        }
    }

    private func link(_ title: String, _ icon: String, _ tint: Color, _ dest: AnyView, badge: Int = 0) -> some View {
        NavigationLink(destination: dest) {
            BLNavTile(title: title, icon: icon, tint: tint, badge: badge)
        }.buttonStyle(PlainButtonStyle())
    }
}
