import SwiftUI
import UIKit

@MainActor
struct PuffyPrincessStudio: View {
    let page: PuffyStickerPage
    let exit: () -> Void
    @StateObject private var store = PuffyPrincessStore()
    @State private var selected: UUID?
    @State private var scene: PuffyStickerPage?
    @State private var mannequin: PuffyStickerPage?
    @State private var wardrobePage = 0
    @State private var picker: Picker?
    @State private var pendingTransfer: UUID?
    @State private var contact: Contact?
    @State private var garmentContact: GarmentContact?
    @State private var garmentReplay: GarmentContact?
    @State private var garmentProgress: CGFloat = 0
    @State private var replay: Contact?
    @State private var replayProgress: CGFloat = 0
    @State private var replayDetached = false
    @State private var replaySide: CGFloat = 0
    @State private var impact: UUID?
    @State private var impactKey = UUID()
    @State private var squishing: UUID?
    @State private var sparklePoint: CGPoint?
    @State private var sparkleSide: CGFloat = 120
    @State private var sparkleKey = UUID()
    @State private var feedback = PuffyStickerFeedback()
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var phase

    private struct Contact {
        let token = UUID()
        let design: PuffyPrincessDesign
        let art: UIImage
        let stock: Bool
        var grip: PuffyPrincessGrip
        var velocity: CGSize = .zero
        var prevDelta: CGSize = .zero
        var prevTime: TimeInterval = ProcessInfo.processInfo.systemUptime
        var detachTime: TimeInterval?
    }

    private struct GarmentContact {
        let token = UUID()
        let id: Int
        let draft: UUID?
        let studio: PuffyStickerPage
        let fromBody: Bool
        let key: String
        let art: UIImage
        var grip: PuffyPrincessGrip
    }

    private enum Picker: Equatable { case scenes, mannequins, move(UUID) }
    private var design: PuffyPrincessDesign? { selected.flatMap(store.design) }
    private var dressing: PuffyStickerPage { design?.studio ?? mannequin ?? page }
    private var stock: PuffyPrincessDesign? {
        if let pendingTransfer, let token = store.design(pendingTransfer),
           token.placement?.scene != scene { return token }
        guard let design, design.placement == nil, !design.outfit.isEmpty else { return nil }
        return design
    }

    private var sheetPalette: (top: Color, bottom: Color, edge: Color) {
        switch dressing {
        case .moonCourt:
            return (Color(hex: 0x6B3FA8), Color(hex: 0x4E2B85), Color(hex: 0xFFD96B))
        case .roseCourt:
            return (Color(hex: 0xD83E92), Color(hex: 0xA82674), Color(hex: 0xFFD96B))
        default:
            return (Color(hex: 0xDF488E), Color(hex: 0xB42B71), Color(hex: 0xFFD96B))
        }
    }

    var body: some View {
        GeometryReader { geo in
            let safe = geo.safeAreaInsets
            let layout = PuffyPrincessPlayLayout(
                size: geo.size,
                left: safe.leading, right: safe.trailing,
                top: safe.top, bottom: safe.bottom,
                hasStock: stock != nil
            )
            workspace(layout)
                .allowsHitTesting(picker == nil)
                .accessibilityHidden(picker != nil)
                .overlay { if let picker { selection(picker, layout: layout) } }
                .frame(width: geo.size.width, height: geo.size.height)
                .onChange(of: geo.size) { _ in stopContact() }
        }
        .onAppear {
            PuffyStickerPlayer.shared.prepare()
            // The portrait always opens dress mode. A saved placed princess
            // stays reachable from the photo command, never as the entry.
            if selected == nil {
                selected = store.board.designs.last(where: { $0.studio == page && $0.placement == nil })?.id
            }
        }
        .onChange(of: phase) { value in if value != .active { stopContact() } }
        .onDisappear { stopContact(); PuffyStickerPlayer.shared.stop() }
        .accessibilityIdentifier("puffy.princessStudio")
    }

