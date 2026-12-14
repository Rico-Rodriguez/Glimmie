import SwiftUI

// MARK: - Waiting room: every patient on a cushion chair, with a thought bubble of what's wrong.

struct VetLobbyView: View {
    static let seatBottomPadding: CGFloat = 58

    @ObservedObject var clinic: VetClinic
    var stageWidth: CGFloat = GameChromeLayout.width
    let onExit: () -> Void
    let onPick: (String) -> Void

    @State private var showBook = false

    var body: some View {
        ZStack {
            GameStage(stageWidth: stageWidth, background: {
                Canvas { ctx, size in VetDraw.room("lobby", size: size, in: ctx) }
            }) {
                ZStack {
                    VStack(spacing: 0) {
                        Spacer(minLength: 108)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(alignment: .bottom, spacing: 18) {
                                ForEach(Array(clinic.waitingOrder().enumerated()), id: \.element) { i, a in
                                    VetSeat(clinic: clinic, animal: a, index: i) {
                                        Sound.shared.play(.pop, volume: 0.7)
                                        VetSound.shared.play(.hop, volume: 0.6)
                                        Sound.shared.tap()
                                        onPick(a)
                                    }
                                }
                            }
                            .padding(.horizontal, 40 + VetLayout.sideInset(for: stageWidth))
                            .padding(.top, 20)
                            .padding(.bottom, Self.seatBottomPadding)
                        }
                        .frame(height: 20 + VetSeat.cueHeight + 420 + Self.seatBottomPadding)
                    }

                    GameTopBar(
                        gameID: PetVetGame.id,
                        showStickerBook: true,
                        showCoins: true,
                        onExit: onExit,
                        onStickerBook: {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                showBook = true
                            }
                        },
                        center: {
                            if let first = clinic.suggestedPatient {
                                RoomPictureShelf(label: "See next patient, " + first, width: 190, height: 98, isNext: true, action: {
                                    Sound.shared.tap()
                                    onPick(first)
                                }) {
                                    HStack(spacing: 10) {
                                        VetPatientPicture(animal: first, face: .wow, stickers: clinic.stickers(first))
                                            .frame(width: 84, height: 90)
                                        ChromeIcon(name: "arrow.right", size: 40).foregroundStyle(Theme.eucalyptusShade)
                                    }
                                }
                            }
                        },
                        trailing: {
                            EmptyView()
                        }
                    )
                    .padding(.horizontal, VetLayout.sideInset(for: stageWidth))

                    // Keep even the outer stars above the patients as the sticker flies home.
                    StickerToast(game: PetVetGame.id, target: CGPoint(x: 132 + VetLayout.sideInset(for: stageWidth), y: 50),
                                 center: CGPoint(x: stageWidth / 2, y: 206), arcHeight: 48)
                }
                .frame(width: stageWidth, height: GameChromeLayout.height)
                .coinPurse(game: PetVetGame.id)
                .accessibilityHidden(showBook)
            }

            if showBook {
                StickerBookView(game: PetVetGame.id) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        showBook = false
                    }
                }
                .transition(.identity)
                .zIndex(5)
            }
        }
        .onAppear { clinic.prepareWaitingRoom() }
        .ignoresSafeArea()
        .defersSystemGestures(on: .bottom)
    }
}

struct VetSeat: View {
    // Reserve the bubble and its dots above the highest eyes (the frog).
    static let cueHeight: CGFloat = 94

    @ObservedObject var clinic: VetClinic
    let animal: String
    let index: Int
    let tap: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var bob = false

