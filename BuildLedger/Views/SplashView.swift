//
//  SplashView.swift
//  BuildLedger
//
//  Thematic launch animation: a blueprint "comes to life". Three simultaneously
//  animated layers —
//    1) background: shifting blueprint-blue gradient + grid draw-in
//    2) midground: a construction skyline rising bar-by-bar + a slow-turning crane
//    3) foreground: the BuildLedger mark + title with a spring entrance
//
//  A single coordinator timer stages the sequence (≥2.5s) and triggers a designed
//  exit (the mark scales up and the screen implodes into the app). All infinite
//  loops are gated on `isVisible` and reset in onDisappear so nothing leaks.
//

import SwiftUI

struct SplashView: View {
    @Binding var isActive: Bool

    // Animation flags / drivers
    @State private var isVisible = false
    @State private var gridDrawn = false          // grid lines sweep in
    @State private var bgShift = false            // background gradient drift
    @State private var barsUp = false             // skyline rises (loops)
    @State private var craneSwing = false         // crane jib turns (loops)
    @State private var hookDown = false           // crane hook bobs (loops)
    @State private var showLogo = false           // foreground entrance
    @State private var logoScale: CGFloat = 0.6
    @State private var contentOpacity: Double = 1
    @State private var exiting = false

    @State private var timer: Timer?
    @State private var elapsed: Double = 0

    // Skyline bar target heights (the "building" silhouette).
    private let barHeights: [CGFloat] = [38, 64, 50, 92, 70, 110, 58, 80, 44]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // ---- Layer 1: background gradient + grid ----
                BLGradient.splash(bgShift ? 1 : 0)
                    .ignoresSafeArea()
                    .animation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true),
                               value: bgShift)

                BlueprintGrid(spacing: 30)
                    .trim(from: 0, to: gridDrawn ? 1 : 0)
                    .stroke(BLColor.cyanLine.opacity(0.18), lineWidth: 0.8)
                    .ignoresSafeArea()
                    .animation(.easeInOut(duration: 1.0), value: gridDrawn)

                // ---- Layer 2: construction skyline + crane ----
                VStack {
                    Spacer()
                    skyline
                        .frame(height: 130)
                        .padding(.bottom, geo.size.height * 0.10)
                }
                .ignoresSafeArea()

                crane
                    .frame(width: 200, height: 150)
                    .offset(x: geo.size.width * 0.22, y: -geo.size.height * 0.22)

                // ---- Layer 3: foreground mark + title ----
                VStack(spacing: 18) {
                    blueprintMark
                        .frame(width: 116, height: 116)
                        .scaleEffect(showLogo ? logoScale : 0.6)
                        .opacity(showLogo ? 1 : 0)

                    VStack(spacing: 6) {
                        Text("BuildLedger")
                            .font(BLFont.display(34))
                            .foregroundColor(.white)
                        Text("LOG · MEASURE · BUDGET")
                            .font(BLFont.label(12))
                            .tracking(3)
                            .foregroundColor(BLColor.safety)
                    }
                    .opacity(showLogo ? 1 : 0)
                    .offset(y: showLogo ? 0 : 14)
                }
                .opacity(contentOpacity)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .onAppear { start() }
        .onDisappear { cleanup() }
    }

    // MARK: - Skyline (rising bars loop)

    private var skyline: some View {
        HStack(alignment: .bottom, spacing: 8) {
            ForEach(Array(barHeights.enumerated()), id: \.offset) { idx, h in
                RoundedRectangle(cornerRadius: 3)
                    .fill(LinearGradient(
                        gradient: Gradient(colors: [BLColor.cyanLine.opacity(0.55),
                                                    BLColor.blueprintHi.opacity(0.9)]),
                        startPoint: .top, endPoint: .bottom))
                    .frame(width: 16, height: barsUp ? h : 8)
                    .overlay(
                        // little "windows" line work
                        VStack(spacing: 6) {
                            ForEach(0..<3, id: \.self) { _ in
                                Rectangle().fill(BLColor.safety.opacity(0.35)).frame(height: 2)
                            }
                        }
                        .padding(.horizontal, 4).padding(.top, 8),
                        alignment: .top
                    )
                    .animation(.easeInOut(duration: 1.1)
                                .repeatForever(autoreverses: true)
                                .delay(Double(idx) * 0.08),
                               value: barsUp)
            }
        }
    }

    // MARK: - Crane (slow turning jib + bobbing hook)

    private var crane: some View {
        ZStack(alignment: .topLeading) {
            CraneContour()
                .stroke(BLColor.cyanLine.opacity(0.5),
                        style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                .rotationEffect(.degrees(craneSwing ? 3 : -3), anchor: .bottom)
                .animation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true),
                           value: craneSwing)

            // hook payload
            RoundedRectangle(cornerRadius: 2)
                .fill(BLColor.safety)
                .frame(width: 14, height: 14)
                .offset(x: 152, y: hookDown ? 64 : 36)
                .animation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true),
                           value: hookDown)
        }
    }

    // MARK: - Blueprint mark (logo)

    private var blueprintMark: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(BLGradient.blueprint)
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(BLColor.cyanLine.opacity(0.5), lineWidth: 1.5))
            BlueprintGrid(spacing: 14)
                .stroke(BLColor.cyanLine.opacity(0.18), lineWidth: 0.6)
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            HouseContour()
                .stroke(BLColor.safety, style: StrokeStyle(lineWidth: 3, lineJoin: .round))
                .frame(width: 58, height: 52)
                .offset(y: 4)
        }
        .shadow(color: Color.black.opacity(0.4), radius: 18, y: 10)
    }

    // MARK: - Coordinator

    private func start() {
        isVisible = true
        // Phase 1 (0–0.6s): background + grid build in
        withAnimation { gridDrawn = true; bgShift = true }

        // Single coordinator timer advances staged phases.
        let t = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { tmr in
            guard isVisible else { tmr.invalidate(); return }
            elapsed += 0.1

            // Phase 2 (0.6–1.4s): skyline + crane loops begin
            if elapsed >= 0.6 && !barsUp {
                barsUp = true; craneSwing = true; hookDown = true
            }
            // Phase 3 (1.4–2.2s): foreground mark spring entrance
            if elapsed >= 1.4 && !showLogo {
                withAnimation(.spring(response: 0.55, dampingFraction: 0.6)) {
                    showLogo = true; logoScale = 1.0
                }
            }
            // Phase 4 (2.2–2.6s): hold, then designed implode-exit
            if elapsed >= 2.5 && !exiting {
                exiting = true
                tmr.invalidate()
                withAnimation(.easeIn(duration: 0.45)) {
                    logoScale = 1.8
                    contentOpacity = 0
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) {
                    isActive = false   // RootView swaps to onboarding / main
                }
            }
        }
        timer = t
    }

    private func cleanup() {
        // Stop the coordinator and reset every looping driver to its initial value
        // so no infinite animation leaks into the main app.
        isVisible = false
        timer?.invalidate()
        timer = nil
        barsUp = false
        craneSwing = false
        hookDown = false
        bgShift = false
        gridDrawn = false
        showLogo = false
        logoScale = 0.6
        elapsed = 0
    }
}
