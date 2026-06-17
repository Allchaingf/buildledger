//
//  OnboardingView.swift
//  BuildLedger
//
//  Four-screen onboarding. Each screen has a distinct illustrated scene and a
//  unique interactive element (tap-burst, drag, tilt-parallax, long-press build).
//  Choices are real: type, rooms, budget and mode seed the ProjectStore on finish.
//  Completion is stored in @AppStorage("hasCompletedOnboarding") — shown once.
//

import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var store: ProjectStore
    @EnvironmentObject private var settings: AppSettings
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @Environment(\.colorScheme) private var scheme

    @State private var page = 0

    // Collected onboarding data
    @State private var selectedType: ProjectType = .renovation
    @State private var rooms: [String] = []
    @State private var budget: Double = 15000
    @State private var budgetMode: BudgetMode = .byRoom

    private let lastPage = 3

    private var primaryTitle: String {
        switch page {
        case 0: return "Start Project"
        case 1: return "Add Rooms"
        case 2: return "Set Budget"
        default: return "Open Dashboard"
        }
    }

    var body: some View {
        ZStack {
            BlueprintBackground(scheme: scheme)

            VStack(spacing: 0) {
                // Top bar: Skip always visible
                HStack {
                    Label("Build Setup", systemImage: "ruler.fill")
                        .font(BLFont.label(12))
                        .foregroundColor(BLColor.secondaryText(scheme))
                    Spacer()
                    Button("Skip") { finish() }
                        .font(BLFont.headline(15))
                        .foregroundColor(BLColor.secondaryText(scheme))
                }
                .padding(.horizontal, 20).padding(.top, 12)

                TabView(selection: $page) {
                    OnboardingProjectTypePage(selectedType: $selectedType).tag(0)
                    OnboardingRoomsPage(rooms: $rooms).tag(1)
                    OnboardingBudgetPage(budget: $budget, mode: $budgetMode,
                                         currencySymbol: settings.currencySymbol).tag(2)
                    OnboardingReadyPage(type: selectedType, rooms: rooms,
                                        budget: budget, mode: budgetMode,
                                        money: settings.money).tag(3)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                .animation(.spring(response: 0.5, dampingFraction: 0.8), value: page)

                // Bottom: dots + Next/Skip
                VStack(spacing: 16) {
                    HStack(spacing: 8) {
                        ForEach(0...lastPage, id: \.self) { i in
                            Capsule()
                                .fill(i == page ? BLColor.safety : BLColor.secondaryText(scheme).opacity(0.3))
                                .frame(width: i == page ? 22 : 7, height: 7)
                                .animation(.spring(response: 0.4, dampingFraction: 0.7), value: page)
                        }
                    }

                    HStack(spacing: 12) {
                        if page > 0 {
                            BLSecondaryButton(title: "Back", icon: "chevron.left", fullWidth: false) {
                                withAnimation { page -= 1 }
                            }
                        }
                        BLPrimaryButton(title: primaryTitle,
                                        icon: page == lastPage ? "checkmark" : "chevron.right") {
                            advance()
                        }
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 22)
            }
        }
    }

    private func advance() {
        if page < lastPage {
            withAnimation { page += 1 }
        } else {
            finish()
        }
    }

    private func finish() {
        // Apply collected choices to settings + store.
        settings.projectType = selectedType
        settings.budgetMode = budgetMode
        let finalRooms = rooms.isEmpty ? ["Living Room", "Kitchen", "Bathroom"] : rooms
        store.seedFromOnboarding(type: selectedType, roomNames: finalRooms,
                                 budget: budget, mode: budgetMode)
        hasCompletedOnboarding = true
    }
}
