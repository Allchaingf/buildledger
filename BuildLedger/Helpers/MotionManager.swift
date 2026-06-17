//
//  MotionManager.swift
//  BuildLedger
//
//  Publishes device roll/pitch for the onboarding parallax screen. Uses CoreMotion
//  device-motion (no usage-description / permission required). On the simulator,
//  where motion is unavailable, callers fall back to a gentle auto-drift so the
//  parallax is always alive.
//

import Foundation
import CoreMotion
import Combine

final class MotionManager: ObservableObject {
    @Published var roll: Double = 0      // left/right tilt, radians
    @Published var pitch: Double = 0     // forward/back tilt, radians
    @Published var isLive = false

    private let manager = CMMotionManager()

    func start() {
        guard manager.isDeviceMotionAvailable else { isLive = false; return }
        manager.deviceMotionUpdateInterval = 1.0 / 30.0
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self = self, let m = motion else { return }
            self.isLive = true
            // light smoothing
            self.roll = self.roll * 0.8 + m.attitude.roll * 0.2
            self.pitch = self.pitch * 0.8 + m.attitude.pitch * 0.2
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
        roll = 0
        pitch = 0
    }
}
