//
//  MainTabView.swift
//  BuildLedger
//
//  Custom themed tab bar (not the default SwiftUI TabView chrome). Five sections
//  cover the core flows; the "More" hub reaches every remaining screen so all 23
//  functional screens are navigable.
//

import SwiftUI

struct MainTabView: View {
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject private var store: ProjectStore
    @State private var tab: Tab = .dashboard

    enum Tab: Int, CaseIterable {
        case dashboard, rooms, budget, timeline, more
        var title: String {
            switch self {
            case .dashboard: return "Dashboard"
            case .rooms:     return "Rooms"
            case .budget:    return "Budget"
            case .timeline:  return "Timeline"
            case .more:      return "More"
            }
        }
        var icon: String {
            switch self {
            case .dashboard: return "square.grid.2x2.fill"
            case .rooms:     return "house.fill"
            case .budget:    return "dollarsign.circle.fill"
            case .timeline:  return "calendar"
            case .more:      return "ellipsis.circle.fill"
            }
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            // Content
            Group {
                switch tab {
                case .dashboard: NavigationView { DashboardView(goToTab: switchTab) }
                case .rooms:     NavigationView { RoomBuilderView() }
                case .budget:    NavigationView { BudgetSplitView() }
                case .timeline:  NavigationView { TimelineCalendarView() }
                case .more:      NavigationView { MoreHubView() }
                }
            }
            .navigationViewStyle(StackNavigationViewStyle())

            customTabBar
        }
        .edgesIgnoringSafeArea(.bottom)
    }

    private func switchTab(_ t: Tab) { withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { tab = t } }

    private var customTabBar: some View {
        HStack(spacing: 0) {
            ForEach(Tab.allCases, id: \.self) { t in
                tabButton(t)
            }
        }
        .padding(.top, 10)
        .padding(.bottom, 26)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(BLColor.card(scheme))
                .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(BLColor.hairline(scheme), lineWidth: 1))
                .shadow(color: Color.black.opacity(scheme == .dark ? 0.5 : 0.12), radius: 16, y: -2)
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private func tabButton(_ t: Tab) -> some View {
        let selected = tab == t
        let badge = badgeCount(t)
        return Button {
            switchTab(t)
            UISelectionFeedbackGenerator().selectionChanged()
        } label: {
            VStack(spacing: 4) {
                ZStack {
                    Image(systemName: t.icon)
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundColor(selected ? BLColor.graphite : BLColor.secondaryText(scheme))
                        .frame(width: 46, height: 32)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(selected ? BLColor.safety : Color.clear))
                    if badge > 0 {
                        Text("\(badge)").font(.system(size: 9, weight: .bold))
                            .foregroundColor(.white)
                            .padding(4)
                            .background(Circle().fill(BLColor.danger))
                            .offset(x: 16, y: -12)
                    }
                }
                Text(t.title).font(BLFont.label(10))
                    .foregroundColor(selected ? BLColor.primaryText(scheme) : BLColor.secondaryText(scheme))
            }
            .frame(maxWidth: .infinity)
            .scaleEffect(selected ? 1.0 : 0.94)
            .animation(.spring(response: 0.35, dampingFraction: 0.7), value: selected)
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func badgeCount(_ t: Tab) -> Int {
        switch t {
        case .dashboard: return store.openIssues + store.blockedTasks
        case .more:      return store.hazards
        default:         return 0
        }
    }
}