    private func workspace(_ layout: PuffyPrincessPlayLayout) -> some View {
        ZStack(alignment: .topLeading) {
            sheetPalette.bottom.ignoresSafeArea()
            plate(layout)
            if scene != nil { playScene(layout) } else { dress(layout) }
            if let sparklePoint, !reduced {
                PuffyGlints(side: sparkleSide)
                    .id(sparkleKey)
                    .position(sparklePoint)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            commands(layout)
        }
    }

    private func artPath(_ value: PuffyStickerPage, mannequin: Bool) -> String? {
        if mannequin { return "stages/\(value.rawValue)/dressing.png" }
        if value == .sunCourt || value == .moonCourt { return "stages/\(value.rawValue)/stage.png" }
        return value.sheet?.board.scene
    }

    @ViewBuilder private func plate(_ layout: PuffyPrincessPlayLayout) -> some View {
        let theme = scene ?? dressing
        if let path = artPath(theme, mannequin: scene == nil), let image = PuffyRasterArt.boardImage(path) {
            if scene == nil {
                // Full-height zero-letterbox royal dressing chamber clipped cleanly to the play column.
                let clip = layout.dressingRegion
                ZStack(alignment: .topLeading) {
                    Image(uiImage: image).resizable()
                        .frame(width: layout.panel.width, height: layout.panel.height)
                        .position(x: layout.panel.midX - clip.minX, y: layout.panel.midY - clip.minY)
                }
                .frame(width: clip.width, height: clip.height, alignment: .topLeading)
                .clipped()
                .position(x: clip.midX, y: clip.midY)
                .accessibilityHidden(true)
                .allowsHitTesting(false)
            } else {
                let frame = layout.stageBackdrop
                Image(uiImage: image).resizable()
                    .frame(width: frame.width, height: frame.height)
                    .position(x: frame.midX, y: frame.midY)
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
            }
        }
    }

    /// Glossy laminated vinyl sticker-book backing card with diagonal studio sheen & spiral spine.
    private func glossyStickerBacking(in rect: CGRect, rightBleed: CGFloat, verticalBleed: CGFloat) -> some View {
        let colors = sheetPalette
        return ZStack(alignment: .leading) {
            LinearGradient(colors: [colors.top, colors.bottom], startPoint: .topLeading, endPoint: .bottomTrailing)
            // Subtle glossy laminate studio shine sweeping diagonally across the sticker sheet
            LinearGradient(
                stops: [
                    .init(color: .white.opacity(0.28), location: 0.0),
                    .init(color: .white.opacity(0.08), location: 0.24),
                    .init(color: .clear, location: 0.44),
                    .init(color: .white.opacity(0.18), location: 0.62),
                    .init(color: .clear, location: 0.78)
                ],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            // Crisp white vinyl sheet seam & subtle storybook spiral rings on the left spine
            Rectangle().fill(Color.white.opacity(0.94)).frame(width: 4)
            VStack(spacing: max(18, rect.height / 16)) {
                ForEach(0..<12, id: \.self) { _ in
                    Capsule()
                        .fill(Color.white)
                        .overlay(Capsule().strokeBorder(colors.bottom.opacity(0.65), lineWidth: 1.5))
                        .frame(width: 14, height: 6)
                        .offset(x: -5)
                }
            }
        }
        .frame(width: rect.width + rightBleed, height: rect.height + verticalBleed * 2)
        .position(x: rect.minX + (rect.width + rightBleed) / 2, y: rect.midY)
        .shadow(color: Color.black.opacity(0.24), radius: 8, x: -3, y: 0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    @ViewBuilder private func dress(_ layout: PuffyPrincessPlayLayout) -> some View {
        let artwork = layout.project(PuffyPrincessComposite.crop)
        if let image = PuffyPrincessComposite.image(studio: dressing, wearing: visibleOutfit, dieCut: false) {
            Image(uiImage: image).resizable()
                .frame(width: artwork.width, height: artwork.height)
                .scaleEffect(impact == selected && impact != nil && !reduced ? CGSize(width: 1.07, height: 0.92) : CGSize(width: 1, height: 1))
                .shadow(color: Color.black.opacity(0.22), radius: 6, y: 6)
                .position(x: artwork.midX, y: artwork.midY)
                .accessibilityLabel("Princess wearing \(design?.outfit.count ?? 0) pieces")
                .allowsHitTesting(false)
        }
        glossyStickerBacking(in: layout.wardrobeSheetRect, rightBleed: layout.right, verticalBleed: max(layout.top, layout.bottom))
        wardrobe(layout)
        PuffyTouchSurface(begin: { beginGarment($0, layout: layout) }, update: { key, delta, _, _, end in
            moveGarment(key, delta: delta, ended: end, layout: layout)
        }, cancel: stopContact)
            .frame(width: layout.size.width, height: layout.size.height)
            .accessibilityHidden(true)
        if let hand = garmentContact, hand.grip.moved {
            if !hand.fromBody, let pose = garmentPose(hand.id, studio: hand.studio, layout: layout) {
                let nearTarget = hypot(hand.grip.point.x - pose.point.x, hand.grip.point.y - pose.point.y) <= pose.side * 0.45
                Circle()
                    .fill((nearTarget ? Theme.lemon : Color.white).opacity(nearTarget ? 0.28 : 0.14))
                    .overlay(Circle().strokeBorder(nearTarget ? Theme.lemon : Color.white.opacity(0.92),
                                                   style: StrokeStyle(lineWidth: nearTarget ? 4 : 3, dash: [7, 6])))
                    .frame(width: pose.side * (nearTarget ? 0.78 : 0.70), height: pose.side * (nearTarget ? 0.78 : 0.70))
                    .position(pose.point)
                    .animation(reduced ? nil : .easeOut(duration: 0.14), value: nearTarget)
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
            }
            flyingGarment(hand, progress: hand.grip.progress)
        }
        if let ghost = garmentReplay { flyingGarment(ghost, progress: garmentProgress, keepCurl: true) }
    }

    private var visibleOutfit: [Int] {
        var outfit = design?.outfit ?? []
        if let contact = garmentContact, contact.fromBody, contact.grip.moved {
            outfit.removeAll { $0 == contact.id }
        }
        if let replay = garmentReplay {
            outfit.removeAll { $0 == replay.id }
        }
        return outfit
    }

    private func wardrobe(_ layout: PuffyPrincessPlayLayout) -> some View {
        ForEach(layout.wardrobeIDs(page: wardrobePage), id: \.self) { id in
            if let point = layout.wardrobeSlot(id, page: wardrobePage) {
                garment(id, side: layout.wardrobeSide).position(point)
            }
        }
    }

    /// Dense IRL glossy vinyl sticker sitting directly on the saturated backing sheet (no tiny cream boxes!).
    private func garment(_ id: Int, side: CGFloat) -> some View {
        let key = PuffyPrincessComposite.garmentKey(studio: dressing, id: id) ?? ""
        let art = key.isEmpty ? nil : PuffyRasterArt.stickerImage(key)
        let worn = design?.outfit.contains(id) == true
        let lifted = garmentContact?.id == id && garmentContact?.fromBody == false
            && garmentContact?.grip.moved == true
        let peeledOff = worn || lifted || garmentReplay?.id == id
        return Button {
            wear(id, remove: worn)
        } label: {
            ZStack {
                if peeledOff {
                    // Recessed die-cut outline left behind on the glossy vinyl sheet when worn/lifted
                    PuffyFace(key: key, silhouette: true, art: art).equatable()
                        .frame(width: side * 0.96, height: side * 0.96)
                        .opacity(0.42)
                } else {
                    PuffyFace(key: key, silhouette: false, art: art).equatable()
                        .frame(width: side * 0.98, height: side * 0.98)
                        .shadow(color: Color.black.opacity(0.32), radius: 3, x: 1, y: 4)
                }
            }
            .frame(width: side, height: side)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(art == nil || store.status == .protected)
        .accessibilityLabel(PuffyPrincessComposite.garmentLabel(studio: dressing, id: id) ?? "Wardrobe piece")
        .accessibilityValue(worn ? "Wearing" : "Available")
        .accessibilityHint(worn ? "Take it off" : "Put it on the princess")
    }

    private func wear(_ id: Int, remove: Bool) {
        guard garmentContact == nil, garmentReplay == nil else { return }
        if let draft = commitGarment(id, remove: remove) {
            signal(remove ? .return : .press)
            press(draft)
        }
    }

    private func commitGarment(_ id: Int, remove: Bool) -> UUID? {
        guard phase == .active, scene == nil else { return nil }
        if remove {
            guard let draft = design?.id, store.remove(id, from: draft) else { return nil }
            return draft
        }
        guard PuffyPrincessComposite.garmentKey(studio: dressing, id: id) != nil,
              let draft = design?.id ?? store.create(studio: dressing),
              store.wear(id, on: draft) else { return nil }
        selected = draft
        return draft
    }

    private func garmentPose(_ id: Int, studio: PuffyStickerPage,
                             layout: PuffyPrincessPlayLayout) -> (point: CGPoint, side: CGFloat)? {
        guard let anchor = PuffyPrincessComposite.anchor(studio: studio, id: id) else { return nil }
        return (CGPoint(x: layout.panel.minX + layout.panel.width * CGFloat(anchor.x),
                        y: layout.panel.minY + layout.panel.height * CGFloat(anchor.y)),
                layout.panel.height * CGFloat(anchor.side))
    }

    private func beginGarment(_ finger: CGPoint, layout: PuffyPrincessPlayLayout) -> UUID? {
        guard scene == nil, phase == .active, picker == nil,
              garmentContact == nil, garmentReplay == nil, store.status != .protected else { return nil }
        for id in layout.wardrobeIDs(page: wardrobePage) {
            guard let p = layout.wardrobeSlot(id, page: wardrobePage) else { continue }
            let hit = layout.wardrobeSide / 2 + 2
            if abs(finger.x - p.x) <= hit && abs(finger.y - p.y) <= hit {
                return holdGarment(id, at: p, side: layout.wardrobeSide, fromBody: false, finger: finger)
            }
        }
        guard layout.dressingRegion.contains(finger) else { return nil }
        var nearest: (id: Int, point: CGPoint, side: CGFloat, distance: CGFloat)?
        for id in (design?.outfit ?? []).reversed() {
            guard let p = garmentPose(id, studio: dressing, layout: layout) else { continue }
            let dx = abs(finger.x - p.point.x), dy = abs(finger.y - p.point.y)
            let tolerance = max(24, p.side * 0.38)
            let distance = hypot(dx, dy)
            if dx <= tolerance && dy <= tolerance && distance < (nearest?.distance ?? .infinity) {
                nearest = (id, p.point, p.side, distance)
            }
        }
        guard let nearest else { return nil }
        return holdGarment(nearest.id, at: nearest.point, side: nearest.side, fromBody: true, finger: finger)
    }

    private func holdGarment(_ id: Int, at origin: CGPoint, side: CGFloat,
                             fromBody: Bool, finger: CGPoint) -> UUID? {
        guard let key = PuffyPrincessComposite.garmentKey(studio: dressing, id: id),
              let image = PuffyRasterArt.stickerImage(key) else { return nil }
        let hand = GarmentContact(id: id, draft: selected, studio: dressing, fromBody: fromBody, key: key, art: image,
                                  grip: PuffyPrincessGrip(start: finger, origin: origin, side: side))
        garmentContact = hand
        feedback.begin(id: hand.token)
        return hand.token
    }

    private func moveGarment(_ key: UUID, delta: CGSize, ended: Bool, layout: PuffyPrincessPlayLayout) {
        guard var hand = garmentContact, hand.token == key, hand.draft == selected,
              hand.studio == dressing, phase == .active, scene == nil, picker == nil else { return }
        let previous = hand.grip.progress
        let finger = CGPoint(x: hand.grip.start.x + delta.width, y: hand.grip.start.y + delta.height)
        hand.grip.follow(finger)
        if !ended || previous > 0 {
            if previous == 0, hand.grip.progress > 0 { feedback.emit(.lift, for: key) }
            if previous < 1, hand.grip.progress >= 1 {
                feedback.emit(.stickyRelease, for: key, separateImpact: true)
            }
        }
        guard ended else { garmentContact = hand; return }
        defer { feedback.end(id: key); garmentContact = nil }
        finishGarment(hand, finger: finger, previous: previous, layout: layout)
    }

    private func finishGarment(_ hand: GarmentContact, finger: CGPoint, previous: CGFloat,
                               layout: PuffyPrincessPlayLayout) {
        let intent = PuffyPrincessGarmentDrop.intent(id: hand.id, fromBody: hand.fromBody,
                                                     grip: hand.grip, finger: finger, layout: layout)
        guard intent != .cancel else { return }
        let alreadyWorn = design?.outfit.contains(hand.id) == true
        if intent == .seat && alreadyWorn { return }
        let remove = intent == .restock || (intent == .tap && alreadyWorn)
        guard let draft = commitGarment(hand.id, remove: remove) else { return }
        if remove { wardrobePage = layout.page(forGarment: hand.id) }
        let cue: PuffyStickerFeedback.Phase = remove ? .return : .press
        if intent != .tap, previous == 0, !reduced {
            replayGarment(hand, cue: cue, draft: draft)
        } else {
            feedback.emit(cue, for: hand.token)
            press(draft)
            if !remove, let pose = garmentPose(hand.id, studio: hand.studio, layout: layout) {
                burstSparkles(at: pose.point, side: pose.side * 0.72)
            }
        }
    }

    private func replayGarment(_ hand: GarmentContact, cue: PuffyStickerFeedback.Phase, draft: UUID) {
        let ghost = GarmentContact(id: hand.id, draft: draft, studio: hand.studio, fromBody: hand.fromBody,
                                   key: hand.key, art: hand.art, grip: hand.grip)
        garmentReplay = ghost
        garmentProgress = 0
        feedback.begin(id: ghost.token)
        feedback.emit(.lift, for: ghost.token)
        let timing = PuffyLanding(automatic: true, distance: 0, side: hand.grip.side, reduced: false)
        withAnimation(.linear(duration: timing.peelDuration)) { garmentProgress = 1 }
        DispatchQueue.main.asyncAfter(deadline: .now() + timing.departure) {
            guard garmentReplay?.token == ghost.token, scene == nil, phase == .active, selected == draft else { return }
            garmentReplay = nil
            feedback.emit(.stickyRelease, for: ghost.token, separateImpact: true)
            feedback.emit(cue, for: ghost.token)
            feedback.end(id: ghost.token)
            press(draft)
        }
    }

    @ViewBuilder private func flyingGarment(_ hand: GarmentContact, progress: CGFloat, keepCurl: Bool = false) -> some View {
        let side = hand.grip.side
        let curling = !reduced && (keepCurl || progress < 1)
        let motion = PuffyStickerMotion(progress: progress, reduceMotion: reduced)
        let stretch = PuffyPeelProfile.stretchScale(motion: motion)
        let pull = CGSize(width: hand.grip.point.x - hand.grip.start.x, height: hand.grip.point.y - hand.grip.start.y)
        let strands = curling ? PuffyPeelProfile.stickyStrands(
            motion: motion, center: hand.grip.point, side: side, scale: 1, axis: hand.grip.axis, pull: pull
        ) : []
        let sh = PuffyPeelProfile.dynamicShadow(rise: curling ? 6 : 14, side: side, pressing: false)
        ZStack {
            if !strands.isEmpty { PuffyStickyStrandsView(strands: strands) }
            Group {
                if curling {
                    PuffyRoll(key: hand.key, art: hand.art, progress: progress, axis: hand.grip.axis,
                              side: side, pull: hand.grip.pull, grip: hand.grip.edgeGrip)
                        .rotationEffect(.radians(-hand.grip.axis))
                        .scaleEffect(x: stretch.width, y: stretch.height)
                        .rotationEffect(.radians(hand.grip.axis))
                } else {
                    PuffyFace(key: hand.key, art: hand.art).equatable().frame(width: side, height: side)
                }
            }
            .shadow(color: Theme.ink.opacity(sh.opacity), radius: sh.radius, x: sh.dx, y: sh.dy)
            .position(hand.grip.point)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    @ViewBuilder private func playScene(_ layout: PuffyPrincessPlayLayout) -> some View {
        let pieces = store.board.designs.filter { $0.placement?.scene == scene }
        // Glossy peel-off backing sheet ONLY when a newly dressed princess is ready to peel onto the board!
        // Once placed, it tucks away cleanly for a 100% panoramic full-viewport scene spread.
        if let stock {
            let peelRect = CGRect(x: layout.size.width - layout.peelDockWidth, y: 0,
                                  width: layout.peelDockWidth, height: layout.size.height)
            glossyStickerBacking(in: peelRect, rightBleed: layout.right, verticalBleed: max(layout.top, layout.bottom))
            if let art = PuffyPrincessComposite.image(studio: stock.studio, wearing: stock.outfit) {
                // Recessed silhouette directly on the glossy peel card so the princess lifts off her real die-cut slot
                PuffyFace(key: "whole-princess", silhouette: true, art: art).equatable()
                    .frame(width: layout.stockSide, height: layout.stockSide)
                    .opacity(0.40)
                    .position(layout.stockPoint)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            token(stock, at: layout.stockPoint, side: layout.stockSide, inDock: true, layout: layout)
        }
        ForEach(pieces) { piece in
            if let placement = piece.placement {
                token(piece, at: layout.stageCenter(x: placement.x, y: placement.y, scale: placement.scale),
                      side: layout.seatedSide * CGFloat(placement.scale), inDock: false, layout: layout)
            }
        }
        PuffyTouchSurface(begin: { begin($0, layout: layout) }, update: { key, delta, _, _, end in
            move(key, delta: delta, ended: end, layout: layout)
        }, cancel: stopContact)
            .frame(width: layout.size.width, height: layout.size.height)
            .accessibilityHidden(true)
        if let hand = contact, hand.grip.moved { flying(hand, progress: hand.grip.progress, layout: layout) }
        if let ghost = replay {
            flying(ghost, progress: replayProgress, keepCurl: !replayDetached, side: replaySide, layout: layout)
        }
    }

    @ViewBuilder private func token(_ piece: PuffyPrincessDesign, at point: CGPoint, side: CGFloat, inDock: Bool,
                                    layout: PuffyPrincessPlayLayout) -> some View {
        if let art = PuffyPrincessComposite.image(studio: piece.studio, wearing: piece.outfit) {
            let active = contact?.design.id == piece.id && contact?.grip.moved == true
            let inFlight = replay?.design.id == piece.id
            let isSquashed = (impact == piece.id || squishing == piece.id) && !reduced
            let sh = PuffyPeelProfile.dynamicShadow(rise: inDock ? 2 : 0, side: side, pressing: isSquashed)
            PuffyFace(key: "whole-princess", art: art, pressCompression: isSquashed ? 1 : 0).equatable()
                .frame(width: side, height: side)
                .shadow(color: Theme.ink.opacity(sh.opacity), radius: sh.radius, x: sh.dx, y: sh.dy)
                .overlay {
                    if !inDock, selected == piece.id, contact == nil, !inFlight {
                        Capsule().fill(Color.white.opacity(0.86))
                            .overlay(Capsule().strokeBorder(Theme.ink.opacity(0.60), lineWidth: 1.5))
                            .frame(width: side * 0.28, height: 5)
                            .offset(y: side * 0.46)
                    }
                }
                .scaleEffect(isSquashed ? CGSize(width: 1.13, height: 0.85) : CGSize(width: 1, height: 1))
                .rotationEffect(.degrees(piece.placement?.rotation ?? 0))
                .opacity(active || inFlight ? 0 : 1)
                .position(point)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Your princess sticker, \(piece.outfit.count) outfit pieces")
                .accessibilityValue(inDock ? "On the sheet" : "On the scene")
                .accessibilityAddTraits(.isButton)
                .accessibilityAddTraits(!inDock && selected == piece.id ? .isSelected : [])
                .accessibilityAction {
                    if inDock { assisted(piece, art: art, layout: layout) }
                    else { selectPlaced(piece.id) }
                }
                .accessibilityAction(named: Text(inDock && pendingTransfer == piece.id ? "Keep on the original scene"
                                                  : inDock ? "Keep designing" : "Peel back to dressing room")) {
                    if inDock && pendingTransfer == piece.id { cancelTransfer() }
                    else { redesign(piece, layout: layout) }
                }
                .accessibilityAction(named: Text(inDock ? "Place on this scene" : "Choose another scene for this sticker")) {
                    if inDock { assisted(piece, art: art, layout: layout) }
                    else { openPicker(.move(piece.id)) }
                }
        }
    }

    @ViewBuilder private func flying(_ hand: Contact, progress: CGFloat, keepCurl: Bool = false,
                                     side: CGFloat? = nil, layout: PuffyPrincessPlayLayout) -> some View {
        let clamped = max(0, min(1, progress))
        let dynamicSide = hand.stock ? hand.grip.side + (layout.seatedSide - hand.grip.side) * clamped : hand.grip.side
        let edge = max(1, side ?? dynamicSide)
        let curling = !reduced && (keepCurl || progress < 1)
        let motion = PuffyStickerMotion(progress: progress, reduceMotion: reduced)
        let pos = hand.grip.point
        let pull = CGSize(width: pos.x - hand.grip.start.x, height: pos.y - hand.grip.start.y)
        let strands = curling ? PuffyPeelProfile.stickyStrands(
            motion: motion, center: pos, side: edge, scale: 1, axis: hand.grip.axis, pull: pull
        ) : []
        let stretch = PuffyPeelProfile.stretchScale(motion: motion)
        let sinceDetach = hand.detachTime.map { max(0, ProcessInfo.processInfo.systemUptime - $0) } ?? 0
        let carry = PuffyCarryDynamics.evaluate(
            peel: clamped, velocity: hand.velocity, secondsSinceDetach: sinceDetach, reduceMotion: reduced
        )
        let sh = PuffyPeelProfile.dynamicShadow(
            rise: curling ? min(14, clamped * 12) : carry.altitude,
            side: edge, pressing: false
        )
        ZStack {
            // 5 glistening hourglass-tapered adhesive strands anchoring the trailing edge
            if !strands.isEmpty { PuffyStickyStrandsView(strands: strands) }
            Group {
                if curling {
                    PuffyRoll(key: "whole-princess", art: hand.art, progress: progress, axis: hand.grip.axis,
                              side: edge, pull: hand.grip.pull, grip: hand.grip.edgeGrip)
                        .rotationEffect(.radians(-hand.grip.axis))
                        .scaleEffect(x: stretch.width, y: stretch.height)
                        .rotationEffect(.radians(hand.grip.axis))
                } else {
                    PuffyFace(key: "whole-princess", art: hand.art, glossShift: carry.glossShift).equatable()
                        .frame(width: edge, height: edge)
                        .scaleEffect(x: carry.recoilScale.width, y: carry.recoilScale.height)
                }
            }
            .rotationEffect(.degrees(carry.tiltDegrees))
            .shadow(color: Theme.ink.opacity(sh.opacity), radius: sh.radius, x: sh.dx, y: sh.dy)
            .position(x: pos.x, y: pos.y - (curling ? 0 : carry.altitude * 0.35))
        }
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
                .shadow(color: Theme.ink.opacity(0.18), radius: 0, y: 2)
        }
        .buttonStyle(Squish())
        .accessibilityLabel(name)
    }

    private func selection(_ picker: Picker, layout: PuffyPrincessPlayLayout) -> some View {
        let mannequinPicker = picker == .mannequins
        let values = mannequinPicker ? PuffyPrincessDesign.studioChoices : PuffyPrincessPlacement.sceneChoices
        let columns = values.count > 4 ? 3 : 2
        let rows = (values.count + columns - 1) / columns
        let width = max(1, min((layout.size.width - layout.rail - 28 - CGFloat(columns - 1) * 10) / CGFloat(columns),
                               (layout.size.height - 32 - CGFloat(rows - 1) * 10) / (CGFloat(rows) * 0.75)))
        return ZStack(alignment: .topLeading) {
            LinearGradient(colors: [sheetPalette.top, sheetPalette.bottom], startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(width), spacing: 10), count: columns), spacing: 10) {
                ForEach(values) { value in
                    choiceTile(value, width: width, mannequin: mannequinPicker) {
                        pick(value, in: picker)
                    }
                }
            }
            .frame(width: CGFloat(columns) * width + CGFloat(columns - 1) * 10)
            .position(x: (layout.size.width + layout.rail) / 2, y: layout.size.height / 2)
            round("xmark", mannequinPicker ? "Close mannequins" : "Close scenes", side: layout.tool) {
                self.picker = nil
            }
            .padding(6)
        }
        .frame(width: layout.size.width, height: layout.size.height)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { self.picker = nil }
        .accessibilityIdentifier(mannequinPicker ? "puffy.princess.mannequins" : "puffy.princess.sceneChooser")
    }

    private func choiceTile(_ value: PuffyStickerPage, width: CGFloat, mannequin: Bool,
                            action: @escaping () -> Void) -> some View {
        let path = artPath(value, mannequin: mannequin)
        let image = path.flatMap { PuffyRasterArt.boardImage($0, thumbnail: true) }
        let id = value == .princess ? "Princess castle"
            : value.rawValue.replacingOccurrences(of: "-", with: " ")
        return Button(action: action) {
            ZStack {
                if let image { Image(uiImage: image).resizable() }
                if mannequin, let base = PuffyPrincessComposite.image(studio: value, wearing: [], dieCut: false) {
                    let crop = PuffyPrincessComposite.crop
                    Image(uiImage: base).resizable()
                        .frame(width: width * crop.width / 1200, height: width * crop.height / 1200)
                        .position(x: width * crop.midX / 1200, y: width * crop.midY / 1200)
                }
            }
            .frame(width: width, height: width * 0.75)
            .background(Theme.cream)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.white, lineWidth: 3))
            .shadow(color: Color.black.opacity(0.26), radius: 5, y: 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(Squish())
        .disabled(image == nil)
        .accessibilityLabel(id.capitalized + (mannequin ? " mannequin" : " scene"))
        .accessibilityIdentifier("puffy.princess.choice.\(value.rawValue)")
    }

    private func openPicker(_ next: Picker) {
        guard contact == nil, replay == nil, garmentContact == nil, garmentReplay == nil,
              phase == .active else { return }
        picker = next
        PuffyStickerPlayer.shared.playSheetFlip()
    }

    private func pick(_ value: PuffyStickerPage, in choice: Picker) {
        guard picker == choice, phase == .active else { return }
        picker = nil
        pendingTransfer = nil
        switch choice {
        case .mannequins:
            mannequin = value
            wardrobePage = 0
            selected = store.board.designs.last(where: { $0.studio == value && $0.placement == nil })?.id
            switchMode(to: nil)
        case .scenes:
            switchMode(to: value)
        case .move(let id):
            guard let item = store.design(id), let placement = item.placement else { return }
            selected = id
            if placement.scene != value { pendingTransfer = id }
            switchMode(to: value)
        }
    }

    private func cancelTransfer() {
        guard let pendingTransfer else { return }
        let origin = store.design(pendingTransfer)?.placement?.scene
        self.pendingTransfer = nil
        switchMode(to: origin ?? scene)
    }

    private func selectPlaced(_ id: UUID) {
        pendingTransfer = nil
        selected = id
        squishPrincess(id)
    }

    private func squishPrincess(_ id: UUID) {
        PuffyStickerPlayer.shared.playSquish()
        guard !reduced else { return }
        let key = UUID()
        squishing = id
        impactKey = key
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.045) {
            guard impactKey == key, squishing == id else { return }
            withAnimation(.spring(response: 0.24, dampingFraction: 0.58)) { squishing = nil }
        }
    }

    private func sparkleRound(_ symbol: String, _ name: String, side: CGFloat, _ run: @escaping () -> Void) -> some View {
        Button(action: run) {
            Image(systemName: symbol)
                .font(.system(size: side * 0.45, weight: .bold))
                .foregroundStyle(Color.white)
                .frame(width: side, height: side)
                .background(
                    LinearGradient(colors: [Color(hex: 0xFF5FA2), Color(hex: 0xFF9A3D)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: Circle()
                )
                .overlay(Circle().strokeBorder(Color.white, lineWidth: 2.5))
                .shadow(color: Color(hex: 0xD93B7D).opacity(0.45), radius: 5, y: 3)
        }
        .buttonStyle(Squish())
        .accessibilityLabel(name)
    }

    /// Cleanly separated solid opaque left control rail (never bleeds over play artwork).
    private func commands(_ layout: PuffyPrincessPlayLayout) -> some View {
        let side = layout.tool
        let compact = layout.size.height < 420
        return VStack(spacing: compact ? 3 : 6) {
            round("chevron.left", "Back to the sticker book", side: side) { stopContact(); exit() }
            if scene == nil {
                round("person.2.fill", "Choose a mannequin", side: side) { openPicker(.mannequins) }
                if let stock {
                    sparkleRound("sparkles.rectangle.stack.fill", "Make a princess sticker and open the scene", side: side) {
                        guard PuffyPrincessComposite.image(studio: stock.studio, wearing: stock.outfit) != nil else { return }
                        openPicker(.scenes)
                    }
                    .accessibilityIdentifier("puffy.princess.makeSticker")
                }
                if design == nil, let saved = store.board.designs.last(where: { $0.studio == page && $0.placement != nil }) {
                    round("photo", "Open your saved princess scene", side: side) { switchMode(to: saved.placement?.scene) }
                }
            } else {
                if pendingTransfer != nil {
                    round("tray.and.arrow.down.fill", "Keep this sticker on its original scene", side: side) {
                        cancelTransfer()
                    }
                } else {
                    round("tshirt.fill", "Dressing room", side: side) {
                        if let design, design.placement?.scene == scene || design.placement == nil {
                            redesign(design, layout: layout)
                        } else {
                            selected = nil
                            switchMode(to: nil)
                        }
                    }
                }
                round("person.crop.circle.badge.plus", "Design another princess", side: side) {
                    openPicker(.mannequins)
                }.disabled(!store.canCreate)
                round("map.fill", "Choose a scene", side: side) { openPicker(.scenes) }
                    .accessibilityIdentifier("puffy.princess.chooseScene")
                if let design, design.placement?.scene == scene, pendingTransfer == nil {
                    round("arrow.up.left.and.arrow.down.right", "Change princess size", side: side) {
                        transformPlaced(design, resize: true, turn: 0, layout: layout)
                    }
                    if !compact {
                        round("arrow.clockwise", "Turn princess sticker", side: side) {
                            transformPlaced(design, resize: false, turn: 15, layout: layout)
                        }
                    }
                    round("tray.and.arrow.up.fill", "Move this princess to another scene", side: side) {
                        openPicker(.move(design.id))
                    }
                    .accessibilityIdentifier("puffy.princess.moveScene")
                }
            }
            if store.canUndo {
                round("arrow.uturn.backward", "Undo the last princess change", side: side) {
                    stopContact()
                    if store.undo() {
                        pendingTransfer = nil
                        if design == nil { selected = nil }
                    }
                }
            }
            if store.status == .protected || store.status == .writeFailed {
                Image(systemName: "exclamationmark.circle")
                    .foregroundStyle(Theme.ink)
                    .accessibilityLabel("Your last saved princess is safe. This change couldn’t be saved.")
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, compact ? 4 : 6)
        .padding(.horizontal, 6)
        .frame(width: layout.rail, height: layout.size.height)
        .background(Theme.cream)
        .overlay(alignment: .trailing) { Rectangle().fill(Color(hex: 0xE5D2B5)).frame(width: 2) }
        .shadow(color: Theme.ink.opacity(0.12), radius: 4, x: 2, y: 0)
        .disabled(contact != nil || replay != nil || garmentContact != nil || garmentReplay != nil)
    }

    private func transformPlaced(_ piece: PuffyPrincessDesign, resize: Bool, turn: Double,
                                 layout: PuffyPrincessPlayLayout) {
        guard phase == .active, let placement = piece.placement, let scene, placement.scene == scene else { return }
        let nextScale: Double
        if resize {
            nextScale = placement.scale < 0.92 ? 1.0 : (placement.scale < 1.10 ? 1.18 : 0.85)
        } else {
            nextScale = placement.scale
        }
        let nextRotation = turn == 0 ? placement.rotation : ((placement.rotation + turn + 45).truncatingRemainder(dividingBy: 90) - 45)
        let center = layout.stageCenter(x: placement.x, y: placement.y, scale: nextScale)
        let encoded = layout.placement(for: center, scale: nextScale)
        guard store.move(piece.id, to: scene, x: Double(encoded.x), y: Double(encoded.y),
                         scale: nextScale, rotation: nextRotation) else { return }
        signal(.press)
        press(piece.id)
        burstSparkles(at: center, side: layout.seatedSide * CGFloat(nextScale) * 0.56)
    }

    private func switchMode(to next: PuffyStickerPage?) {
        stopContact()
        scene = next
        PuffyStickerPlayer.shared.playSheetFlip()
    }

    private func begin(_ finger: CGPoint, layout: PuffyPrincessPlayLayout) -> UUID? {
        guard phase == .active, scene != nil, picker == nil, contact == nil, replay == nil,
              store.status != .protected else { return nil }
        let pieces = store.board.designs.filter { $0.placement?.scene == scene }.reversed()
        let candidates = Array(pieces) + (stock.map { [$0] } ?? [])
        for piece in candidates {
            let inDock = piece.placement?.scene != scene
            let p = inDock ? layout.stockPoint : piece.placement.map {
                layout.stageCenter(x: $0.x, y: $0.y, scale: $0.scale)
            } ?? layout.stockPoint
            let side = inDock ? layout.stockSide : piece.placement.map { layout.seatedSide * CGFloat($0.scale) } ?? layout.stockSide
            guard abs(finger.x - p.x) <= side * 0.50, abs(finger.y - p.y) <= side * 0.50,
                  let art = PuffyPrincessComposite.image(studio: piece.studio, wearing: piece.outfit) else { continue }
            let hand = Contact(design: piece, art: art, stock: inDock,
                               grip: PuffyPrincessGrip(start: finger, origin: p, side: side))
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
        let now = ProcessInfo.processInfo.systemUptime
        let dt = max(0.004, min(0.08, now - hand.prevTime))
        let vx = (delta.width - hand.prevDelta.width) / CGFloat(dt)
        let vy = (delta.height - hand.prevDelta.height) / CGFloat(dt)
        hand.velocity = CGSize(width: hand.velocity.width * 0.45 + vx * 0.55,
                               height: hand.velocity.height * 0.45 + vy * 0.55)
        hand.prevDelta = delta
        hand.prevTime = now
        if hand.grip.progress >= 1 && hand.detachTime == nil {
            hand.detachTime = now
        }
        if !ended || previous > 0 {
            if previous == 0, hand.grip.progress > 0 { feedback.emit(.lift, for: key) }
            if previous < 1, hand.grip.progress >= 1 {
                feedback.emit(.stickyRelease, for: key, separateImpact: true)
            }
        }
        guard ended else { contact = hand; return }
        defer { feedback.end(id: key); contact = nil }
        let id = hand.design.id
        if !hand.grip.moved {
            if hand.stock { assisted(hand.design, art: hand.art, layout: layout) }
            else { selectPlaced(id) }
            return
        }
        guard hand.grip.progress >= 1 else { return }
        // Dragging a placed princess onto the right peel zone or left dressing rail returns her to redesign
        let returnZone = CGRect(x: 0, y: 0, width: layout.rail + 18, height: layout.size.height)
        if !hand.stock, (layout.hasStock && layout.stockTarget.insetBy(dx: -10, dy: -8).contains(finger))
            || returnZone.contains(finger) {
            if previous == 0 && !reduced {
                redesign(hand.design, layout: layout)
            } else if store.takeBack(id) {
                feedback.emit(.return, for: key)
                selected = id
                scene = nil
            }
        } else if layout.stageArea.insetBy(dx: -14, dy: -10).contains(finger) {
            if previous == 0 && !reduced {
                let start = Contact(design: hand.design, art: hand.art, stock: hand.stock,
                                    grip: PuffyPrincessGrip(start: hand.grip.start, origin: hand.grip.origin,
                                                            side: hand.grip.side, initialAxis: hand.grip.axis))
                animatePlacement(start, target: hand.grip.point, layout: layout)
            } else {
                place(id, at: hand.grip.point, layout: layout, token: key)
            }
        }
    }

    private func assisted(_ piece: PuffyPrincessDesign, art: UIImage, layout: PuffyPrincessPlayLayout) {
        guard phase == .active, replay == nil, stock?.id == piece.id else { return }
        let count = store.board.designs.filter { $0.placement?.scene == scene }.count
        let point = layout.point(x: [0.36, 0.65, 0.49, 0.78][count % 4], y: count.isMultiple(of: 2) ? 0.67 : 0.70)
        let grip = PuffyPrincessGrip(start: CGPoint(x: layout.stockPoint.x - layout.stockSide * 0.39,
                                                    y: layout.stockPoint.y),
                                     origin: layout.stockPoint, side: layout.stockSide, initialAxis: .pi)
        animatePlacement(Contact(design: piece, art: art, stock: true, grip: grip), target: point, layout: layout)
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
        let scale = hand.design.placement?.scale ?? 1
        let p = layout.placement(for: target, scale: scale)
        let destination = layout.stageCenter(x: Double(p.x), y: Double(p.y), scale: scale)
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
            burstSparkles(at: destination, side: layout.seatedSide * 0.65)
        }
    }

    private func savePlacement(_ id: UUID, at point: CGPoint, layout: PuffyPrincessPlayLayout) -> Bool {
        guard let scene else { return false }
        let existing = store.design(id)?.placement
        let location = layout.placement(for: point, scale: existing?.scale ?? 1)
        guard store.move(id, to: scene, x: Double(location.x), y: Double(location.y),
                         scale: existing?.scale ?? 1, rotation: existing?.rotation ?? 0) else { return false }
        if pendingTransfer == id { pendingTransfer = nil }
        selected = id
        return true
    }

    private func place(_ id: UUID, at point: CGPoint, layout: PuffyPrincessPlayLayout, token: UUID) {
        if savePlacement(id, at: point, layout: layout) {
            feedback.emit(.press, for: token)
            press(id)
            burstSparkles(at: point, side: layout.seatedSide * 0.65)
        }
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
        let origin = layout.stageCenter(x: placement.x, y: placement.y, scale: placement.scale)
        let side = layout.seatedSide * CGFloat(placement.scale)
        let start = CGPoint(x: origin.x - side * 0.42, y: origin.y)
        let hand = Contact(design: piece, art: art, stock: false,
                           grip: PuffyPrincessGrip(start: start, origin: origin, side: side))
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

    private func burstSparkles(at point: CGPoint, side: CGFloat) {
        guard !reduced else { return }
        let key = UUID()
        sparkleKey = key
        sparklePoint = point
        sparkleSide = side
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.38) {
            if sparkleKey == key { sparklePoint = nil }
        }
    }

    private func press(_ id: UUID) {
        guard !reduced else { return }
        let key = UUID()
        impact = id
        impactKey = key
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
            guard impactKey == key else { return }
            withAnimation(.spring(response: 0.24, dampingFraction: 0.62)) { impact = nil }
        }
    }

    private func stopContact() {
        if let contact { feedback.end(id: contact.token) }
        if let replay { feedback.end(id: replay.token) }
        if let garmentContact { feedback.end(id: garmentContact.token) }
        if let garmentReplay { feedback.end(id: garmentReplay.token) }
        if contact != nil || replay != nil || garmentContact != nil || garmentReplay != nil {
            PuffyStickerPlayer.shared.fadeLift()
        }
        contact = nil
        replay = nil
        garmentContact = nil
        garmentReplay = nil
        impactKey = UUID()
        impact = nil
        squishing = nil
        sparkleKey = UUID()
        sparklePoint = nil
    }
}
