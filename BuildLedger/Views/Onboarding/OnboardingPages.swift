//
//  OnboardingPages.swift
//  BuildLedger
//
//  The four onboarding scenes. Each has its own illustrated layout and a unique
//  interaction. Looping animations are gated on `isVisible` and reset onDisappear.
//

import SwiftUI

// MARK: - Page 1: Project Type (tap-to-burst)

struct OnboardingProjectTypePage: View {
    @Binding var selectedType: ProjectType
    @Environment(\.colorScheme) private var scheme
    @State private var burst = 0
    @State private var iconPulse = false
    @State private var isVisible = false

    var body: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 8)

            // Illustrated scene: tappable house mark with grid + particle burst
            ZStack {
                Circle()
                    .fill(BLGradient.blueprint)
                    .frame(width: 180, height: 180)
                    .overlay(Circle().stroke(BLColor.cyanLine.opacity(0.4), lineWidth: 1.5))
                    .scaleEffect(iconPulse ? 1.04 : 0.97)
                    .animation(isVisible ? .easeInOut(duration: 1.6).repeatForever(autoreverses: true) : .default,
                               value: iconPulse)
                BlueprintGrid(spacing: 16)
                    .stroke(BLColor.cyanLine.opacity(0.16), lineWidth: 0.6)
                    .clipShape(Circle()).frame(width: 180, height: 180)
                Image(systemName: selectedType.icon)
                    .font(.system(size: 64, weight: .bold))
                    .foregroundColor(BLColor.safety)
                ParticleBurst(trigger: burst)
            }
            .contentShape(Circle())
            .onTapGesture {
                burst += 1
                UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
            }

            VStack(spacing: 6) {
                Text("Choose your home project")
                    .font(BLFont.title(26)).multilineTextAlignment(.center)
                    .foregroundColor(BLColor.primaryText(scheme))
                Text("Tap the mark, then pick a type. It tailors which screens and stages you'll get.")
                    .font(BLFont.body(15)).multilineTextAlignment(.center)
                    .foregroundColor(BLColor.secondaryText(scheme))
                    .padding(.horizontal, 28)
            }

            VStack(spacing: 10) {
                ForEach(ProjectType.allCases) { type in
                    typeRow(type)
                }
            }
            .padding(.horizontal, 20)

            Spacer(minLength: 8)
        }
        .onAppear { isVisible = true; iconPulse = true }
        .onDisappear { isVisible = false; iconPulse = false }
    }

    private func typeRow(_ type: ProjectType) -> some View {
        let selected = selectedType == type
        return Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                selectedType = type
                burst += 1
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: type.icon)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(selected ? BLColor.graphite : BLColor.safety)
                    .frame(width: 40, height: 40)
                    .background(RoundedRectangle(cornerRadius: 10)
                        .fill(selected ? BLColor.safety : BLColor.cardAlt(scheme)))
                VStack(alignment: .leading, spacing: 2) {
                    Text(type.title).font(BLFont.headline(16))
                        .foregroundColor(BLColor.primaryText(scheme))
                    Text(type.subtitle).font(BLFont.caption(12))
                        .foregroundColor(BLColor.secondaryText(scheme))
                }
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(selected ? BLColor.success : BLColor.secondaryText(scheme).opacity(0.4))
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 14)
                .fill(BLColor.card(scheme)))
            .overlay(RoundedRectangle(cornerRadius: 14)
                .stroke(selected ? BLColor.safety : BLColor.hairline(scheme),
                        lineWidth: selected ? 1.5 : 1))
        }
        .buttonStyle(PressableButtonStyle())
    }
}

// MARK: - Page 2: Home Scope (drag-to-add rooms)

struct OnboardingRoomsPage: View {
    @Binding var rooms: [String]
    @Environment(\.colorScheme) private var scheme
    @State private var newRoom = ""
    @State private var dragOffset: CGSize = .zero
    @State private var dropHighlight = false
    @State private var isVisible = false
    @State private var hintPulse = false

    private let suggestions = ["Living Room", "Kitchen", "Bathroom", "Bedroom", "Hallway", "Garage", "Exterior"]

