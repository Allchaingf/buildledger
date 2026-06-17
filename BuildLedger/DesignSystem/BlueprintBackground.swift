//
//  BlueprintBackground.swift
//  BuildLedger
//
//  Thematic backgrounds: a faint blueprint grid with thin crane/house contour
//  motifs. Used behind splash, onboarding and main surfaces to reinforce the
//  "build ledger / blueprint" identity.
//

import SwiftUI

// MARK: - Grid shape

/// Draws an evenly spaced blueprint grid.
struct BlueprintGrid: Shape {
    var spacing: CGFloat = 26

    func path(in rect: CGRect) -> Path {
        var path = Path()
        var x: CGFloat = 0
        while x <= rect.width {
            path.move(to: CGPoint(x: x, y: 0))
            path.addLine(to: CGPoint(x: x, y: rect.height))
            x += spacing
        }
        var y: CGFloat = 0
        while y <= rect.height {
            path.move(to: CGPoint(x: 0, y: y))
            path.addLine(to: CGPoint(x: rect.width, y: y))
            y += spacing
        }
        return path
    }
}

/// A thin house outline drawn as a single contour.
struct HouseContour: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        p.move(to: CGPoint(x: 0, y: h * 0.45))
        p.addLine(to: CGPoint(x: w * 0.5, y: 0))
        p.addLine(to: CGPoint(x: w, y: h * 0.45))
        p.addLine(to: CGPoint(x: w * 0.85, y: h * 0.45))
        p.addLine(to: CGPoint(x: w * 0.85, y: h))
        p.addLine(to: CGPoint(x: w * 0.15, y: h))
        p.addLine(to: CGPoint(x: w * 0.15, y: h * 0.45))
        p.closeSubpath()
        // door
        p.move(to: CGPoint(x: w * 0.42, y: h))
        p.addLine(to: CGPoint(x: w * 0.42, y: h * 0.62))
        p.addLine(to: CGPoint(x: w * 0.58, y: h * 0.62))
        p.addLine(to: CGPoint(x: w * 0.58, y: h))
        return p
    }
}

/// A thin construction crane outline.
struct CraneContour: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        // mast
        p.move(to: CGPoint(x: w * 0.30, y: h))
        p.addLine(to: CGPoint(x: w * 0.30, y: h * 0.18))
        // jib
        p.addLine(to: CGPoint(x: w, y: h * 0.10))
        p.addLine(to: CGPoint(x: w * 0.30, y: h * 0.18))
        // counter jib
        p.move(to: CGPoint(x: w * 0.30, y: h * 0.18))
        p.addLine(to: CGPoint(x: 0, y: h * 0.24))
        // hook line
        p.move(to: CGPoint(x: w * 0.78, y: h * 0.11))
        p.addLine(to: CGPoint(x: w * 0.78, y: h * 0.34))
        // base
        p.move(to: CGPoint(x: w * 0.18, y: h))
        p.addLine(to: CGPoint(x: w * 0.42, y: h))
        return p
    }
}

// MARK: - Background view

struct BlueprintBackground: View {
    var scheme: ColorScheme
    var showMotifs: Bool = true

    var body: some View {
        ZStack {
            BLColor.surface(scheme).ignoresSafeArea()

            BlueprintGrid(spacing: 26)
                .stroke(BLColor.cyanLine.opacity(scheme == .dark ? 0.06 : 0.05),
                        lineWidth: 0.6)
                .ignoresSafeArea()

            if showMotifs {
                CraneContour()
                    .stroke(BLColor.cyanLine.opacity(scheme == .dark ? 0.08 : 0.06),
                            style: StrokeStyle(lineWidth: 1.2, lineJoin: .round))
                    .frame(width: 180, height: 150)
                    .rotationEffect(.degrees(-4))
                    .offset(x: -90, y: -260)

                HouseContour()
                    .stroke(BLColor.cyanLine.opacity(scheme == .dark ? 0.07 : 0.05),
                            style: StrokeStyle(lineWidth: 1.2, lineJoin: .round))
                    .frame(width: 150, height: 130)
                    .offset(x: 120, y: 300)
            }
        }
    }
}
