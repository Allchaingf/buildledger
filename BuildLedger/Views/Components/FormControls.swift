//
//  FormControls.swift
//  BuildLedger
//
//  Shared, themed form building blocks used by every add/edit sheet. Keeps the
//  CRUD screens consistent and avoids repeating NavigationView/toolbar boilerplate.
//  iOS 14 compatible (navigationBarItems, no toolbar/searchable).
//

import SwiftUI

// MARK: - Sheet scaffold

struct BLFormScaffold<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    let title: String
    var saveTitle: String = "Save"
    var saveDisabled: Bool = false
    let onCancel: () -> Void
    let onSave: () -> Void
    let content: () -> Content

    init(title: String, saveTitle: String = "Save", saveDisabled: Bool = false,
         onCancel: @escaping () -> Void, onSave: @escaping () -> Void,
         @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.saveTitle = saveTitle
        self.saveDisabled = saveDisabled
        self.onCancel = onCancel
        self.onSave = onSave
        self.content = content
    }

    var body: some View {
        NavigationView {
            ZStack {
                BlueprintBackground(scheme: scheme, showMotifs: false)
                ScrollView {
                    VStack(spacing: 16) { content() }
                        .padding(16)
                        .padding(.bottom, 30)
                }
            }
            .navigationBarTitle(title, displayMode: .inline)
            .navigationBarItems(
                leading: Button("Cancel") { onCancel() }
                    .foregroundColor(BLColor.secondaryText(scheme)),
                trailing: Button(action: onSave) {
                    Text(saveTitle).font(BLFont.headline(16))
                        .foregroundColor(saveDisabled ? BLColor.secondaryText(scheme) : BLColor.safetyDeep)
                }.disabled(saveDisabled)
            )
        }
        .accentColor(BLColor.safety)
    }
}

// MARK: - Field card

struct BLFieldCard<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    var label: String
    let content: () -> Content
    init(_ label: String, @ViewBuilder content: @escaping () -> Content) {
        self.label = label; self.content = content
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label.uppercased()).font(BLFont.label(11)).tracking(1)
                .foregroundColor(BLColor.secondaryText(scheme))
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Numeric field (binds Double via text)

struct BLNumberField: View {
    @Environment(\.colorScheme) private var scheme
    var label: String
    @Binding var value: Double
    var suffix: String = ""

    @State private var text: String = ""

    var body: some View {
        BLFieldCard(label) {
            HStack {
                TextField("0", text: Binding(
                    get: { text },
                    set: { newVal in
                        text = newVal
                        value = Double(newVal.replacingOccurrences(of: ",", with: ".")) ?? 0
                    }))
                    .keyboardType(.decimalPad)
                    .font(BLFont.body(16))
                    .foregroundColor(BLColor.primaryText(scheme))
                if !suffix.isEmpty {
                    Text(suffix).font(BLFont.caption(13)).foregroundColor(BLColor.secondaryText(scheme))
                }
            }
            .padding(.vertical, 13).padding(.horizontal, 14)
            .background(RoundedRectangle(cornerRadius: 12).fill(BLColor.cardAlt(scheme)))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(BLColor.hairline(scheme), lineWidth: 1))
        }
        .onAppear { text = value == 0 ? "" : trimmed(value) }
    }

    private func trimmed(_ d: Double) -> String {
        d.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(d)) : String(d)
    }
}

// MARK: - Text field row

struct BLTextRow: View {
    var label: String
    var placeholder: String
    @Binding var text: String
    var icon: String? = nil
    var body: some View {
        BLFieldCard(label) { BLTextField(placeholder: placeholder, text: $text, icon: icon) }
    }
}

// MARK: - Generic enum segmented selector

struct BLEnumPicker<T: Hashable>: View {
    @Environment(\.colorScheme) private var scheme
    var label: String
    var options: [T]
    @Binding var selection: T
    var title: (T) -> String
    var tint: (T) -> Color = { _ in BLColor.safety }

