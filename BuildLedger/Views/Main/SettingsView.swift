//
//  SettingsView.swift
//  BuildLedger
//
//  Screen 23 — App Preferences (not a profile). Theme, units, currency, local
//  notifications and starting templates. Every control has real, persisted effect.
//  Buttons 'Change Units' / 'Reset Sample Data'.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var store: ProjectStore
    @EnvironmentObject private var notifications: NotificationManager
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @Environment(\.colorScheme) private var scheme

    @State private var confirmReset = false
    @State private var confirmWipe = false
    @State private var toast = false
    @State private var toastMsg = ""

    var body: some View {
        BLScreen(
            title: "App Preferences",
            primary: BLAction(title: "Change Units", icon: "arrow.left.arrow.right") { toggleUnits() },
            secondary: BLAction(title: "Reset Sample", icon: "arrow.counterclockwise") { confirmReset = true }
        ) {
            // Project name
            BLCard(accent: BLColor.safety) {
                VStack(alignment: .leading, spacing: 10) {
                    BLSectionHeader(title: "Project", systemImage: "hammer.fill")
                    BLTextField(placeholder: "Project name", text: $settings.projectName, icon: "pencil")
                    BLEnumPicker(label: "Project type", options: ProjectType.allCases,
                                 selection: $settings.projectType, title: { $0.title })
                    BLEnumPicker(label: "Budget mode", options: BudgetMode.allCases,
                                 selection: $settings.budgetMode, title: { $0.label })
                }
            }

            // Appearance
            BLCard(accent: BLColor.info) {
                VStack(alignment: .leading, spacing: 12) {
                    BLSectionHeader(title: "Appearance", systemImage: "paintpalette.fill")
                    HStack(spacing: 10) {
                        ForEach(AppTheme.allCases) { theme in
                            themeButton(theme)
                        }
                    }
                    Text("Theme applies instantly across the whole app and is remembered next launch.")
                        .font(BLFont.caption(11)).foregroundColor(BLColor.secondaryText(scheme))
                }
            }

            // Units & currency
            BLCard(accent: BLColor.success) {
                VStack(alignment: .leading, spacing: 12) {
                    BLSectionHeader(title: "Units & Currency", systemImage: "ruler.fill")
                    BLEnumPicker(label: "Units", options: UnitSystem.allCases,
                                 selection: $settings.units, title: { $0.label })
                    BLFieldCard("Currency") {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(AppSettings.currencies, id: \.self) { code in
                                    let on = settings.currencyCode == code
                                    Button {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                            settings.currencyCode = code
                                        }
                                    } label: {
                                        Text(code).font(BLFont.caption(13))
                                            .foregroundColor(on ? BLColor.graphite : BLColor.primaryText(scheme))
                                            .padding(.vertical, 9).padding(.horizontal, 14)
                                            .background(Capsule().fill(on ? BLColor.safety : BLColor.cardAlt(scheme)))
                                    }
                                }
                            }
                        }
                    }
                    HStack {
                        Text("Sample amount").font(BLFont.body(14)).foregroundColor(BLColor.secondaryText(scheme))
                        Spacer()
                        Text(settings.money(1234.5)).font(BLFont.mono(15)).foregroundColor(BLColor.primaryText(scheme))
                    }
                }
            }

            // Notifications
            BLCard(accent: BLColor.warning) {
                VStack(alignment: .leading, spacing: 12) {
                    BLSectionHeader(title: "Local Notifications", systemImage: "bell.fill")
                    BLToggleRow(label: "Enable reminders",
                                subtitle: notifications.authorized ? "System permission granted"
                                    : "Schedules on-device reminders for task due dates",
                                isOn: Binding(
                                    get: { settings.notificationsEnabled },
                                    set: { on in toggleNotifications(on) }))
                    if settings.notificationsEnabled {
                        BLSecondaryButton(title: "Send test reminder (3s)", icon: "bell.fill") {
                            notifications.sendTestPing()
                            toastMsg = "Test reminder scheduled"; toast = true
                        }
                    }
                }
            }

            // Data
            BLCard(accent: BLColor.danger) {
                VStack(alignment: .leading, spacing: 12) {
                    BLSectionHeader(title: "Data & Templates", systemImage: "tray.full.fill")
                    statRow("Rooms", store.data.rooms.count)
                    statRow("Tasks", store.data.tasks.count)
                    statRow("Materials", store.data.materials.count)
                    BLSecondaryButton(title: "Reset to sample data", icon: "arrow.counterclockwise") {
                        confirmReset = true
                    }
                    BLSecondaryButton(title: "Clear all data", icon: "trash") { confirmWipe = true }
                    BLSecondaryButton(title: "Replay onboarding", icon: "sparkles") {
                        hasCompletedOnboarding = false
                    }
                }
            }

            // About
            BLCard {
                VStack(alignment: .leading, spacing: 6) {
                    BLSectionHeader(title: "About", systemImage: "info.circle.fill")
                    Text("BuildLedger 1.0").font(BLFont.headline(15)).foregroundColor(BLColor.primaryText(scheme))
                    Text("An offline journal for works, costs, materials and decisions. No account, no profile, no upload — all data stays on this device.")
                        .font(BLFont.body(13)).foregroundColor(BLColor.secondaryText(scheme))
                }
            }
        }
        .alert(isPresented: $confirmReset) {
            Alert(title: Text("Reset to sample data?"),
                  message: Text("This replaces the current project with a fresh sample. This cannot be undone."),
                  primaryButton: .destructive(Text("Reset")) {
                    store.resetToSample()
                    toastMsg = "Sample data restored"; toast = true
                  },
                  secondaryButton: .cancel())
        }
        .background(
            EmptyView().alert(isPresented: $confirmWipe) {
                Alert(title: Text("Clear all data?"),
                      message: Text("This permanently removes every record in the project."),
                      primaryButton: .destructive(Text("Clear")) {
                        store.wipeAll()
                        NotificationManager.shared.cancelAll()
                        toastMsg = "All data cleared"; toast = true
                      },
                      secondaryButton: .cancel())
            }
        )
        .blToast(isShown: $toast, message: toastMsg)
    }

    private func themeButton(_ theme: AppTheme) -> some View {
        let on = settings.theme == theme
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { settings.theme = theme }
            UISelectionFeedbackGenerator().selectionChanged()
        } label: {
            VStack(spacing: 8) {
                Image(systemName: theme.icon).font(.system(size: 20, weight: .bold))
                Text(theme.label).font(BLFont.caption(12))
            }
            .foregroundColor(on ? BLColor.graphite : BLColor.primaryText(scheme))
            .frame(maxWidth: .infinity).padding(.vertical, 16)
            .background(RoundedRectangle(cornerRadius: 12).fill(on ? BLColor.safety : BLColor.cardAlt(scheme)))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(BLColor.hairline(scheme), lineWidth: 1))
        }
        .buttonStyle(PressableButtonStyle())
    }

    private func statRow(_ label: String, _ value: Int) -> some View {
        HStack {
            Text(label).font(BLFont.body(14)).foregroundColor(BLColor.secondaryText(scheme))
            Spacer()
            Text("\(value)").font(BLFont.mono(15)).foregroundColor(BLColor.primaryText(scheme))
        }
    }

    private func toggleUnits() {
        withAnimation { settings.units = settings.units == .metric ? .imperial : .metric }
        toastMsg = "Units: \(settings.units.label)"; toast = true
        UISelectionFeedbackGenerator().selectionChanged()
    }

    private func toggleNotifications(_ on: Bool) {
        if on {
            notifications.requestAuthorization { granted in
                settings.notificationsEnabled = granted
                toastMsg = granted ? "Reminders enabled" : "Permission denied in Settings"
                toast = true
            }
        } else {
            settings.notificationsEnabled = false
            NotificationManager.shared.cancelAll()
            toastMsg = "Reminders disabled"; toast = true
        }
    }
}
