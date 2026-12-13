import SwiftUI

// MARK: - Waiting room: every patient on a cushion chair, with a thought bubble of what's wrong.

struct VetLobbyView: View {
    static let seatBottomPadding: CGFloat = 58

    @ObservedObject var clinic: VetClinic
    let onExit: () -> Void
    let onPick: (String) -> Void

    @State private var showBook = false

    var body: some View {
        ZStack {
            GameStage(background: {
                Canvas { ctx, size in VetDraw.room("lobby", size: size, in: ctx) }
            }) {
                ZStack {
                    VStack(spacing: 0) {
                        Spacer(minLength: 108)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(alignment: .bottom, spacing: 18) {
                                ForEach(Array(clinic.animals.enumerated()), id: \.element) { i, a in
                                    VetSeat(clinic: clinic, animal: a, index: i) {
                                        Sound.shared.play(.pop, volume: 0.7)
                                        VetSound.shared.play(.hop, volume: 0.6)
                                        Sound.shared.tap()
                                        onPick(a)
                                    }
                                }
                            }
                            .padding(.horizontal, 40)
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
                            VetSign()
                        },
                        trailing: {
                            EmptyView()
                        }
                    )

                    // Keep even the outer stars above the patients as the sticker flies home.
                    StickerToast(game: PetVetGame.id, target: GameChromeLayout.stickerTarget,
                                 center: CGPoint(x: 512, y: 206), arcHeight: 48)
                }
                .frame(width: GameChromeLayout.width, height: GameChromeLayout.height)
                .coinPurse(game: PetVetGame.id)
            }

            if showBook {
                StickerBookView(game: PetVetGame.id) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        showBook = false
                    }
                }
                .transition(.opacity)
                .zIndex(5)
            }
        }
        .ignoresSafeArea()
        .defersSystemGestures(on: .bottom)
    }
}

/// The clinic sign at the top: a heart with a cross.
private struct VetSign: View {
    @State private var beat = false

    var body: some View {
        ZStack {
            if PetVetFlat.isAvailable {
                Circle()
                    .fill(Theme.cream)
                    .frame(width: 72, height: 72)
                    .overlay(Circle().stroke(Theme.blush, lineWidth: 3))
                    .overlay {
                        Canvas { ctx, size in
                            let box = CGRect(origin: .zero, size: size).insetBy(dx: 6, dy: 6)
                            _ = PetVetFlat.drawClinicMark(in: box, ctx: ctx)
                        }
                    }
            } else {
                Circle()
                    .fill(Theme.cream)
                    .frame(width: 72, height: 72)
                    .overlay(Circle().stroke(Theme.blush, lineWidth: 4.5))
                    .paperLedge()
                ChromeIcon(name: "heart.fill", size: 40)
                    .foregroundStyle(Theme.pink)
                ChromeIcon(name: "cross.fill", size: 18)
                    .foregroundStyle(Theme.cream)
                    .offset(y: -1)
            }
        }
        .scaleEffect(beat ? 1.07 : 0.96)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.75).repeatForever(autoreverses: true)) {
                beat = true
            }
        }
    }
}

struct VetSeat: View {
    // Reserve the bubble and its dots above the highest eyes (the frog).
    static let cueHeight: CGFloat = 94

    @ObservedObject var clinic: VetClinic
    let animal: String
    let index: Int
    let tap: () -> Void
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
                .scaleEffect(x: 1, y: bob ? 1.025 : 1, anchor: .bottom)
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
                        .offset(x: 6, y: 4)
                }
            }
            .overlay(alignment: .bottom) {
                if clinic.healedCount(animal) > 0 {
                    HStack(spacing: 3) {
                        ForEach(0..<min(5, clinic.healedCount(animal)), id: \.self) { _ in
                            ChromeIcon(name: "heart.fill", size: 18)
                                .foregroundStyle(Theme.pink)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Theme.cream.opacity(0.95)))
                    .overlay(Capsule().stroke(Theme.blush, lineWidth: 2.5))
                    .padding(.bottom, 14)
                }
            }
        }
        .buttonStyle(Squish())
        .onAppear {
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
