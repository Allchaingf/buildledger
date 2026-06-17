//
//  BLComponents.swift
//  BuildLedger
//
//  Reusable, custom-styled component library. Nothing here uses default plain
//  SwiftUI styling — every control is themed as a blueprint card / safety chip.
//

import SwiftUI

// MARK: - Blueprint card container

struct BLCard<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    var padding: CGFloat = BLMetric.pad
    var accent: Color? = nil
    let content: () -> Content

    init(padding: CGFloat = BLMetric.pad, accent: Color? = nil,
         @ViewBuilder content: @escaping () -> Content) {
        self.padding = padding
        self.accent = accent
        self.content = content
    }

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: BLMetric.radius, style: .continuous)
                    .fill(BLColor.card(scheme))
            )
            .overlay(
                RoundedRectangle(cornerRadius: BLMetric.radius, style: .continuous)
                    .stroke(BLColor.hairline(scheme), lineWidth: 1)
            )
            .overlay(
                Group {
                    if let accent = accent {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(accent)
                            .frame(width: 4, height: 28)
                            .offset(x: 0, y: 14)
                    }
                },
                alignment: .topLeading
            )
            .shadow(color: Color.black.opacity(scheme == .dark ? 0.35 : 0.06),
                    radius: BLMetric.cardShadow, x: 0, y: 6)
    }
}

// MARK: - Primary button (safety-yellow, pressable)

struct BLPrimaryButton: View {
    var title: String
    var icon: String? = nil
    var fullWidth: Bool = true
    var action: () -> Void
    @State private var pressed = false

    var body: some View {
        Button(action: {
            let gen = UIImpactFeedbackGenerator(style: .medium)
            gen.impactOccurred()
            action()
        }) {
            HStack(spacing: 8) {
                if let icon = icon { Image(systemName: icon) }
                Text(title).font(BLFont.headline(16))
            }
            .foregroundColor(BLColor.graphite)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.vertical, 15)
            .padding(.horizontal, 22)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous).fill(BLGradient.safety)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color.white.opacity(0.25), lineWidth: 1)
            )
            .shadow(color: BLColor.safety.opacity(0.4), radius: 12, x: 0, y: 6)
        }
        .buttonStyle(PressableButtonStyle())
    }
}

// MARK: - Secondary button (outlined graphite/blueprint)

struct BLSecondaryButton: View {
    @Environment(\.colorScheme) private var scheme
    var title: String
    var icon: String? = nil
    var fullWidth: Bool = true
    var action: () -> Void

    var body: some View {
        Button(action: {
            let gen = UIImpactFeedbackGenerator(style: .light)
            gen.impactOccurred()
            action()
        }) {
            HStack(spacing: 8) {
                if let icon = icon { Image(systemName: icon) }
                Text(title).font(BLFont.headline(16))
            }
            .foregroundColor(BLColor.primaryText(scheme))
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.vertical, 15)
            .padding(.horizontal, 22)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(BLColor.cardAlt(scheme))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(BLColor.cyanLine.opacity(0.5), lineWidth: 1)
            )
        }
        .buttonStyle(PressableButtonStyle())
    }
}

/// Scale-on-tap micro-animation used by both buttons.
struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Section header

struct BLSectionHeader: View {
    @Environment(\.colorScheme) private var scheme
    var title: String
    var systemImage: String? = nil
    var trailing: AnyView? = nil

    var body: some View {
        HStack(spacing: 8) {
            if let img = systemImage {
                Image(systemName: img).foregroundColor(BLColor.safety)
            }
            Text(title.uppercased())
                .font(BLFont.label(12))
                .tracking(1.2)
                .foregroundColor(BLColor.secondaryText(scheme))
            Spacer()
            if let trailing = trailing { trailing }
        }
    }
}

// MARK: - Themed text field

struct BLTextField: View {
    @Environment(\.colorScheme) private var scheme
    var placeholder: String
    @Binding var text: String
    var icon: String? = nil
    var keyboard: UIKeyboardType = .default

    var body: some View {
        HStack(spacing: 10) {
            if let icon = icon {
                Image(systemName: icon).foregroundColor(BLColor.secondaryText(scheme))
            }
            TextField(placeholder, text: $text)
                .keyboardType(keyboard)
                .font(BLFont.body(16))
                .foregroundColor(BLColor.primaryText(scheme))
        }
        .padding(.vertical, 13)
        .padding(.horizontal, 14)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(BLColor.cardAlt(scheme))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(BLColor.hairline(scheme), lineWidth: 1)
        )
    }
}

// MARK: - Status chip / pill

struct BLChip: View {
    var text: String
    var color: Color
    var filled: Bool = false

    var body: some View {
        Text(text)
            .font(BLFont.label(11))
            .tracking(0.5)
            .foregroundColor(filled ? .white : color)
            .padding(.vertical, 5)
            .padding(.horizontal, 10)
            .background(
                Capsule().fill(filled ? color : color.opacity(0.16))
            )
    }
}

// MARK: - Progress bar

