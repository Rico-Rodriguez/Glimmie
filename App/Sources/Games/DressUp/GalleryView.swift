import SwiftUI

struct GalleryView: View {
    @ObservedObject var store: LookStore
    let close: () -> Void
    let open: (Look) -> Void
    @State private var exportRequest: CaregiverPhotoGate.Request?
    @State private var exportResult: PhotoExportResult?
    @State private var savedToPhotos: Set<UUID> = []
    @State private var savingToPhotos: Set<UUID> = []
    @State private var decorating: Look?
    @State private var viewingScene: PlayhousePhoto?
    @State private var albumFailure = false

    private let columns = [GridItem(.adaptive(minimum: 172, maximum: 255), spacing: 22)]

    private enum Entry: Identifiable {
        case portrait(Look)
        case playhouse(PlayhousePhoto)

        var id: UUID {
            switch self {
            case .portrait(let l): return l.id
            case .playhouse(let p): return p.id
            }
        }

        var saved: Date {
            switch self {
            case .portrait(let l): return l.saved
            case .playhouse(let p): return p.saved
            }
        }
    }

    private var entries: [Entry] {
        (store.gallery.map(Entry.portrait) + store.playhousePhotos.map(Entry.playhouse))
            .sorted { $0.saved > $1.saved }
    }

