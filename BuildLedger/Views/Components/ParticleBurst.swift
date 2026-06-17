//
//  ParticleBurst.swift
//  BuildLedger
//
//  Lightweight tap-triggered particle burst (used on onboarding screen 1). Spawns
//  small "spark/bolt" shards that fly outward and fade. Driven by a trigger counter
//  so it can be replayed; all particle state resets after each burst (no leaks).
//

import SwiftUI

struct ParticleBurst: View {
    /// Increment this to fire a new burst.
    var trigger: Int
    var color: Color = BLColor.safety
    var count: Int = 14

    @State private var animate = false
    @State private var lastTrigger = 0

    var body: some View {
        ZStack {
            ForEach(0..<count, id: \.self) { i in
                let angle = Double(i) / Double(count) * 2 * .pi
                let distance: CGFloat = animate ? 64 : 0
                Image(systemName: i % 2 == 0 ? "bolt.fill" : "square.fill")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(i % 3 == 0 ? BLColor.cyanLine : color)
                    .offset(x: cos(angle) * distance, y: sin(angle) * distance)
                    .opacity(animate ? 0 : 1)
                    .scaleEffect(animate ? 0.4 : 1)
            }
        }
        .onChange(of: trigger) { new in
            guard new != lastTrigger else { return }
            lastTrigger = new
            animate = false
            withAnimation(.easeOut(duration: 0.6)) { animate = true }
            // reset for replay
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.62) { animate = false }
        }
    }
}
