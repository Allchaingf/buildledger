//
//  PhotoMarkupView.swift
//  BuildLedger
//
//  Screen 3 — Site Photo Notes. Attach a photo, tap to drop a problem marker,
//  caption it and link it to a room. Stored locally (no upload).
//  Buttons 'Attach Photo' / 'Mark Problem'.
//

import SwiftUI

struct PhotoMarkupView: View {
    @EnvironmentObject private var store: ProjectStore
    @Environment(\.colorScheme) private var scheme

    @State private var showPicker = false
    @State private var detail: PhotoNote?
    @State private var toast = false
    @State private var toastMsg = ""

    var body: some View {
        BLScreen(
            title: "Site Photo Notes",
            primary: BLAction(title: "Attach Photo", icon: "photo") { showPicker = true },
            secondary: BLAction(title: "Mark Problem", icon: "mappin.and.ellipse") { markProblem() }
        ) {
            if store.data.photos.isEmpty {
                BLEmptyState(icon: "camera", title: "No site photos",
                             message: "Attach a photo of a room or junction, then drop a marker on the problem.")
            } else {
                let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(store.data.photos) { note in
                        Button { detail = note } label: { photoThumb(note) }
                            .buttonStyle(PlainButtonStyle())
                    }
                }
            }
        }
        .sheet(isPresented: $showPicker) {
            ImagePicker { image in
                let name = ImageStore.save(image)
                let note = PhotoNote(imageFileName: name, caption: "Site photo")
                store.addPhoto(note)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { detail = note }
            }
        }
        .sheet(item: $detail) { note in
            PhotoDetailView(note: note) { toastMsg = "Photo note saved"; toast = true }
                .environmentObject(store)
        }
        .blToast(isShown: $toast, message: toastMsg)
    }

    private func photoThumb(_ note: PhotoNote) -> some View {
        ZStack(alignment: .bottomLeading) {
            if let img = ImageStore.load(note.imageFileName) {
                Image(uiImage: img).resizable().scaledToFill()
                    .frame(height: 130).clipped()
            } else {
                Rectangle().fill(BLColor.cardAlt(scheme)).frame(height: 130)
                    .overlay(Image(systemName: "photo").foregroundColor(BLColor.secondaryText(scheme)))
            }
            // marker indicator
            GeometryReader { geo in
                Circle().fill(BLColor.safety)
                    .frame(width: 14, height: 14)
                    .overlay(Circle().stroke(Color.white, lineWidth: 2))
                    .position(x: geo.size.width * CGFloat(note.markerX),
                              y: geo.size.height * CGFloat(note.markerY))
            }
            LinearGradient(gradient: Gradient(colors: [.clear, .black.opacity(0.6)]),
                           startPoint: .center, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 2) {
                if !note.problem.isEmpty {
                    Text(note.problem).font(BLFont.caption(11)).foregroundColor(BLColor.safety).lineLimit(1)
                }
                Text(note.caption.isEmpty ? "Untitled" : note.caption)
                    .font(BLFont.caption(12)).foregroundColor(.white).lineLimit(1)
            }
            .padding(8)
        }
        .frame(height: 130)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(BLColor.hairline(scheme), lineWidth: 1))
    }

    private func markProblem() {
        if let latest = store.data.photos.last {
            detail = latest
        } else {
            toastMsg = "Attach a photo first"; toast = true
        }
    }
}

// MARK: - Detail / marker editor

struct PhotoDetailView: View {
    @Environment(\.presentationMode) private var presentation
    @EnvironmentObject private var store: ProjectStore
    @Environment(\.colorScheme) private var scheme

    @State var note: PhotoNote
    var onSave: () -> Void

    var body: some View {
        BLFormScaffold(title: "Photo Note",
                       onCancel: { presentation.wrappedValue.dismiss() },
                       onSave: { store.updatePhoto(note); onSave(); presentation.wrappedValue.dismiss() }) {
            // Image with tap-to-place marker
            GeometryReader { geo in
                ZStack {
                    if let img = ImageStore.load(note.imageFileName) {
                        Image(uiImage: img).resizable().scaledToFill()
                            .frame(width: geo.size.width, height: geo.size.width * 0.72)
                            .clipped()
                    } else {
                        Rectangle().fill(BLColor.cardAlt(scheme))
                            .frame(width: geo.size.width, height: geo.size.width * 0.72)
                    }
                    // marker
                    Circle().fill(BLColor.safety.opacity(0.25))
                        .frame(width: 44, height: 44)
                        .overlay(Image(systemName: "mappin.circle.fill")
                            .font(.system(size: 28)).foregroundColor(BLColor.danger))
                        .position(x: geo.size.width * CGFloat(note.markerX),
                                  y: geo.size.width * 0.72 * CGFloat(note.markerY))
                }
                .frame(width: geo.size.width, height: geo.size.width * 0.72)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0).onEnded { v in
                        let x = min(1, max(0, v.location.x / geo.size.width))
                        let y = min(1, max(0, v.location.y / (geo.size.width * 0.72)))
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            note.markerX = Double(x); note.markerY = Double(y)
                        }
                    })
            }
            .frame(height: UIScreen.main.bounds.width * 0.72)

            Text("Tap the photo to move the problem marker.")
                .font(BLFont.caption(11)).foregroundColor(BLColor.secondaryText(scheme))

            BLTextRow(label: "Caption", placeholder: "e.g. Kitchen wall junction", text: $note.caption, icon: "text.alignleft")
            BLTextRow(label: "Problem at marker", placeholder: "e.g. Cracked grout line", text: $note.problem, icon: "exclamationmark.triangle")
            BLRoomPicker(rooms: store.data.rooms, selection: $note.roomId)

            BLSecondaryButton(title: "Delete photo", icon: "trash") {
                store.deletePhoto(note); presentation.wrappedValue.dismiss()
            }
        }
    }
}