struct BLProgressBar: View {
    @Environment(\.colorScheme) private var scheme
    var value: Double           // 0...1
    var tint: Color = BLColor.safety
    var height: CGFloat = 10

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(BLColor.cardAlt(scheme))
                Capsule()
                    .fill(LinearGradient(gradient: Gradient(colors: [tint.opacity(0.7), tint]),
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(0, min(1, value)) * geo.size.width)
                    .animation(.spring(response: 0.5, dampingFraction: 0.8), value: value)
            }
        }
        .frame(height: height)
    }
}

// MARK: - Stat tile (compact KPI)

struct BLStatTile: View {
    @Environment(\.colorScheme) private var scheme
    var title: String
    var value: String
    var icon: String
    var tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(tint)
                Spacer()
            }
            Text(value)
                .font(BLFont.title(22))
                .foregroundColor(BLColor.primaryText(scheme))
                .lineLimit(1).minimumScaleFactor(0.6)
            Text(title.uppercased())
                .font(BLFont.label(10))
                .tracking(0.8)
                .foregroundColor(BLColor.secondaryText(scheme))
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: BLMetric.radiusSmall, style: .continuous)
                .fill(BLColor.card(scheme))
        )
        .overlay(
            RoundedRectangle(cornerRadius: BLMetric.radiusSmall, style: .continuous)
                .stroke(tint.opacity(0.25), lineWidth: 1)
        )
    }
}

// MARK: - Empty state

struct BLEmptyState: View {
    @Environment(\.colorScheme) private var scheme
    var icon: String
    var title: String
    var message: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 40, weight: .light))
                .foregroundColor(BLColor.cyanLine.opacity(0.7))
            Text(title).font(BLFont.headline(17))
                .foregroundColor(BLColor.primaryText(scheme))
            Text(message).font(BLFont.body(14))
                .multilineTextAlignment(.center)
                .foregroundColor(BLColor.secondaryText(scheme))
                .padding(.horizontal, 24)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}

// MARK: - Toast / confirmation banner

struct BLToast: View {
    var message: String
    var icon: String = "checkmark.circle.fill"
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundColor(BLColor.graphite)
            Text(message).font(BLFont.headline(14)).foregroundColor(BLColor.graphite)
        }
        .padding(.vertical, 12).padding(.horizontal, 18)
        .background(Capsule().fill(BLGradient.safety))
        .shadow(color: Color.black.opacity(0.25), radius: 10, y: 4)
        .padding(.bottom, 8)
    }
}

// MARK: - Toast modifier

extension View {
    /// Overlays a transient confirmation toast that auto-dismisses.
    func blToast(isShown: Binding<Bool>, message: String, icon: String = "checkmark.circle.fill") -> some View {
        self.overlay(
            Group {
                if isShown.wrappedValue {
                    BLToast(message: message, icon: icon)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                    isShown.wrappedValue = false
                                }
                            }
                        }
                }
            },
            alignment: .bottom
        )
    }

    /// Standard themed screen background.
    func blScreenBackground(_ scheme: ColorScheme, motifs: Bool = true) -> some View {
        self.background(BlueprintBackground(scheme: scheme, showMotifs: motifs))
    }
}

// MARK: - Mini bar chart (used in analytics; Charts framework is iOS 16+)

struct BLBarChart: View {
    @Environment(\.colorScheme) private var scheme
    /// (label, value, optional secondary value for plan/fact compare)
    var data: [(String, Double, Double?)]
    var tint: Color = BLColor.safety
    var secondaryTint: Color = BLColor.info

    private var maxValue: Double {
        let primary = data.map { $0.1 }
        let secondary = data.compactMap { $0.2 }
        return max(1, (primary + secondary).max() ?? 1)
    }

    var body: some View {
        GeometryReader { geo in
            let barCount = max(1, data.count)
            let slot = geo.size.width / CGFloat(barCount)
            HStack(alignment: .bottom, spacing: 0) {
                ForEach(Array(data.enumerated()), id: \.offset) { _, item in
                    VStack(spacing: 6) {
                        ZStack(alignment: .bottom) {
                            HStack(alignment: .bottom, spacing: 3) {
                                Capsule()
                                    .fill(tint)
                                    .frame(width: item.2 == nil ? slot * 0.4 : slot * 0.22,
                                           height: max(3, CGFloat(item.1 / maxValue) * (geo.size.height - 26)))
                                if let secondary = item.2 {
                                    Capsule()
                                        .fill(secondaryTint.opacity(0.7))
                                        .frame(width: slot * 0.22,
                                               height: max(3, CGFloat(secondary / maxValue) * (geo.size.height - 26)))
                                }
                            }
                        }
                        .frame(maxHeight: .infinity, alignment: .bottom)
                        Text(item.0)
                            .font(BLFont.label(9))
                            .foregroundColor(BLColor.secondaryText(scheme))
                            .lineLimit(1).minimumScaleFactor(0.6)
                    }
                    .frame(width: slot)
                }
            }
        }
    }
}
