import AVFoundation
import SwiftUI

// MARK: - Pet Vet (a game in the drawer)
//
// Cute animal patients wait in the waiting room with silly problems (mud, thorns, a scrape, a cold,
// a toothache, bugs, an itchy rash, a tummy ache, a sore foot, leaves in their fur). She picks one,
// then drags tools from the shelves onto them to heal them, and pampers them with treats, bows,
// sparkle spray and a tickle feather. Faces react to everything. All 16 patients and 20 tools are
// open from the start. No voice: sounds are tones made by tools/petvet/make_sounds.py.

enum PetVetGame {
    static let id = "petvet"
    static let healRewardCoins = 5

    static let entry = GameEntry(
        id: id,
        title: "Pet Vet",
        tint: Color(hex: 0x8EC7BA),
        icon: { AnyView(PetVetTileIcon()) },
        play: { exit in AnyView(PetVetView(exit: exit)) },
        stickers: PetVetFind.stickers
    )
}

private struct PetVetTileIcon: View {
    var body: some View {
        if let art = PetVetFlatArt.picker, let puppy = VetArt.shared.animals["puppy"] {
            ZStack {
                Canvas { ctx, size in
                    var g = ctx
                    VetDraw.fit(&g, box: CGRect(origin: .zero, size: VetArt.shared.patientSize), into: size)
                    PetVetFlat.drawPatient(puppy, face: .wow, in: g, overlay: { layer in
                        var patch = layer
                        patch.translateBy(x: 410, y: 205)
                        patch.rotate(by: .degrees(10))
                        patch.scaleBy(x: 0.9, y: 0.9)
                        PetVetFlat.drawProp("bandage", in: patch, art: art)
                        var bow = layer
                        bow.translateBy(x: 300, y: 150)
                        bow.scaleBy(x: 0.9, y: 0.9)
                        PetVetFlat.drawProp("bow0", in: bow, art: art)
                    }, art: art)
                }
                .padding(-8)
                Canvas { ctx, size in
                    var g = ctx
                    VetDraw.fit(&g, box: CGRect(x: 0, y: 0, width: 140, height: 140), into: size)
                    PetVetFlat.drawTool(.stethoscope, in: g, art: art)
                }
                .frame(width: 110, height: 110)
                .rotationEffect(.degrees(-14))
                .offset(x: 92, y: 84)
            }
        } else {
            ZStack {
                VetPatientPicture(animal: "puppy", face: .wow).padding(-8)
                VetToolPicture(tool: .stethoscope)
                    .frame(width: 110, height: 110)
                    .rotationEffect(.degrees(-14))
                    .offset(x: 92, y: 84)
            }
        }
    }
}

// MARK: - Sounds

enum VetSFX: String, CaseIterable {
    case scrub, splash, pluck, heartbeat, sneeze, nom, giggle, spray, sticker
    case zip, brr, beep, healed, hop, ouch, swish, bugjump
}

/// Pet Vet's own effects, from App/Resources/Games/PetVet. Shared effects still go through `Sound`.
final class VetSound {
    static let shared = VetSound()
    private let queue = DispatchQueue(label: "glimmie.petvet.sound", qos: .userInitiated)
    private let lock = NSLock()
    private var players: [VetSFX: [AVAudioPlayer]] = [:]
    private var last: [String: Date] = [:]
    private var pauseObserver: NSObjectProtocol?

    private init() {
        _ = Sound.shared // sets up the audio session
        pauseObserver = NotificationCenter.default.addObserver(
            forName: Sound.pauseLoopsNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.stopAll()
        }
    }

    static func url(for s: VetSFX) -> URL? {
        GameFiles.url(s.rawValue, "caf", game: "PetVet") ?? GameFiles.url(s.rawValue, "wav", game: "PetVet")
    }

    func play(_ s: VetSFX, volume: Float = 0.9, gap: Double = 0) {
        guard !Sound.isMuted else { return }
        queue.async {
            guard !Sound.isMuted else { return }
            if gap > 0 {
                let now = Date()
                self.lock.lock()
                let tooSoon = self.last[s.rawValue].map { now.timeIntervalSince($0) < gap } ?? false
                if !tooSoon { self.last[s.rawValue] = now }
                self.lock.unlock()
                if tooSoon { return }
            }
            let pool: [AVAudioPlayer]
            if let existing = self.players[s] {
                pool = existing
            } else if let url = Self.url(for: s) {
                let created: [AVAudioPlayer] = (0..<3).compactMap { _ in
                    let p = try? AVAudioPlayer(contentsOf: url)
                    p?.prepareToPlay()
                    return p
                }
                self.players[s] = created
                pool = created
            } else {
                self.players[s] = []
                return
            }
            guard !pool.isEmpty else { return }
            let p = pool.first(where: { !$0.isPlaying }) ?? pool[0]
            p.volume = volume
            p.currentTime = 0
            p.play()
        }
    }

