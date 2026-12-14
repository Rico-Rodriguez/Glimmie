import SwiftUI
import UIKit

@MainActor
struct PuffyPrincessStudio: View {
    let page: PuffyStickerPage
    let exit: () -> Void
    @StateObject private var store = PuffyPrincessStore()
    @State private var selected: UUID?
    @State private var scene: PuffyStickerPage?
    @State private var contact: Contact?
    @State private var replay: Contact?
    @State private var replayProgress: CGFloat = 0
    @State private var replayDetached = false
    @State private var replaySide: CGFloat = 0
    @State private var impact: UUID?
    @State private var impactKey = UUID()
    @State private var feedback = PuffyStickerFeedback()
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var phase

    private struct Contact {
        let token = UUID()
        let design: PuffyPrincessDesign
        let art: UIImage
        var grip: PuffyPrincessGrip
        var stock: Bool { design.placement == nil }
    }

    private var design: PuffyPrincessDesign? { selected.flatMap(store.design) }
    private var dressing: PuffyStickerPage { design?.studio ?? page }
    private var stock: PuffyPrincessDesign? {
        guard let design, design.placement == nil, !design.outfit.isEmpty else { return nil }
        return design
    }

    var body: some View {
        GeometryReader { geo in
            let layout = PuffyPrincessPlayLayout(size: geo.size)
            ZStack(alignment: .topLeading) {
                Color(hex: dressing.dock).ignoresSafeArea()
                plate(layout)
                if scene != nil {
                    playScene(layout)
                } else {
                    dress(layout)
                }
                commands(layout)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .onChange(of: geo.size) { _ in stopContact() }
        }
        .onAppear {
            PuffyStickerPlayer.shared.prepare()
            if selected == nil {
                if let draft = store.board.designs.last(where: { $0.studio == page && $0.placement == nil }) {
                    selected = draft.id
                } else if let existing = store.board.designs.last(where: { $0.studio == page && $0.placement != nil }) {
                    selected = existing.id
                    scene = existing.placement?.scene
                }
            }
        }
        .onChange(of: phase) { value in if value != .active { stopContact() } }
        .onDisappear { stopContact(); PuffyStickerPlayer.shared.stop() }
        .accessibilityIdentifier("puffy.princessStudio")
    }

    @ViewBuilder private func plate(_ layout: PuffyPrincessPlayLayout) -> some View {
        let theme = scene ?? dressing
        let file = scene == nil ? "dressing.png" : "stage.png"
        if let image = PuffyRasterArt.boardImage("stages/\(theme.rawValue)/\(file)") {
            Image(uiImage: image).resizable()
                .frame(width: layout.panel.width, height: layout.panel.height)
                .position(x: layout.panel.midX, y: layout.panel.midY)
                .accessibilityHidden(true)
                .allowsHitTesting(false)
        }
    }

    @ViewBuilder private func dress(_ layout: PuffyPrincessPlayLayout) -> some View {
        let artwork = layout.project(PuffyPrincessComposite.crop)
        if let image = PuffyPrincessComposite.image(studio: dressing, wearing: design?.outfit ?? []) {
            Image(uiImage: image).resizable()
                .frame(width: artwork.width, height: artwork.height)
                .scaleEffect(impact == selected && impact != nil && !reduced ? 0.986 : 1)
                .position(x: artwork.midX, y: artwork.midY)
                .accessibilityLabel("Princess wearing \(design?.outfit.count ?? 0) pieces")
                .allowsHitTesting(false)
        }
        wardrobe(layout)
    }

    private func wardrobe(_ layout: PuffyPrincessPlayLayout) -> some View {
        let columns = layout.wardrobeColumns
        let item = layout.wardrobeSide
        return LazyVGrid(columns: Array(repeating: GridItem(.fixed(item), spacing: 4), count: columns), spacing: 4) {
            ForEach(0..<12, id: \.self) { i in garment(i, side: item) }
        }
        .frame(width: layout.dock - 8)
        .position(x: layout.stockPoint.x, y: layout.size.height * 0.49)
    }

    private func garment(_ id: Int, side: CGFloat) -> some View {
        let key = dressing.keys.indices.contains(id) ? dressing.keys[id] : ""
        let worn = design?.outfit.contains(id) == true
        return Button {
            wear(id, remove: worn)
        } label: {
            PuffyFace(key: key, art: PuffyRasterArt.stickerImage(key)).equatable()
                .frame(width: side, height: side)
                .background(Theme.cream, in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(
                    worn ? Theme.ink : Theme.cream, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .disabled(key.isEmpty || store.status == .protected)
        .accessibilityLabel(dressing.sheet?.sticker(id)?.label ?? "Wardrobe piece")
        .accessibilityValue(worn ? "Wearing" : "Available")
        .accessibilityHint(worn ? "Take it off" : "Put it on the princess")
    }

    private func wear(_ id: Int, remove: Bool) {
        guard phase == .active, let draft = design?.id ?? store.create(studio: page) else { return }
        selected = draft
        let changed = remove ? store.remove(id, from: draft) : store.wear(id, on: draft)
        if changed { signal(remove ? .return : .press); press(draft) }
    }

    @ViewBuilder private func playScene(_ layout: PuffyPrincessPlayLayout) -> some View {
        let pieces = store.board.designs.filter { $0.placement?.scene == scene }
        RoundedRectangle(cornerRadius: 20)
            .fill(Theme.cream.opacity(0.74))
            .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Theme.ink.opacity(0.34), lineWidth: 2))
            .frame(width: layout.dock - 12, height: layout.stockTarget.height)
            .position(layout.stockPoint).accessibilityHidden(true)
        if let stock {
            token(stock, at: layout.stockPoint, side: layout.stockSide, layout: layout)
        } else {
            Image(systemName: "rectangle.portrait.on.rectangle.portrait")
                .font(.system(size: min(42, layout.dock * 0.25), weight: .bold))
                .foregroundStyle(Theme.ink)
                .position(layout.stockPoint)
                .accessibilityHidden(true)
        }
        ForEach(pieces) { piece in
            if let placement = piece.placement {
                token(piece, at: layout.point(x: placement.x, y: placement.y),
                      side: layout.seatedSide * CGFloat(placement.scale), layout: layout)
            }
        }
        PuffyTouchSurface(begin: { begin($0, layout: layout) }, update: { key, delta, _, _, end in
            move(key, delta: delta, ended: end, layout: layout)
        }, cancel: stopContact)
            .frame(width: layout.size.width, height: layout.size.height)
            .accessibilityHidden(true)
        if let hand = contact, hand.grip.moved { flying(hand, progress: hand.grip.progress) }
        if let ghost = replay {
            flying(ghost, progress: replayProgress, keepCurl: !replayDetached, side: replaySide)
        }
    }

    @ViewBuilder private func token(_ piece: PuffyPrincessDesign, at point: CGPoint, side: CGFloat,
                                    layout: PuffyPrincessPlayLayout) -> some View {
        if let art = PuffyPrincessComposite.image(studio: piece.studio, wearing: piece.outfit) {
            let active = contact?.design.id == piece.id && contact?.grip.moved == true
            let inFlight = replay?.design.id == piece.id
            PuffyFace(key: "whole-princess", art: art).equatable()
                .frame(width: side, height: side)
                .shadow(color: Theme.ink.opacity(0.26), radius: 3, y: 3)
                .scaleEffect(impact == piece.id && !reduced ? CGSize(width: 1.04, height: 0.94) : CGSize(width: 1, height: 1))
                .rotationEffect(.degrees(piece.placement?.rotation ?? 0))
                .opacity(active || inFlight ? 0 : 1)
                .position(point)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Your princess sticker, \(piece.outfit.count) outfit pieces")
                .accessibilityValue(piece.placement == nil ? "On the sheet" : "On the scene")
                .accessibilityAddTraits(.isButton)
                .accessibilityAction {
                    if piece.placement == nil { assisted(piece, art: art, layout: layout) }
                    else { selected = piece.id }
                }
                .accessibilityAction(named: Text(piece.placement == nil ? "Keep designing" : "Peel back to dressing room")) {
                    redesign(piece, layout: layout)
                }
        }
    }

    @ViewBuilder private func flying(_ hand: Contact, progress: CGFloat, keepCurl: Bool = false,
                                     side: CGFloat? = nil) -> some View {
        let edge = max(1, side ?? hand.grip.side)
        Group {
            if !reduced && (keepCurl || progress < 1) {
                PuffyRoll(key: "whole-princess", art: hand.art, progress: progress, axis: hand.grip.axis,
                          side: edge, pull: hand.grip.pull, grip: hand.grip.edgeGrip)
            } else {
                PuffyFace(key: "whole-princess", art: hand.art).equatable()
                    .frame(width: edge, height: edge)
            }
        }
        .shadow(color: Theme.ink.opacity(0.31), radius: 7, y: 7)
        .position(keepCurl || (!reduced && progress < 1) ? hand.grip.origin : hand.grip.point)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func round(_ symbol: String, _ name: String, side: CGFloat, _ run: @escaping () -> Void) -> some View {
        Button(action: run) {
            Image(systemName: symbol)
                .font(.system(size: side * 0.45, weight: .bold))
                .foregroundStyle(Theme.ink)
                .frame(width: side, height: side)
                .background(Theme.cream, in: Circle())
                .overlay(Circle().strokeBorder(Theme.ink, lineWidth: 2))
        }
        .buttonStyle(Squish())
        .accessibilityLabel(name)
    }

    private func commands(_ layout: PuffyPrincessPlayLayout) -> some View {
        let side = layout.tool
        return VStack(spacing: 4) {
            round("chevron.left", "Back to the sticker book", side: side) { stopContact(); exit() }
            if scene == nil {
                if let stock {
                    round("rectangle.landscape", "Make a princess sticker and open the scene", side: side) {
                        guard PuffyPrincessComposite.image(studio: stock.studio, wearing: stock.outfit) != nil else { return }
                        switchMode(to: stock.studio)
                    }
                    .accessibilityIdentifier("puffy.princess.makeSticker")
                }
                if design == nil, let saved = store.board.designs.last(where: { $0.studio == page && $0.placement != nil }) {
                    round("photo", "Open your saved princess scene", side: side) { switchMode(to: saved.placement?.scene) }
                }
            } else {
                round("tshirt.fill", "Dressing room", side: side) {
                    if let design { redesign(design, layout: layout) }
                    else { switchMode(to: nil) }
                }
                round("person.crop.circle.badge.plus", "Design another princess", side: side) {
                    if let id = store.create(studio: page) { selected = id; switchMode(to: nil) }
                }.disabled(!store.canCreate)
                round("moon.stars.fill", "Visit the other scene", side: side) {
                    switchMode(to: scene == .sunCourt ? .moonCourt : .sunCourt)
                }
            }
            if store.canUndo {
                round("arrow.uturn.backward", "Undo the last princess change", side: side) {
                    stopContact()
                    if store.undo(), design == nil { selected = nil }
                }
            }
            if store.status == .protected || store.status == .writeFailed {
                Image(systemName: "exclamationmark.circle")
                    .foregroundStyle(Theme.ink)
                    .accessibilityLabel("Your last saved princess is safe. This change couldn’t be saved.")
            }
            Spacer(minLength: 0)
        }
        .padding(.leading, 6)
        .padding(.top, 6)
        .disabled(contact != nil || replay != nil)
    }

    private func switchMode(to next: PuffyStickerPage?) {
        stopContact()
        scene = next
        Sound.shared.play(.flip, volume: 0.18)
    }

    private func begin(_ finger: CGPoint, layout: PuffyPrincessPlayLayout) -> UUID? {
        guard phase == .active, scene != nil, contact == nil, replay == nil, store.status != .protected else { return nil }
        let pieces = store.board.designs.filter { $0.placement?.scene == scene }.reversed()
        let candidates = Array(pieces) + (stock.map { [$0] } ?? [])
        for piece in candidates {
            let p = piece.placement.map { layout.point(x: $0.x, y: $0.y) } ?? layout.stockPoint
            let side = piece.placement.map { layout.seatedSide * CGFloat($0.scale) } ?? layout.stockSide
            guard abs(finger.x - p.x) <= side * 0.50, abs(finger.y - p.y) <= side * 0.50,
                  let art = PuffyPrincessComposite.image(studio: piece.studio, wearing: piece.outfit) else { continue }
            let hand = Contact(design: piece, art: art, grip: PuffyPrincessGrip(start: finger, origin: p, side: side))
            contact = hand
            feedback.begin(id: hand.token)
            return hand.token
        }
        return nil
    }

    private func move(_ key: UUID, delta: CGSize, ended: Bool, layout: PuffyPrincessPlayLayout) {
        guard var hand = contact, hand.token == key, phase == .active else { return }
        let previous = hand.grip.progress
        let finger = CGPoint(x: hand.grip.start.x + delta.width, y: hand.grip.start.y + delta.height)
        hand.grip.follow(finger)
        if !ended || previous > 0 {
            if previous == 0, hand.grip.progress > 0 { feedback.emit(.lift, for: key) }
            if previous < 1, hand.grip.progress >= 1 { feedback.emit(.stickyRelease, for: key) }
        }
        guard ended else { contact = hand; return }
        defer { feedback.end(id: key); contact = nil }
        let id = hand.design.id
        if !hand.grip.moved {
            if hand.stock { assisted(hand.design, art: hand.art, layout: layout) }
            else { selected = id }
            return
        }
        guard hand.grip.progress >= 1 else { return }
        if !hand.stock, layout.stockTarget.insetBy(dx: -10, dy: -8).contains(finger) {
            if previous == 0 && !reduced {
                redesign(hand.design, layout: layout)
            } else if store.takeBack(id) {
                feedback.emit(.return, for: key)
                selected = id
                scene = nil
            }
        } else if layout.panel.insetBy(dx: -14, dy: -10).contains(finger) {
            if previous == 0 && !reduced {
                let start = Contact(design: hand.design, art: hand.art,
                                    grip: PuffyPrincessGrip(start: hand.grip.start, origin: hand.grip.origin,
                                                            side: hand.grip.side, initialAxis: hand.grip.axis))
                animatePlacement(start, target: hand.grip.point, layout: layout)
            } else {
                place(id, at: hand.grip.point, layout: layout, token: key)
            }
        }
    }

    private func assisted(_ piece: PuffyPrincessDesign, art: UIImage, layout: PuffyPrincessPlayLayout) {
        guard phase == .active, replay == nil, store.design(piece.id)?.placement == nil else { return }
        let count = store.board.designs.filter { $0.placement?.scene == scene }.count
        let point = layout.point(x: [0.36, 0.65, 0.49, 0.78][count % 4], y: count.isMultiple(of: 2) ? 0.67 : 0.70)
        let grip = PuffyPrincessGrip(start: CGPoint(x: layout.stockPoint.x - layout.stockSide * 0.39,
                                                    y: layout.stockPoint.y),
                                     origin: layout.stockPoint, side: layout.stockSide, initialAxis: .pi)
        animatePlacement(Contact(design: piece, art: art, grip: grip), target: point, layout: layout)
    }

    private func animatePlacement(_ hand: Contact, target: CGPoint, layout: PuffyPrincessPlayLayout) {
        guard savePlacement(hand.design.id, at: target, layout: layout) else { return }
        if reduced { signal(.press); return }
        replay = hand
        replayProgress = 0
        replayDetached = false
        replaySide = hand.grip.side
        feedback.begin(id: hand.token)
        feedback.emit(.lift, for: hand.token)
        let timing = PuffyLanding(automatic: true, distance: 0, side: hand.grip.side, reduced: false)
        withAnimation(.linear(duration: timing.peelDuration)) { replayProgress = 1 }
        let p = layout.placement(for: target)
        let destination = layout.point(x: Double(p.x), y: Double(p.y))
        DispatchQueue.main.asyncAfter(deadline: .now() + timing.departure) {
            guard replay?.token == hand.token, phase == .active else { return }
            feedback.emit(.stickyRelease, for: hand.token, separateImpact: true)
            replayDetached = true
            var dragged = hand
            let offset = CGPoint(x: hand.grip.start.x - hand.grip.origin.x, y: hand.grip.start.y - hand.grip.origin.y)
            dragged.grip.follow(CGPoint(x: destination.x + offset.x, y: destination.y + offset.y))
            withAnimation(.easeOut(duration: timing.travelDuration)) {
                replay = dragged
                replaySide = layout.seatedSide * CGFloat(hand.design.placement?.scale ?? 1)
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + timing.impact) {
            guard replay?.token == hand.token, phase == .active else { return }
            replay = nil
            feedback.emit(.press, for: hand.token)
            feedback.end(id: hand.token)
            press(hand.design.id)
        }
    }

    private func savePlacement(_ id: UUID, at point: CGPoint, layout: PuffyPrincessPlayLayout) -> Bool {
        guard let scene else { return false }
        let location = layout.placement(for: point)
        let existing = store.design(id)?.placement
        guard store.move(id, to: scene, x: Double(location.x), y: Double(location.y),
                         scale: existing?.scale ?? 1, rotation: existing?.rotation ?? 0) else { return false }
        selected = id
        return true
    }

    private func place(_ id: UUID, at point: CGPoint, layout: PuffyPrincessPlayLayout, token: UUID) {
        if savePlacement(id, at: point, layout: layout) { feedback.emit(.press, for: token); press(id) }
    }

    private func redesign(_ piece: PuffyPrincessDesign, layout: PuffyPrincessPlayLayout) {
        guard phase == .active, replay == nil else { return }
        guard let placement = piece.placement else {
            selected = piece.id
            switchMode(to: nil)
            return
        }
        guard store.takeBack(piece.id) else { return }
        selected = piece.id
        guard !reduced, let art = PuffyPrincessComposite.image(studio: piece.studio, wearing: piece.outfit) else {
            signal(.return)
            scene = nil
            return
        }
        let origin = layout.point(x: placement.x, y: placement.y)
        let side = layout.seatedSide * CGFloat(placement.scale)
        let start = CGPoint(x: origin.x - side * 0.42, y: origin.y)
        let hand = Contact(design: piece, art: art, grip: PuffyPrincessGrip(start: start, origin: origin, side: side))
        replay = hand
        replayDetached = false
        replaySide = side
        replayProgress = 0
        feedback.begin(id: hand.token)
        feedback.emit(.lift, for: hand.token)
        let timing = PuffyLanding(automatic: true, distance: 0, side: side, reduced: false)
        withAnimation(.linear(duration: timing.peelDuration)) { replayProgress = 1 }
        DispatchQueue.main.asyncAfter(deadline: .now() + timing.departure) {
            guard replay?.token == hand.token, phase == .active else { return }
            feedback.emit(.stickyRelease, for: hand.token)
            feedback.emit(.return, for: hand.token)
            feedback.end(id: hand.token)
            replay = nil
            scene = nil
        }
    }

    private func signal(_ cue: PuffyStickerFeedback.Phase) {
        let id = UUID()
        feedback.begin(id: id); feedback.emit(cue, for: id); feedback.end(id: id)
    }

    private func press(_ id: UUID) {
        guard !reduced else { return }
        let key = UUID()
        impact = id
        impactKey = key
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
            guard impactKey == key else { return }
            withAnimation(.easeOut(duration: 0.22)) { impact = nil }
        }
    }

    private func stopContact() {
        if let contact { feedback.end(id: contact.token) }
        if let replay { feedback.end(id: replay.token) }
        if contact != nil || replay != nil { PuffyStickerPlayer.shared.fadeLift() }
        contact = nil
        replay = nil
        impactKey = UUID()
        impact = nil
    }
}
