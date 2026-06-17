//
//  BuildLedgerApp.swift
//  BuildLedger
//
//  Offline build-ledger utility. No accounts, no auth — launches straight into
//  Splash → Onboarding (first launch only) → Main App.
//

import SwiftUI

@main
struct BuildLedgerApp: App {
    @StateObject private var settings = AppSettings()
    @StateObject private var store = ProjectStore()
    @StateObject private var notifications = NotificationManager.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(settings)
                .environmentObject(store)
                .environmentObject(notifications)
                // Theme is applied app-wide and re-renders instantly when changed.
                .preferredColorScheme(settings.theme.colorScheme)
                .accentColor(BLColor.safety)
        }
    }
}