    var body: some View {
        let visit = clinic.visit(animal)
        let sick = !visit.healed && !visit.spots.isEmpty
        Button(action: tap) {
            ZStack(alignment: .bottom) {
                Ellipse().fill(Theme.cocoa.opacity(0.16))
                    .frame(width: 217, height: 25)
                    .offset(y: -9)
                VetPropPicture(prop: "seat", units: 320)
                    .frame(width: 280, height: 280)
                Ellipse().fill(Theme.cocoa.opacity(0.18))
                    .frame(width: 158, height: 20)
                    .offset(y: -116)
                VetPatientPicture(
                    animal: animal,
                    face: sick ? (visit.has(.cold) || visit.has(.tummy) ? .poorly : .sad) : .giggle,
                    stickers: clinic.stickers(animal)
                )
                .frame(width: 240, height: 264)
                .scaleEffect(x: 1, y: bob && !reduceMotion ? 1.025 : 1, anchor: .bottom)
                .offset(y: -110)
            }
            .frame(width: 250, height: 420)
            .padding(.top, Self.cueHeight)
            .overlay(alignment: .topTrailing) {
                if sick {
                    VetThought(icons: Array(visit.openAilments.prefix(3)).map(\.icon))
                        .offset(x: 10, y: 0)
                } else {
                    VetHappyBadge()
                        .overlay(alignment: .bottomTrailing) {
                            if clinic.healedCount(animal) > 0 {
                                ChromeIcon(name: "heart.fill", size: 28)
                                    .foregroundStyle(Theme.berry)
                                    .padding(5)
                                    .background(Circle().fill(Theme.cream))
                            }
                        }
                        .offset(x: 6, y: 4)
                }
            }
            .overlay(alignment: .bottom) {
                if let portrait = clinic.patientCard(animal) {
                    VetPatientCard(animal: animal, stickers: portrait)
                        .padding(.bottom, 14)
                }
            }
        }
        .buttonStyle(Squish())
        .accessibilityLabel(animal)
        .accessibilityValue(clinic.patientCard(animal) != nil ? "Care card collected" : "")
        .accessibilityHint("Opens this patient for a checkup.")
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(
                .easeInOut(duration: 1.2 + Double(index % 4) * 0.15)
                    .repeatForever(autoreverses: true)
                    .delay(Double(index % 5) * 0.2)
            ) {
                bob = true
            }
        }
    }
}

/// Collectible portrait stays the same on repeat appointments.
struct VetPatientCard: View {
    let animal: String
    let stickers: [VetSticker]

    var body: some View {
        VetPatientPicture(animal: animal, face: .giggle, stickers: stickers)
            .frame(width: 58, height: 62)
            .background(RoundedRectangle(cornerRadius: 9).fill(Theme.skyWash))
            .padding(5)
            .padding(.bottom, 8)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.cream))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.timber, lineWidth: 2))
            .overlay(alignment: .bottomTrailing) {
                ChromeIcon(name: "heart.fill", size: 24)
                    .foregroundStyle(Theme.berry)
                    .padding(3)
                    .background(Circle().fill(Theme.cream))
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// A cloud-shaped thought bubble with the patient's problems drawn inside.
private struct VetThought: View {
    let icons: [String]

    var body: some View {
        HStack(spacing: 2) {
            ForEach(Array(icons.enumerated()), id: \.offset) { _, p in
                VetPropPicture(prop: p).frame(width: 52, height: 52)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            ZStack(alignment: .bottomLeading) {
                Capsule()
                    .fill(Theme.cream)
                    .overlay(Capsule().stroke(Theme.blush, lineWidth: 3))
                    .paperLedge(Theme.ledge, depth: 3)
                Circle()
                    .fill(Theme.cream)
                    .overlay(Circle().stroke(Theme.blush, lineWidth: 2.5))
                    .frame(width: 18, height: 18)
                    .offset(x: 14, y: 16)
                Circle()
                    .fill(Theme.cream)
                    .overlay(Circle().stroke(Theme.blush, lineWidth: 2))
                    .frame(width: 10, height: 10)
                    .offset(x: 4, y: 30)
            }
        )
    }
}

/// Warm badge showing a healed patient is ready for happy checkups, treats, and bows.
private struct VetHappyBadge: View {
    var body: some View {
        HStack(spacing: 4) {
            ChromeIcon(name: "heart.fill", size: 22)
                .foregroundStyle(Theme.pink)
            ChromeIcon(name: "sparkles", size: 18)
                .foregroundStyle(Theme.lemon)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            Capsule()
                .fill(Theme.cream)
                .overlay(Capsule().stroke(Theme.mint, lineWidth: 3))
                .paperLedge(Theme.ledge, depth: 3)
        )
    }
}