    var body: some View {
        ZStack {
            Color(hex: 0xFFF1F6).ignoresSafeArea()
            DrawerBackground().opacity(0.6)
            Group {
                VStack(spacing: 18) {
                    HStack {
                        RoundButton(symbol: "chevron.down", tint: Theme.pink, size: GameChromeLayout.buttonSize) {
                            Sound.shared.play(.whoosh, volume: 0.6)
                            close()
                        }
                        .accessibilityLabel("Close gallery")
                        Spacer()
                        ChromeIcon(name: "photo.on.rectangle.angled", size: 44)
                            .foregroundStyle(Color(hex: 0x46B7B0))
                        Spacer()
                        Color.clear.frame(width: GameChromeLayout.buttonSize, height: GameChromeLayout.buttonSize)
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 18)

                    if entries.isEmpty {
                        Spacer()
                        Button {
                            Sound.shared.play(.whoosh, volume: 0.6)
                            Sound.shared.tap()
                            close()
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(Color.white.opacity(0.92))
                                    .frame(width: 176, height: 176)
                                    .overlay(Circle().stroke(Theme.blush, lineWidth: 5))
                                    .shadow(color: Theme.ink.opacity(0.14), radius: 10, y: 6)
                                ChromeIcon(name: "camera.fill", size: 76)
                                    .foregroundStyle(Theme.pink)
                                ChromeIcon(name: "sparkles", size: 32)
                                    .foregroundStyle(Theme.lemon)
                                    .offset(x: 48, y: -44)
                            }
                        }
                        .buttonStyle(Squish())
                        .accessibilityLabel("Take Photo")
                        Spacer()
                    } else {
                        ScrollView(showsIndicators: false) {
                            LazyVGrid(columns: columns, spacing: 22) {
                                ForEach(entries) { entry in
                                    switch entry {
                                    case .portrait(let look):
                                        card(look)
                                    case .playhouse(let photo):
                                        playhouseCard(photo)
                                    }
                                }
                            }
                            .padding(.horizontal, 30)
                            .padding(.bottom, 30)
                        }
                    }
                }
            }
            .accessibilityHidden(decorating != nil || viewingScene != nil)
            if let d = decorating {
                PhotoStudio(
                    look: d,
                    cancel: {
                        withAnimation(.spring(response: 0.4)) { decorating = nil }
                    },
                    done: { look in
                        guard store.update(look) else { albumFailure = true; return }
                        savedToPhotos.remove(look.id)
                        withAnimation(.spring(response: 0.4)) { decorating = nil }
                    }
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(1)
            }
            if let scenePhoto = viewingScene {
                playhouseLightbox(scenePhoto)
                    .transition(.opacity)
                    .zIndex(2)
            }
        }
        .photoExportSheet($exportRequest, result: $exportResult)
        .alert("Gallery not updated", isPresented: $albumFailure) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Check free space on this device and try again. Your previous picture is safe.")
        }
    }

    private func askToExport(_ id: UUID, image: @escaping @MainActor () -> UIImage?) {
        guard !savingToPhotos.contains(id), !savedToPhotos.contains(id) else { return }
        exportRequest = CaregiverPhotoGate.Request { authorization in
            guard let rendered = image() else { exportResult = .failed; return }
            savingToPhotos.insert(id)
            PhotoSaver.save(image: rendered, authorization: authorization) { ok in
                savingToPhotos.remove(id)
                exportResult = ok
                if ok == .saved {
                    Sound.shared.play(.sparkle)
                    savedToPhotos.insert(id)
                }
            }
        }
    }

    private func copyLabel(_ id: UUID) -> String {
        if savedToPhotos.contains(id) { return "Copy already saved to Photos" }
        if savingToPhotos.contains(id) { return "Saving a copy to Photos" }
        return "Grown-ups: save a copy to Photos"
    }

    private func card(_ look: Look) -> some View {
        ZStack(alignment: .topTrailing) {
            Button {
                Sound.shared.play(.pop)
                open(look)
            } label: {
                PhotoView(look: look)
                    .aspectRatio(PhotoBase.aspect, contentMode: .fit)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).stroke(.white, lineWidth: 8))
                    .shadow(color: Theme.ink.opacity(0.2), radius: 10, y: 6)
            }
            .buttonStyle(Squish())
            .accessibilityLabel("Wear this saved outfit")
            .accessibilityValue(look.saved.formatted(date: .abbreviated, time: .shortened))

            deleteButton(id: look.id) {
                if !store.delete(look) { albumFailure = true }
            }
        }
        .overlay(alignment: .bottomLeading) {
            Button {
                askToExport(look.id) { PhotoSaver.image(for: look) }
            } label: {
                saveBadge(id: look.id)
            }
            .accessibilityLabel(copyLabel(look.id))
            .disabled(savingToPhotos.contains(look.id) || savedToPhotos.contains(look.id))
            .buttonStyle(Squish())
            .offset(x: -6, y: 8)
        }
        .overlay(alignment: .bottomTrailing) {
            Button {
                Sound.shared.play(.whoosh, volume: 0.6)
                withAnimation(.spring(response: 0.4)) { decorating = look }
            } label: {
                ChromeIcon(name: "star.fill", size: 22)
                    .foregroundStyle(.white)
                    .frame(width: 50, height: 50)
                    .background(Circle().fill(Color(hex: 0xFFB23E)))
                    .overlay(Circle().stroke(.white, lineWidth: 3))
            }
            .buttonStyle(Squish())
            .accessibilityLabel("Edit stickers and frame")
            .offset(x: 6, y: 8)
        }
    }

    private func playhouseCard(_ photo: PlayhousePhoto) -> some View {
        ZStack(alignment: .topTrailing) {
            Button {
                Sound.shared.play(.pop)
                withAnimation(.spring(response: 0.35)) { viewingScene = photo }
            } label: {
                ZStack {
                    Color(hex: 0xFFFDF8)
                    if let uiImage = photo.loadImage() {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                    } else {
                        ChromeIcon(name: "theatermasks.fill", size: 46)
                            .foregroundStyle(Theme.lilac)
                    }
                }
                .aspectRatio(PhotoBase.aspect, contentMode: .fit)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).stroke(.white, lineWidth: 8))
                .shadow(color: Theme.ink.opacity(0.2), radius: 10, y: 6)
            }
            .buttonStyle(Squish())
            .accessibilityLabel("Open playhouse picture")
            .accessibilityValue(photo.saved.formatted(date: .abbreviated, time: .shortened))

                Button { if !store.togglePlayhouseFavorite(photo.id) { albumFailure = true } } label: {
                ChromeIcon(name: photo.favorite == true ? "heart.fill" : "heart", size: 24)
                    .foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(Theme.berry))
            }
            .buttonStyle(Squish())
            .accessibilityLabel(photo.favorite == true ? "Unfavorite playhouse photo" : "Keep this playhouse photo")
            .padding(.trailing, 56)

            deleteButton(id: photo.id) {
                if !store.deletePlayhousePhoto(photo) { albumFailure = true }
            }
        }
        .overlay(alignment: .bottomLeading) {
            Button {
                askToExport(photo.id) { photo.loadImage() }
            } label: {
                saveBadge(id: photo.id)
            }
            .accessibilityLabel(copyLabel(photo.id))
            .disabled(savingToPhotos.contains(photo.id) || savedToPhotos.contains(photo.id))
            .buttonStyle(Squish())
            .offset(x: -6, y: 8)
        }
        .overlay(alignment: .bottomTrailing) {
            ChromeIcon(name: "house.fill", size: 20)
                .foregroundStyle(.white)
                .frame(width: 46, height: 46)
                .background(Circle().fill(Theme.lilac))
                .overlay(Circle().stroke(.white, lineWidth: 3))
                .offset(x: 6, y: 8)
                .allowsHitTesting(false)
        }
    }

    private func playhouseLightbox(_ photo: PlayhousePhoto) -> some View {
        ZStack {
            Theme.ink.opacity(0.55)
                .ignoresSafeArea()
                .onTapGesture {
                    Sound.shared.play(.whoosh, volume: 0.5)
                    withAnimation(.spring(response: 0.35)) { viewingScene = nil }
                }
            Group {
                VStack(spacing: 18) {
                    HStack {
                        RoundButton(symbol: "xmark", tint: Theme.pink, size: GameChromeLayout.buttonSize) {
                            Sound.shared.play(.whoosh, volume: 0.5)
                            withAnimation(.spring(response: 0.35)) { viewingScene = nil }
                        }
                        .accessibilityLabel("Close playhouse picture")
                        Spacer()
                        RoundButton(
                            symbol: savedToPhotos.contains(photo.id) ? "checkmark" : "lock.fill",
                            tint: savedToPhotos.contains(photo.id) ? Color(hex: 0x6CCB8B) : Color(hex: 0x46B7B0),
                            size: GameChromeLayout.buttonSize
                        ) {
                            askToExport(photo.id) { photo.loadImage() }
                        }
                        .accessibilityLabel(copyLabel(photo.id))
                        .disabled(savingToPhotos.contains(photo.id) || savedToPhotos.contains(photo.id))
                    }
                    .padding(.horizontal, 28)
                    .padding(.top, 20)

                    Spacer()
                    if let uiImage = photo.loadImage() {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: 860, maxHeight: 620)
                            .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 34, style: .continuous).stroke(.white, lineWidth: 12))
                            .shadow(color: Theme.ink.opacity(0.32), radius: 20, y: 10)
                    }
                    Spacer()
                }
            }
        }
    }

    private func deleteButton(id: UUID, performDelete: @escaping () -> Void) -> some View {
        ProtectedResetButton(symbol: "trash.fill", tint: Theme.berry, size: 50,
                             requiresConfirm: true, accessibilityLabel: "Delete picture") {
            performDelete()
        }
        .disabled(savingToPhotos.contains(id))
        .offset(x: 8, y: -8)
    }

    private func saveBadge(id: UUID) -> some View {
        ChromeIcon(name: savedToPhotos.contains(id) ? "checkmark" : "lock.fill", size: 20)
            .foregroundStyle(.white)
            .frame(width: 50, height: 50)
            .background(Circle().fill(savedToPhotos.contains(id) ? Color(hex: 0x6CCB8B) : Color(hex: 0x46B7B0)))
            .overlay(Circle().stroke(.white, lineWidth: 3))
    }
}