    var body: some View {
        VStack(spacing: 18) {
            Spacer(minLength: 4)

            VStack(spacing: 6) {
                Text("Define rooms and work areas")
                    .font(BLFont.title(24)).multilineTextAlignment(.center)
                    .foregroundColor(BLColor.primaryText(scheme))
                Text("Drag the blueprint block into the plan, or add areas below. This keeps tasks, materials and costs separate.")
                    .font(BLFont.body(14)).multilineTextAlignment(.center)
                    .foregroundColor(BLColor.secondaryText(scheme))
                    .padding(.horizontal, 26)
            }

            // Drag scene: draggable block + drop plan
            HStack(spacing: 18) {
                // Draggable block
                VStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(BLGradient.safety)
                        .frame(width: 64, height: 64)
                        .overlay(Image(systemName: "square.dashed")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundColor(BLColor.graphite))
                        .offset(dragOffset)
                        .scaleEffect(dragOffset == .zero ? (hintPulse ? 1.05 : 1.0) : 1.12)
                        .shadow(color: BLColor.safety.opacity(0.4), radius: 10, y: 6)
                        .animation(isVisible && dragOffset == .zero
                                    ? .easeInOut(duration: 1.0).repeatForever(autoreverses: true) : .default,
                                   value: hintPulse)
                        .gesture(
                            DragGesture()
                                .onChanged { v in
                                    dragOffset = v.translation
                                    dropHighlight = v.translation.width > 60
                                }
                                .onEnded { v in
                                    if v.translation.width > 60 {
                                        addRoom(suggestions[rooms.count % suggestions.count])
                                    }
                                    withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                                        dragOffset = .zero
                                    }
                                    dropHighlight = false
                                }
                        )
                    Text("Drag →").font(BLFont.label(10))
                        .foregroundColor(BLColor.secondaryText(scheme))
                }

                // Drop plan
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
                        .foregroundColor(dropHighlight ? BLColor.safety : BLColor.cyanLine.opacity(0.5))
                    if rooms.isEmpty {
                        Text("Drop here\nto add a room")
                            .font(BLFont.caption(12)).multilineTextAlignment(.center)
                            .foregroundColor(BLColor.secondaryText(scheme))
                    } else {
                        Text("\(rooms.count)")
                            .font(BLFont.display(36)).foregroundColor(BLColor.safety)
                            + Text("  areas").font(BLFont.caption(12)).foregroundColor(BLColor.secondaryText(scheme))
                    }
                }
                .frame(height: 90)
                .background(RoundedRectangle(cornerRadius: 16).fill(BLColor.card(scheme)))
                .scaleEffect(dropHighlight ? 1.03 : 1.0)
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: dropHighlight)
            }
            .padding(.horizontal, 24)

            // Manual add
            HStack(spacing: 10) {
                BLTextField(placeholder: "Add a room or area", text: $newRoom, icon: "plus.square")
                Button {
                    let trimmed = newRoom.trimmingCharacters(in: .whitespaces)
                    if !trimmed.isEmpty { addRoom(trimmed); newRoom = "" }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(BLColor.graphite)
                        .frame(width: 48, height: 48)
                        .background(RoundedRectangle(cornerRadius: 12).fill(BLGradient.safety))
                }
            }
            .padding(.horizontal, 24)

            // Quick suggestions
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(suggestions, id: \.self) { s in
                        Button { addRoom(s) } label: {
                            BLChip(text: "+ \(s)", color: BLColor.info)
                        }
                    }
                }.padding(.horizontal, 24)
            }

            // Added rooms
            ScrollView {
                VStack(spacing: 8) {
                    ForEach(Array(rooms.enumerated()), id: \.offset) { pair in
                        let idx: Int = pair.offset
                        HStack {
                            Circle().fill(Color(hex: Room.palette[idx % Room.palette.count]))
                                .frame(width: 12, height: 12)
                            Text(pair.element).font(BLFont.body(15))
                                .foregroundColor(BLColor.primaryText(scheme))
                            Spacer()
                            Button {
                                withAnimation { removeRoom(at: idx) }
                            } label: {
                                Image(systemName: "trash").foregroundColor(BLColor.danger)
                            }
                        }
                        .padding(.horizontal, 14).padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 12).fill(BLColor.card(scheme)))
                    }
                }
                .padding(.horizontal, 24)
            }
            Spacer(minLength: 4)
        }
        .onAppear { isVisible = true; hintPulse = true }
        .onDisappear { isVisible = false; hintPulse = false }
    }

    private func addRoom(_ name: String) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            rooms.append(name)
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func removeRoom(at index: Int) {
        guard rooms.indices.contains(index) else { return }
        var updated = rooms
        updated.remove(at: index)
        rooms = updated
    }
}

