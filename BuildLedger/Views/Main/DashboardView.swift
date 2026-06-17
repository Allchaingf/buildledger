//
//  DashboardView.swift
//  BuildLedger
//
//  Screen 1 — Project Overview. The build journal at a glance: budget, progress,
//  rooms, stages, risks and next actions. Primary 'Add Task' / 'Open Analytics'.
//

import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var store: ProjectStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme

    var goToTab: (MainTabView.Tab) -> Void

    @State private var showAddTask = false
    @State private var goAnalytics = false
    @State private var toast = false

    var body: some View {
        BLScreen(
            title: "Project Overview",
            primary: BLAction(title: "Add Task", icon: "plus") { showAddTask = true },
            secondary: BLAction(title: "Analytics", icon: "chart.bar.fill") { goAnalytics = true }
        ) {
            // hidden link for Open Analytics
            NavigationLink(destination: AnalyticsHubView(), isActive: $goAnalytics) { EmptyView() }
                .hidden().frame(height: 0)

            header
            kpiGrid
            budgetCard
            stagesStrip
            roomsSection
            upcomingSection
            risksSection
            quickLinks
        }
        .sheet(isPresented: $showAddTask) {
            TaskEditSheet(rooms: store.data.rooms, stages: store.data.stages) { newTask in
                store.addTask(newTask)
                toast = true
            }
            .environmentObject(store)
        }
        .blToast(isShown: $toast, message: "Task added")
    }

    // MARK: Header
    private var header: some View {
        BLCard(accent: BLColor.safety) {
            HStack(spacing: 14) {
                Image(systemName: settings.projectType.icon)
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(BLColor.safety)
                    .frame(width: 54, height: 54)
                    .background(RoundedRectangle(cornerRadius: 14).fill(BLColor.blueprint))
                VStack(alignment: .leading, spacing: 3) {
                    Text(settings.projectName).font(BLFont.title(20))
                        .foregroundColor(BLColor.primaryText(scheme))
                    Text("\(settings.projectType.title) · \(store.data.rooms.count) areas")
                        .font(BLFont.caption(13)).foregroundColor(BLColor.secondaryText(scheme))
                }
                Spacer()
                VStack(spacing: 2) {
                    Text("\(Int(store.taskProgress * 100))%")
                        .font(BLFont.title(22)).foregroundColor(BLColor.success)
                    Text("DONE").font(BLFont.label(9)).tracking(1)
                        .foregroundColor(BLColor.secondaryText(scheme))
                }
            }
        }
    }

    // MARK: KPIs
    private var kpiGrid: some View {
        let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
        return LazyVGrid(columns: columns, spacing: 12) {
            BLStatTile(title: "Committed", value: settings.money(store.committedSpend),
                       icon: "creditcard.fill", tint: BLColor.info)
            BLStatTile(title: "Remaining", value: settings.money(store.budgetRemaining),
                       icon: "dollarsign.square.fill", tint: store.budgetRemaining < 0 ? BLColor.danger : BLColor.success)
            BLStatTile(title: "Open Issues", value: "\(store.openIssues)",
                       icon: "exclamationmark.triangle.fill", tint: BLColor.warning)
            BLStatTile(title: "Blocked", value: "\(store.blockedTasks)",
                       icon: "exclamationmark.octagon.fill", tint: BLColor.danger)
        }
    }

    // MARK: Budget
    private var budgetCard: some View {
        BLCard {
            VStack(alignment: .leading, spacing: 10) {
                BLSectionHeader(title: "Budget", systemImage: "chart.pie.fill",
                                trailing: AnyView(
                                    Text(store.isOverBudget ? "Forecast over" : "On track")
                                        .font(BLFont.label(10))
                                        .foregroundColor(store.isOverBudget ? BLColor.danger : BLColor.success)
                                ))
                BLProgressBar(value: store.budgetUsedFraction,
                              tint: store.isOverBudget ? BLColor.danger : BLColor.safety)
                HStack {
                    Text("\(settings.money(store.committedSpend)) committed")
                        .font(BLFont.caption(12)).foregroundColor(BLColor.secondaryText(scheme))
                    Spacer()
                    Text("of \(settings.money(store.totalBudget))")
                        .font(BLFont.caption(12)).foregroundColor(BLColor.secondaryText(scheme))
                }
                Text("Forecast \(settings.money(store.forecastSpend)) (materials + estimate)")
                    .font(BLFont.caption(11)).foregroundColor(BLColor.secondaryText(scheme).opacity(0.8))
            }
        }
    }

    // MARK: Stages
    private var stagesStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            BLSectionHeader(title: "Stages", systemImage: "list.bullet.indent")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(store.data.stages.sorted { $0.order < $1.order }) { stage in
                        VStack(alignment: .leading, spacing: 8) {
                            Image(systemName: stage.kind.icon).foregroundColor(stage.status.color)
                            Text(stage.name).font(BLFont.caption(12))
                                .foregroundColor(BLColor.primaryText(scheme)).lineLimit(1)
                            BLChip(text: stage.status.label, color: stage.status.color)
                        }
                        .frame(width: 120, alignment: .leading)
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 14).fill(BLColor.card(scheme)))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(BLColor.hairline(scheme), lineWidth: 1))
                    }
                }
            }
        }
    }

    // MARK: Rooms
    private var roomsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            BLSectionHeader(title: "Rooms", systemImage: "house.fill",
                            trailing: AnyView(Button("All") { goToTab(.rooms) }
                                .font(BLFont.caption(13)).foregroundColor(BLColor.info)))
            if store.data.rooms.isEmpty {
                BLEmptyState(icon: "square.dashed", title: "No rooms yet",
                             message: "Add rooms from the Rooms tab to organize work.")
            } else {
                ForEach(store.data.rooms) { room in
                    NavigationLink(destination: RoomDetailView(room: room)) {
                        roomRow(room)
                    }.buttonStyle(PlainButtonStyle())
                }
            }
        }
    }

    private func roomRow(_ room: Room) -> some View {
        BLCard(padding: 14, accent: room.color) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(room.name).font(BLFont.headline(16)).foregroundColor(BLColor.primaryText(scheme))
                    Spacer()
                    BLChip(text: room.status.label, color: room.status.color)
                }
                BLProgressBar(value: store.roomProgress(room.id), tint: room.color, height: 8)
                HStack {
                    Label("\(store.data.tasks.filter { $0.roomId == room.id }.count) tasks",
                          systemImage: "checklist")
                        .font(BLFont.caption(11)).foregroundColor(BLColor.secondaryText(scheme))
                    Spacer()
                    Text(settings.money(store.roomSpend(room.id)))
                        .font(BLFont.caption(11)).foregroundColor(BLColor.secondaryText(scheme))
                }
            }
        }
    }

    // MARK: Upcoming
    private var upcomingSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            BLSectionHeader(title: "Next Actions", systemImage: "calendar")
            if store.upcomingTasks.isEmpty {
                BLEmptyState(icon: "checkmark.circle", title: "Nothing scheduled",
                             message: "Add a task with a due date to see it here.")
            } else {
                ForEach(store.upcomingTasks.prefix(3)) { task in
                    BLListRow(accent: task.status.color) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(task.title).font(BLFont.headline(15))
                                .foregroundColor(BLColor.primaryText(scheme)).lineLimit(1)
                            Text(store.roomName(task.roomId)).font(BLFont.caption(11))
                                .foregroundColor(BLColor.secondaryText(scheme))
                        }
                    } trailing: {
                        if let due = task.dueDate {
                            Text(due, formatter: DateFmt.short)
                                .font(BLFont.caption(12)).foregroundColor(BLColor.secondaryText(scheme))
                        }
                    }
                }
            }
        }
    }

    // MARK: Risks
    private var risksSection: some View {
        let blockers = store.data.issues.filter { !$0.resolved && $0.priority == .high }
        return Group {
            if !blockers.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    BLSectionHeader(title: "Risk Center", systemImage: "exclamationmark.shield.fill")
                    ForEach(blockers.prefix(3)) { issue in
                        NavigationLink(destination: IssueLogView()) {
                            BLListRow(accent: BLColor.danger) {
                                HStack(spacing: 8) {
                                    Image(systemName: issue.kind.icon).foregroundColor(BLColor.danger)
                                    Text(issue.title).font(BLFont.headline(14))
                                        .foregroundColor(BLColor.primaryText(scheme)).lineLimit(1)
                                }
                            } trailing: {
                                Image(systemName: "chevron.right").foregroundColor(BLColor.secondaryText(scheme))
                            }
                        }.buttonStyle(PlainButtonStyle())
                    }
                }
            }
        }
    }

    // MARK: Quick links
    private var quickLinks: some View {
        VStack(alignment: .leading, spacing: 8) {
            BLSectionHeader(title: "Jump To", systemImage: "square.grid.2x2")
            let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
            LazyVGrid(columns: columns, spacing: 12) {
                NavigationLink(destination: IssueLogView()) {
                    BLNavTile(title: "Issues & Blockers", icon: "exclamationmark.triangle.fill",
                              tint: BLColor.danger, badge: store.openIssues)
                }.buttonStyle(PlainButtonStyle())
                NavigationLink(destination: PhotoMarkupView()) {
                    BLNavTile(title: "Site Photos", icon: "camera.fill", tint: BLColor.info)
                }.buttonStyle(PlainButtonStyle())
                NavigationLink(destination: PunchListView()) {
                    BLNavTile(title: "Punch List", icon: "checkmark.rectangle",
                              tint: BLColor.safety, badge: store.openPunch)
                }.buttonStyle(PlainButtonStyle())
                NavigationLink(destination: SafetyChecklistView()) {
                    BLNavTile(title: "Safety Check", icon: "shield.lefthalf.fill",
                              tint: BLColor.success, badge: store.hazards)
                }.buttonStyle(PlainButtonStyle())
            }
        }
    }
}

// Shared date formatters
enum DateFmt {
    static let short: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "d MMM"; return f
    }()
    static let medium: DateFormatter = {
        let f = DateFormatter(); f.dateStyle = .medium; return f
    }()
}