    /// A shared effect, throttled.
    func play(_ s: SFX, volume: Float = 0.8, gap: Double) {
        guard !Sound.isMuted else { return }
        queue.async {
            guard !Sound.isMuted else { return }
            let now = Date()
            self.lock.lock()
            let tooSoon = self.last["shared." + s.rawValue].map { now.timeIntervalSince($0) < gap } ?? false
            if !tooSoon { self.last["shared." + s.rawValue] = now }
            self.lock.unlock()
            if tooSoon { return }
            Sound.shared.play(s, volume: volume)
        }
    }

    func stopAll() {
        queue.async {
            for pool in self.players.values {
                for p in pool where p.isPlaying { p.stop() }
            }
        }
    }
}

// MARK: - The clinic (saved state)

final class VetClinic: ObservableObject {
    @Published private(set) var save: VetClinicSave
    let animals: [String]
    private let persist: Bool

    init() {
        let art = VetArt.shared
        animals = art.order
        persist = true
        var s = GameStorage.load(VetClinicSave.self, game: PetVetGame.id, file: "clinic.json") ?? VetClinicSave()
        for a in art.order where s.visits[a] == nil { s.visits[a] = VetVisit.random(animal: a) }
        save = s
    }

    init(save: VetClinicSave, animals: [String] = VetArt.shared.order, persist: Bool = false) {
        self.save = save
        self.animals = animals
        self.persist = persist
    }

    func visit(_ animal: String) -> VetVisit { save.visits[animal] ?? VetVisit(animal: animal, spots: []) }
    func stickers(_ animal: String) -> [VetSticker] { save.stickers[animal] ?? [] }
    func healedCount(_ animal: String) -> Int { save.healed[animal] ?? 0 }
    var totalHealed: Int { save.healed.values.reduce(0, +) }

    func patientCard(_ animal: String) -> [VetSticker]? {
        if let portrait = save.patientCards?[animal] { return portrait }
        // Older clinics keep credit even if today's visit has no stickers.
        return healedCount(animal) > 0 ? [] : nil
    }

    var suggestedPatient: String? {
        let queue = waitingOrder()
        return queue.first { patientCard($0) == nil } ?? queue.first
    }

    /// Ensures a patient has an initialized visit without re-sickening an already-healed patient.
    func checkIn(_ animal: String) {
        if save.visits[animal] == nil || visit(animal).spots.isEmpty {
            save.visits[animal] = VetVisit.random(animal: animal)
            save.stickers[animal] = stickers(animal).filter { $0.prop.hasPrefix("bow") }
            store()
        }
    }

    /// Explicitly starts a fresh checkup with new ailments; keeps bows and removes old bandages/casts.
    @discardableResult
    func startNewVisit(for animal: String) -> VetVisit {
        let fresh = VetVisit.random(animal: animal)
        save.visits[animal] = fresh
        save.stickers[animal] = stickers(animal).filter { $0.prop.hasPrefix("bow") }
        store()
        return fresh
    }

    /// Keep unfinished visits intact. A completed patient goes to the back
    /// even after leaving the room, closing the game, or finishing a round.
    func waitingOrder(after current: String? = nil) -> [String] {
        guard !animals.isEmpty else { return [] }
        let cursor = current ?? save.lastPatient
        let start = cursor.flatMap { animals.firstIndex(of: $0) }.map { $0 + 1 } ?? 0
        let queue = Array(animals.dropFirst(start)) + Array(animals.prefix(start))
        return queue.filter { !visit($0).healed } + queue.filter { visit($0).healed }
    }

    func prepareWaitingRoom() {
        guard let first = waitingOrder().first, visit(first).healed else { return }
        startNewVisit(for: first)
    }

    func nextPatient(after current: String) -> String {
        waitingOrder(after: current).first { $0 != current } ?? current
    }

