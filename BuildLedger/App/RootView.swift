//
//  RootView.swift
//  BuildLedger
//
//  Flow coordinator. Owns the exact entry sequence:
//    Splash  →  Onboarding (only on first launch)  →  Main App
//  No login / welcome / auth gate of any kind sits between these.
//

import SwiftUI

struct RootView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var showSplash = true

    var body: some View {
        ZStack {
            if showSplash {
                SplashView(isActive: $showSplash)
                    .transition(.opacity)
            } else if hasCompletedOnboarding {
                MainTabView()
                    .transition(.opacity)
            } else {
                OnboardingView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.45), value: showSplash)
        .animation(.easeInOut(duration: 0.45), value: hasCompletedOnboarding)
    }
}