// MARK: - Page 3: Budget Mode (tilt parallax)

struct OnboardingBudgetPage: View {
    @Binding var budget: Double
    @Binding var mode: BudgetMode
    var currencySymbol: String
    @Environment(\.colorScheme) private var scheme
    @StateObject private var motion = MotionManager()
    @State private var autoDrift = false
    @State private var isVisible = false

    var body: some View {
        VStack(spacing: 20) {
            Spacer(minLength: 4)

            // Tilt-parallax blueprint stack
            GeometryReader { _ in
                ZStack {
                    parallaxLayer(depth: 8,  size: 150, color: BLColor.blueprintHi.opacity(0.6), icon: nil)
                    parallaxLayer(depth: 18, size: 110, color: BLColor.blueprint, icon: nil)
                    parallaxLayer(depth: 30, size: 0,   color: .clear,
                                  icon: "chart.pie.fill")
                }
                .frame(maxWidth: .infinity)
            }
            .frame(height: 170)

            VStack(spacing: 6) {
                Text("Track costs before they drift")
                    .font(BLFont.title(24)).multilineTextAlignment(.center)
                    .foregroundColor(BLColor.primaryText(scheme))
                Text("Tilt to explore the plan. Set a total limit and how you want to control spend.")
                    .font(BLFont.body(14)).multilineTextAlignment(.center)
                    .foregroundColor(BLColor.secondaryText(scheme))
                    .padding(.horizontal, 28)
            }

            // Budget amount
            VStack(spacing: 8) {
                Text("\(currencySymbol)\(Int(budget))")
                    .font(BLFont.display(40)).foregroundColor(BLColor.safety)
                Slider(value: $budget, in: 1000...80000, step: 500)
                    .accentColor(BLColor.safety)
                HStack {
                    Text("\(currencySymbol)1k").font(BLFont.caption(11)).foregroundColor(BLColor.secondaryText(scheme))
                    Spacer()
                    Text("\(currencySymbol)80k").font(BLFont.caption(11)).foregroundColor(BLColor.secondaryText(scheme))
                }
            }
            .padding(.horizontal, 28)

            // Mode picker
            VStack(spacing: 8) {
                Text("CONTROL FORMAT").font(BLFont.label(11)).tracking(1.2)
                    .foregroundColor(BLColor.secondaryText(scheme))
                HStack(spacing: 8) {
                    ForEach(BudgetMode.allCases) { m in
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { mode = m }
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: m.icon).font(.system(size: 18, weight: .bold))
                                Text(m.label).font(BLFont.caption(11))
                            }
                            .foregroundColor(mode == m ? BLColor.graphite : BLColor.primaryText(scheme))
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 12)
                                .fill(mode == m ? BLColor.safety : BLColor.card(scheme)))
                            .overlay(RoundedRectangle(cornerRadius: 12)
                                .stroke(BLColor.hairline(scheme), lineWidth: 1))
                        }
                        .buttonStyle(PressableButtonStyle())
                    }
                }
            }
            .padding(.horizontal, 24)

            Spacer(minLength: 4)
        }
        .onAppear {
            isVisible = true
            motion.start()
            withAnimation(.easeInOut(duration: 2.5).repeatForever(autoreverses: true)) { autoDrift = true }
        }
        .onDisappear {
            isVisible = false
            autoDrift = false
            motion.stop()
        }
    }

    // Parallax helper — offset scales with tilt (or auto-drift fallback).
    private func parallaxLayer(depth: CGFloat, size: CGFloat, color: Color, icon: String?) -> some View {
        let driftX: CGFloat = autoDrift ? 1 : -1
        let x = CGFloat(motion.roll) * depth + (motion.isLive ? 0 : driftX * depth * 0.4)
        let y = CGFloat(motion.pitch) * depth + (motion.isLive ? 0 : driftX * depth * 0.2)
        return Group {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.system(size: 56, weight: .bold))
                    .foregroundColor(BLColor.safety)
            } else {
                RoundedRectangle(cornerRadius: 18)
                    .fill(color)
                    .overlay(BlueprintGrid(spacing: 14)
                        .stroke(BLColor.cyanLine.opacity(0.2), lineWidth: 0.6)
                        .clipShape(RoundedRectangle(cornerRadius: 18)))
                    .overlay(RoundedRectangle(cornerRadius: 18)
                        .stroke(BLColor.cyanLine.opacity(0.35), lineWidth: 1))
                    .frame(width: size, height: size)
            }
        }
        .offset(x: x, y: y)
        .animation(.easeOut(duration: 0.2), value: motion.roll)
    }
}