    var body: some View {
        BLFieldCard(label) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(options, id: \.self) { opt in
                        let selected = opt == selection
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selection = opt }
                        } label: {
                            Text(title(opt))
                                .font(BLFont.caption(13))
                                .foregroundColor(selected ? BLColor.graphite : BLColor.primaryText(scheme))
                                .padding(.vertical, 9).padding(.horizontal, 14)
                                .background(Capsule().fill(selected ? tint(opt) : BLColor.cardAlt(scheme)))
                                .overlay(Capsule().stroke(BLColor.hairline(scheme), lineWidth: 1))
                        }
                        .buttonStyle(PressableButtonStyle())
                    }
                }
            }
        }
    }
}

// MARK: - Optional room picker

struct BLRoomPicker: View {
    @Environment(\.colorScheme) private var scheme
    var rooms: [Room]
    @Binding var selection: UUID?

    var body: some View {
        BLFieldCard("Room / area") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    chip(text: "Unassigned", color: BLColor.secondaryText(scheme), isOn: selection == nil) {
                        selection = nil
                    }
                    ForEach(rooms) { r in
                        chip(text: r.name, color: r.color, isOn: selection == r.id) {
                            selection = r.id
                        }
                    }
                }
            }
        }
    }

    private func chip(text: String, color: Color, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { action() }
        } label: {
            HStack(spacing: 6) {
                Circle().fill(color).frame(width: 9, height: 9)
                Text(text).font(BLFont.caption(13))
                    .foregroundColor(isOn ? BLColor.graphite : BLColor.primaryText(scheme))
            }
            .padding(.vertical, 9).padding(.horizontal, 14)
            .background(Capsule().fill(isOn ? BLColor.safety : BLColor.cardAlt(scheme)))
            .overlay(Capsule().stroke(BLColor.hairline(scheme), lineWidth: 1))
        }
        .buttonStyle(PressableButtonStyle())
    }
}

// MARK: - Date row

struct BLDateRow: View {
    @Environment(\.colorScheme) private var scheme
    var label: String
    @Binding var date: Date
    var body: some View {
        BLFieldCard(label) {
            DatePicker("", selection: $date, displayedComponents: .date)
                .labelsHidden()
                .accentColor(BLColor.safety)
                .padding(.vertical, 6).padding(.horizontal, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 12).fill(BLColor.cardAlt(scheme)))
        }
    }
}

// MARK: - Toggle row

struct BLToggleRow: View {
    @Environment(\.colorScheme) private var scheme
    var label: String
    var subtitle: String? = nil
    @Binding var isOn: Bool
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(BLFont.headline(15)).foregroundColor(BLColor.primaryText(scheme))
                if let s = subtitle {
                    Text(s).font(BLFont.caption(12)).foregroundColor(BLColor.secondaryText(scheme))
                }
            }
            Spacer()
            Toggle("", isOn: $isOn).labelsHidden()
                .toggleStyle(SwitchToggleStyle(tint: BLColor.safety))
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 12).fill(BLColor.card(scheme)))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(BLColor.hairline(scheme), lineWidth: 1))
    }
}

// MARK: - Row card used across list screens

struct BLListRow<Leading: View, Trailing: View>: View {
    @Environment(\.colorScheme) private var scheme
    var accent: Color
    let leading: () -> Leading
    let trailing: () -> Trailing

    init(accent: Color, @ViewBuilder leading: @escaping () -> Leading,
         @ViewBuilder trailing: @escaping () -> Trailing) {
        self.accent = accent; self.leading = leading; self.trailing = trailing
    }

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 3).fill(accent).frame(width: 4, height: 38)
            leading()
            Spacer(minLength: 6)
            trailing()
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14).fill(BLColor.card(scheme)))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(BLColor.hairline(scheme), lineWidth: 1))
    }
}
