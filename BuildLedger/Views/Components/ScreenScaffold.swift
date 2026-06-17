//
//  ScreenScaffold.swift
//  BuildLedger
//
//  Standard scaffold for the functional screens: themed background, scrollable
//  content, and a floating bottom action bar carrying the screen's primary /
//  secondary actions (matching the spec's per-screen button pairs).
//

import SwiftUI

struct BLAction {
    var title: String
    var icon: String
    var action: () -> Void
}

struct BLScreen<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    var title: String
    var subtitle: String? = nil
    var primary: BLAction? = nil
    var secondary: BLAction? = nil
    var scroll: Bool = true
    let content: () -> Content

    init(title: String, subtitle: String? = nil,
         primary: BLAction? = nil, secondary: BLAction? = nil, scroll: Bool = true,
         @ViewBuilder content: @escaping () -> Content) {
        self.title = title; self.subtitle = subtitle
        self.primary = primary; self.secondary = secondary
        self.scroll = scroll; self.content = content
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            BlueprintBackground(scheme: scheme)

            Group {
                if scroll {
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 14) {
                            if let s = subtitle {
                                Text(s).font(BLFont.body(14))
                                    .foregroundColor(BLColor.secondaryText(scheme))
                            }
                            content()
                            Color.clear.frame(height: (primary != nil || secondary != nil) ? 96 : 16)
                        }
                        .padding(16)
                    }
                } else {
                    content()
                }
            }

            if primary != nil || secondary != nil {
                actionBar
            }
        }
        .navigationBarTitle(title, displayMode: .inline)
    }

    private var actionBar: some View {
        HStack(spacing: 12) {
            if let secondary = secondary {
                BLSecondaryButton(title: secondary.title, icon: secondary.icon, action: secondary.action)
            }
            if let primary = primary {
                BLPrimaryButton(title: primary.title, icon: primary.icon, action: primary.action)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 14)
        .background(
            BLColor.surface(scheme).opacity(0.0)
                .background(
                    LinearGradient(gradient: Gradient(colors: [
                        BLColor.surface(scheme).opacity(0),
                        BLColor.surface(scheme).opacity(0.9),
                        BLColor.surface(scheme)
                    ]), startPoint: .top, endPoint: .bottom)
                )
                .ignoresSafeArea(edges: .bottom)
        )
    }
}

// MARK: - Navigation tile (for the More hub grid)

struct BLNavTile: View {
    @Environment(\.colorScheme) private var scheme
    var title: String
    var icon: String
    var tint: Color
    var badge: Int? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(tint)
                    .frame(width: 42, height: 42)
                    .background(RoundedRectangle(cornerRadius: 11).fill(tint.opacity(0.16)))
                Spacer()
                if let badge = badge, badge > 0 {
                    Text("\(badge)").font(BLFont.label(11))
                        .foregroundColor(.white)
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(Capsule().fill(BLColor.danger))
                }
            }
            Text(title).font(BLFont.headline(15))
                .foregroundColor(BLColor.primaryText(scheme))
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 104, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: BLMetric.radius, style: .continuous).fill(BLColor.card(scheme)))
        .overlay(RoundedRectangle(cornerRadius: BLMetric.radius, style: .continuous)
            .stroke(BLColor.hairline(scheme), lineWidth: 1))
        .shadow(color: Color.black.opacity(scheme == .dark ? 0.3 : 0.05), radius: 10, y: 5)
    }
}