// MARK: - Page 4: Ready (long-press to build)

struct OnboardingReadyPage: View {
    var type: ProjectType
    var rooms: [String]
    var budget: Double
    var mode: BudgetMode
    var money: (Double) -> String
    @Environment(\.colorScheme) private var scheme
    @State private var assembled = false
    @State private var ringPulse = false
    @State private var isVisible = false

    private var roomCount: Int { rooms.isEmpty ? 3 : rooms.count }

    var body: some View {
        VStack(spacing: 22) {
            Spacer(minLength: 4)

            // Assembling board scene (long-press to build/replay)
            ZStack {
                Circle()
                    .stroke(BLColor.safety.opacity(0.3), lineWidth: 2)
                    .frame(width: 210, height: 210)
                    .scaleEffect(ringPulse ? 1.05 : 0.95)
                    .animation(isVisible ? .easeInOut(duration: 1.8).repeatForever(autoreverses: true) : .default,
                               value: ringPulse)

                ForEach(0..<6, id: \.self) { i in
                    let angle = Double(i) / 6 * 2 * .pi
                    RoundedRectangle(cornerRadius: 8)
                        .fill(i % 2 == 0 ? BLColor.safety : BLColor.cyanLine)
                        .frame(width: 30, height: 30)
                        .offset(x: assembled ? cos(angle) * 78 : 0,
                                y: assembled ? sin(angle) * 78 : 0)
                        .opacity(assembled ? 1 : 0.2)
                        .rotationEffect(.degrees(assembled ? 0 : 90))
                }
                .animation(.spring(response: 0.6, dampingFraction: 0.65), value: assembled)

                VStack(spacing: 2) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 40, weight: .bold))
                        .foregroundColor(BLColor.success)
                    Text("Build Board").font(BLFont.label(10)).tracking(1)
                        .foregroundColor(BLColor.secondaryText(scheme))
                }
                .scaleEffect(assembled ? 1 : 0.6)
                .animation(.spring(response: 0.5, dampingFraction: 0.6), value: assembled)
            }
            .contentShape(Circle())
            .onLongPressGesture(minimumDuration: 0.25) {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                withAnimation { assembled = false }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                    withAnimation { assembled = true }
                }
            }

            VStack(spacing: 6) {
                Text("Your build board is ready")
                    .font(BLFont.title(26)).multilineTextAlignment(.center)
                    .foregroundColor(BLColor.primaryText(scheme))
                Text("Long-press the board to assemble it. Here's your starting structure:")
                    .font(BLFont.body(14)).multilineTextAlignment(.center)
                    .foregroundColor(BLColor.secondaryText(scheme))
                    .padding(.horizontal, 28)
            }

            // Summary tiles
            HStack(spacing: 10) {
                summaryTile(type.icon, type.title, "Type")
                summaryTile("square.grid.2x2.fill", "\(roomCount)", "Areas")
                summaryTile("dollarsign.circle.fill", money(budget), "Budget")
            }
            .padding(.horizontal, 20)

            HStack {
                Image(systemName: mode.icon).foregroundColor(BLColor.safety)
                Text("Tracking budget \(mode.label.lowercased())")
                    .font(BLFont.body(14)).foregroundColor(BLColor.secondaryText(scheme))
            }

            Spacer(minLength: 4)
        }
        .onAppear {
            isVisible = true; ringPulse = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                withAnimation { assembled = true }
            }
        }
        .onDisappear { isVisible = false; ringPulse = false; assembled = false }
    }

    private func summaryTile(_ icon: String, _ value: String, _ label: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 18, weight: .bold)).foregroundColor(BLColor.safety)
            Text(value).font(BLFont.headline(15)).foregroundColor(BLColor.primaryText(scheme))
                .lineLimit(1).minimumScaleFactor(0.6)
            Text(label.uppercased()).font(BLFont.label(9)).tracking(1)
                .foregroundColor(BLColor.secondaryText(scheme))
        }
        .frame(maxWidth: .infinity).padding(.vertical, 16)
        .background(RoundedRectangle(cornerRadius: 14).fill(BLColor.card(scheme)))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(BLColor.hairline(scheme), lineWidth: 1))
    }
}