    func nextSickAnimal(after current: String) -> String {
        let next = nextPatient(after: current)
        if visit(next).healed { startNewVisit(for: next) }
        return next
    }

    func update(_ v: VetVisit) { save.visits[v.animal] = v }

    func setStickers(_ list: [VetSticker], for animal: String) {
        save.stickers[animal] = Array(list.suffix(12))
        store()
    }

    func recordHealed(_ animal: String) {
        markHealed(animal)
        store()
    }

    private func markHealed(_ animal: String) {
        var portraits = save.patientCards ?? [:]
        if portraits[animal] == nil {
            portraits[animal] = stickers(animal)
            save.patientCards = portraits
        }
        save.lastPatient = animal
        save.healed[animal, default: 0] += 1
    }

    @discardableResult
    func completeVisit(for animal: String, visit: VetVisit, coinOrigin: CGPoint = CGPoint(x: 512, y: 360)) -> Int {
        guard visit.animal == animal, !visit.spots.isEmpty, visit.healed,
              save.visits[animal]?.healed != true else { return 0 }
        update(visit)
        markHealed(animal)
        let finds = PetVetFind.visitUnlocks(
            for: visit,
            totalHealed: totalHealed,
            uniqueHealed: save.healed.count
        )
        let receipt = VetReward(id: UUID(), finds: finds.map(\.rawValue))
        save.pendingRewards = (save.pendingRewards ?? []) + [receipt]
        store(coinOrigin: coinOrigin)
        return save.pendingRewards?.contains(receipt) == true ? 0 : PetVetGame.healRewardCoins
    }

    func unlock(_ find: PetVetFind) {
        StickerBook.shared.find(game: PetVetGame.id, id: find.rawValue)
    }

    func store(coinOrigin: CGPoint = CGPoint(x: 512, y: 360)) {
        flush(write: { state in
            !self.persist || GameStorage.save(state, game: PetVetGame.id, file: "clinic.json")
        }, pay: { receipt in
            Coins.shared.earnOnce(PetVetGame.healRewardCoins, receipt: receipt.id,
                                  game: PetVetGame.id, from: coinOrigin)
        })
    }

    // Persist completion AND receipt before touching the purse. If interrupted
    // during cleanup the same receipt replays, never a second coin grant.
    func flush(write: (VetClinicSave) -> Bool, pay: (VetReward) -> Bool) {
        guard write(save) else { return }
        for receipt in save.pendingRewards ?? [] {
            guard pay(receipt) else { break }
            for key in receipt.finds {
                if let find = PetVetFind(rawValue: key) { unlock(find) }
            }
            var clean = save
            clean.pendingRewards?.removeAll { $0.id == receipt.id }
            if clean.pendingRewards?.isEmpty == true { clean.pendingRewards = nil }
            guard write(clean) else { break }
            save = clean
        }
    }
}

// MARK: - Root

struct PetVetView: View {
    let exit: () -> Void
    @StateObject private var clinic = VetClinic()
    @State private var patient: String? = PetVetView.launchPatient
    @Environment(\.scenePhase) private var phase

    var body: some View {
        GeometryReader { geo in
            let width = VetLayout.stageWidth(for: geo.size)
            ZStack {
                if let p = patient {
                    VetExamView(
                        clinic: clinic,
                        animal: p,
                        stageWidth: width,
                        onExit: exit,
                        onBack: { go(nil) },
                        onNextSick: { go(clinic.nextSickAnimal(after: p)) }
                    )
                    .id(p)
                    .transition(.identity)
                } else {
                    VetLobbyView(clinic: clinic, stageWidth: width, onExit: exit, onPick: { go($0) })
                        .transition(.identity)
                }
            }
        }
        .ignoresSafeArea()
        .background(Color(hex: 0xE7F7F1).ignoresSafeArea())
        .onAppear {
            _ = VetSound.shared
            clinic.store()
            if let p = patient { clinic.checkIn(p) }
        }
        .onChange(of: phase) { p in if p != .active { clinic.store() } }
    }

    private func go(_ p: String?) {
        if let p { clinic.checkIn(p) } else { clinic.store() }
        patient = p
    }

    /// `-vetPatient <animal>` opens that patient straight away (used for simulator screenshots).
    static var launchPatient: String? {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-vetPatient"), i + 1 < args.count else { return nil }
        return args[i + 1]
    }
}
