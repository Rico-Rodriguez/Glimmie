import Combine
import SwiftUI
import UIKit

// MARK: - The kitchen: one screen per step
//
// Cakes, cupcakes, and bungeoppang: mix -> bake -> frost -> decorate.
// Every step lays itself out in a fixed 1024 x 834 design frame (DesignCanvas scales it to the screen).
// The treat stage (600 x 600 art units) sits on the left at `KStage.center`, 560 points square.

enum KStage {
    static let center = CGPoint(x: 340, y: 486)
    static let size: CGFloat = 560
    static var k: CGFloat { size / 600 }
    /// Stage art coordinates -> design coordinates.
    static func design(_ p: CGPoint) -> CGPoint {
        CGPoint(x: center.x - size / 2 + p.x * k, y: center.y - size / 2 + p.y * k)
    }
}

enum BakeStep {
    case mix, bake, frost, decorate

    var wishPart: BakeryOrder.Part {
        switch self {
        case .mix: return .flavor
        case .bake: return .kind
        case .frost: return .color
        case .decorate: return .topping
        }
    }

    var title: String {
        switch self {
        case .mix: return "Mix"
        case .bake: return "Bake"
        case .frost: return "Frost"
        case .decorate: return "Decorate"
        }
    }

    var icon: (String, CGRect) {
        switch self {
        case .mix: return ("eggs", Box.thing)
        case .bake: return ("oven", Box.oven)
        case .frost: return ("pipingbag", Box.thing)
        case .decorate: return ("top_cherry", Box.topping)
        }
    }
}

struct KitchenView: View {
    @Binding var treat: Treat
    let order: BakeryOrder
    @Binding var step: Int
    @Binding var progress: BakeryKitchenProgress
    let onDone: (Treat) -> Void
    let onShop: () -> Void

    @State private var canNext = false
    /// The flavor counts as chosen once she picks a bottle (the batter starts out as vanilla).

    private let steps: [BakeStep] = [.mix, .bake, .frost, .decorate]

    var body: some View {
        ZStack {
            KitchenBackground()
            DesignCanvas {
                ZStack {
                    stepView
                        .id(step)
                        .transition(.identity)
                    topBar
                    OrderCard(order: order, treat: treat, known: known, part: steps[step].wishPart)
                        .position(x: 180, y: 168)
                }
                .frame(width: 1024, height: 834)
                .environment(\.bakeryOrder, order)
            }
        }
    }

    /// The parts of the order she has had a chance to choose so far.
    private var known: Set<BakeryOrder.Part> {
        var k: Set<BakeryOrder.Part> = [.kind, .color, .topping]
        if progress.mixing.flavorChosen || steps[step] != .mix { k.insert(.flavor) }
        return k
    }

    @ViewBuilder private var stepView: some View {
        switch steps[step] {
        case .mix: MixStepView(treat: $treat, done: $canNext, resume: $progress.mixing)
        case .bake: BakeStepView(treat: $treat, done: $canNext, resume: $progress.oven)
        case .frost: FrostStepView(treat: $treat, done: $canNext)
        case .decorate: DecorateStepView(treat: $treat, done: $canNext)
        }
    }

    private var topBar: some View {
        let currentStep = step
        return HStack(spacing: 0) {
            RoundButton(symbol: "chevron.backward", tint: Theme.lilac, size: 94) {
                Sound.shared.play(.whoosh, volume: 0.6)
                Sound.shared.tap()
                onShop()
            }
            .accessibilityLabel("Back to Counter")
            Spacer()
            GameTrayCard(cornerRadius: 28, paddingH: 12, paddingV: 7) {
                HStack(spacing: 18) {
                    ForEach(Array(steps.enumerated()), id: \.offset) { i, station in
                        stationButton(station, index: i)
                    }
                }
            }
            Spacer()
            Button { next(from: currentStep) } label: {
                ChromeIcon(name: step == steps.count - 1 ? "arrow.uturn.backward" : "arrow.right", size: 40)
                    .foregroundStyle(.white)
                    .frame(width: 100, height: 100)
                    .background(Circle().fill(Theme.eucalyptus))
                    .overlay(Circle().stroke(Theme.cream, lineWidth: 3))
                    .paperLedge(Theme.eucalyptusShade)
            }
            .buttonStyle(Squish())
            .accessibilityLabel(step == steps.count - 1 ? "Take treat to counter" : "Next station")
            .accessibilityIdentifier("bakery.kitchenNext")
            .accessibilityHidden(!canNext)
            .disabled(!canNext)
            .opacity(canNext ? 1 : 0)
            .transaction { $0.animation = nil }
            .scaleEffect(canNext ? 1 : 0.3)
            .animation(.spring(response: 0.4, dampingFraction: 0.55), value: canNext)
            .allowsHitTesting(canNext)
        }
        .padding(.horizontal, 26)
        .frame(maxHeight: .infinity, alignment: .top)
        .padding(.top, 9)
    }

    private func stationButton(_ station: BakeStep, index: Int) -> some View {
        let current = index == step
        return Button {
            stepBack(to: index)
        } label: {
            GameDockTile(size: 80, selected: current, cornerRadius: 22) {
                Sprite(station.icon.0, box: station.icon.1)
                    .padding(8)
            }
            .overlay(alignment: .bottomTrailing) {
                if index < step {
                    ChromeIcon(name: "checkmark", size: 21)
                        .foregroundStyle(Theme.cream)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(Theme.eucalyptusShade))
                        .overlay(Circle().stroke(Theme.cream, lineWidth: 2))
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(Squish())
        .disabled(index >= step)
        .accessibilityLabel(station.title)
        .accessibilityAddTraits(current ? .isSelected : [])
    }

    private func stepBack(to index: Int) {
        guard index >= 0, index < step else { return }
        Sound.shared.tap()
        Sound.shared.play(.flip, volume: 0.65)
        canNext = false
        withAnimation(.easeInOut(duration: 0.35)) { step = index }
    }

    private func next(from expected: Int) {
        guard canNext, step == expected else { return }
        Sound.shared.tap()
        if step == steps.count - 1 {
            Sound.shared.play(.fanfare, volume: 0.6)
            onDone(treat)
            return
        }
        Sound.shared.play(.whoosh, volume: 0.6)
        canNext = false
        withAnimation(.easeInOut(duration: 0.4)) { step += 1 }
    }
}

// MARK: - Shared bits

/// The treat on its stage, drawn at `KStage`.
struct StageTreat: View {
    let treat: Treat
    var bounce = false
    var body: some View {
        TreatView(treat: treat)
            .frame(width: KStage.size, height: KStage.size)
            .scaleEffect(x: bounce ? 1.06 : 1, y: bounce ? 0.94 : 1, anchor: .bottom)
            .position(KStage.center)
    }
}

/// A round paper selector with a solid sky wash for the current choice.
struct PickPlate<Content: View>: View {
    let selected: Bool
    var size: CGFloat = 104
    let tap: () -> Void
    @ViewBuilder let content: () -> Content

    var body: some View {
        Button(action: tap) {
            content()
                .frame(width: size, height: size)
                .background(Circle().fill(selected ? Theme.skyWash : Theme.cream))
                .overlay(Circle().stroke(selected ? Theme.skyShade : Theme.blush, lineWidth: 3))
                .paperLedge(selected ? Theme.skyShade : Theme.ledge)
                .scaleEffect(selected ? 1.1 : 1)
        }
        .buttonStyle(Squish())
        .accessibilityAddTraits(selected ? .isSelected : [])
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: selected)
    }
}

private func bounceOnce(_ flag: Binding<Bool>) {
    withAnimation(.spring(response: 0.18, dampingFraction: 0.45)) { flag.wrappedValue = true }
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.5)) { flag.wrappedValue = false }
    }
}

/// A grid of pick spots on the right side: `cols` columns starting at (x0, y0).
private func gridSpot(_ i: Int, cols: Int, x0: CGFloat, y0: CGFloat, dx: CGFloat, dy: CGFloat) -> CGPoint {
    CGPoint(x: x0 + CGFloat(i % cols) * dx, y: y0 + CGFloat(i / cols) * dy)
}

/// A bottle (batter flavors) or tub (ice cream) with the flavor's fruit on its label.
struct FlavorJar: View {
    let sprite: String
    let flavor: Int
    var body: some View {
        let flavors = sprite == "tub" ? BakeryPalette.scoopFlavors : BakeryPalette.flavors
        let f = flavors[max(0, min(flavors.count - 1, flavor))]
        GeometryReader { geo in
            let s = geo.size.width / 160
            ZStack {
                Sprite(sprite, color: f.color, box: Box.thing)
                Sprite(f.icon, color: f.color, box: Box.topping)
                    .frame(width: 50 * s, height: 50 * s)
                    .position(x: 80 * s, y: (sprite == "tub" ? 112 : 104) * s)
            }
        }
    }
}

struct WoodSpoon: View {
    var batter: RGB? = nil

    var body: some View {
        Canvas { ctx, size in
            var g = ctx
            g.translateBy(x: size.width * 0.44, y: size.height * 0.78)
            g.rotate(by: .degrees(24))
            WoodSpoon.paint(g, batter: batter)
        }
        .frame(width: 190, height: 260)
        .allowsHitTesting(false)
    }

    /// Draws the shaded wooden mixing spoon with its bowl centered at (0, 0) and handle extending toward -y.
    static func paint(_ g: GraphicsContext, batter: RGB? = nil) {
        let outline = StorybookArt.outline(for: 0xDF9F66, factor: 0.62)

        var handle = Path()
        handle.move(to: CGPoint(x: -7, y: -32))
        handle.addCurve(to: CGPoint(x: -11.5, y: -162), control1: CGPoint(x: -8, y: -74), control2: CGPoint(x: -12.5, y: -126))
        handle.addArc(center: CGPoint(x: 0, y: -164), radius: 11.5, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
        handle.addCurve(to: CGPoint(x: 7, y: -32), control1: CGPoint(x: 12.5, y: -126), control2: CGPoint(x: 8, y: -74))
        handle.closeSubpath()

        g.fill(handle, with: .color(Theme.timber))
        g.stroke(handle, with: .color(outline), style: StrokeStyle(lineWidth: 3.6, lineCap: .round, lineJoin: .round))

        var grain = Path()
        grain.move(to: CGPoint(x: -3, y: -158))
        grain.addQuadCurve(to: CGPoint(x: -2, y: -44), control: CGPoint(x: -6, y: -104))
        grain.move(to: CGPoint(x: 4, y: -146))
        grain.addQuadCurve(to: CGPoint(x: 2.5, y: -56), control: CGPoint(x: 6, y: -100))
        g.stroke(grain, with: .color(outline.opacity(0.28)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))

        let bowlRect = CGRect(x: -30, y: -40, width: 60, height: 80)
        let bowl = Path(ellipseIn: bowlRect)
        g.fill(bowl, with: .color(Theme.timber))
        g.stroke(bowl, with: .color(outline), lineWidth: 3.8)

        let dish = Path(ellipseIn: CGRect(x: -21, y: -27, width: 42, height: 55))
        g.fill(dish, with: .color(Theme.timberShade))

        if let b = batter {
            var cling = Path()
            cling.move(to: CGPoint(x: -25, y: 4))
            cling.addQuadCurve(to: CGPoint(x: 25, y: 4), control: CGPoint(x: 0, y: -14))
            cling.addCurve(to: CGPoint(x: -25, y: 4), control1: CGPoint(x: 26, y: 40), control2: CGPoint(x: -26, y: 40))
            cling.closeSubpath()
            var clipped = g
            clipped.clip(to: bowl)
            clipped.fill(cling, with: .color(b.color))
            clipped.stroke(cling, with: .color(Shades.outline(b).color.opacity(0.6)), lineWidth: 2)
        }
    }
}

// MARK: - Mix and stir

struct MixStepView: View {
    @Binding var treat: Treat
    @Binding var done: Bool
    @Binding var resume: BakeryKitchenProgress.Mixing
    @Environment(\.bakeryOrder) private var order
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let ingredients = ["flour", "sugar", "eggs", "milk", "butter"]
    static let slots = [CGPoint(x: 700, y: 290), CGPoint(x: 830, y: 290), CGPoint(x: 960, y: 290),
                        CGPoint(x: 765, y: 450), CGPoint(x: 895, y: 450)]
    private let bowlCenter = CGPoint(x: 340, y: 530)
    private let bowlSize = CGSize(width: 560, height: 420)
    /// Bowl art units -> design points.
    private static let k: CGFloat = 1.4

    @State private var sim = BowlSim()
    @State private var hands = HandsOnBowl()
    @State private var added: [String] = []
    @State private var picked = false
    @State private var stirring = false
    @State private var stirDistance: CGFloat = 0
    @State private var burst = 0
    @State private var swishAcc: CGFloat = 0
    @State private var hint = false
    @State private var frozenAt: Date?
    /// What she's holding (mirrors `hands.holding` so the plates redraw).
    @State private var holding: String?
    @State private var progress: [String: Double] = [:]
    @State private var touchStart: CGPoint?
    @State private var movedIngredient = false
    @State private var tappingParkedEgg = false
    @State private var stirAuto = AutoTool()
    @State private var grainAcc = 0.0
    @State private var mixMotionActive = false
    @State private var mixMotionToken = 0
    private let timer = Timer.publish(every: 1.0 / 60, on: .main, in: .common).autoconnect()

    private var allIn: Bool { added.count == MixStepView.ingredients.count }
    private var bowlOrigin: CGPoint { CGPoint(x: bowlCenter.x - bowlSize.width / 2, y: bowlCenter.y - bowlSize.height / 2) }
    private var mixAnimating: Bool {
        frozenAt == nil && (holding != nil || stirring || mixMotionActive)
    }

    private func toBowl(_ p: CGPoint) -> CGPoint {
        CGPoint(x: (p.x - bowlOrigin.x) / MixStepView.k, y: (p.y - bowlOrigin.y) / MixStepView.k)
    }

    private func keepMotion(for seconds: Double) {
        mixMotionActive = true
        mixMotionToken += 1
        let token = mixMotionToken
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) {
            if mixMotionToken == token { mixMotionActive = false }
        }
    }

    var body: some View {
        ZStack {
            if !allIn { ingredientPlates }

            TimelineView(.animation(minimumInterval: 1.0 / 60, paused: !mixAnimating)) { tl in
                let now = frozenAt ?? tl.date
                Canvas { ctx, _ in
                    var g = ctx
                    g.translateBy(x: bowlOrigin.x, y: bowlOrigin.y)
                    g.scaleBy(x: MixStepView.k, y: MixStepView.k)
                    sim.draw(in: g, now: now)
                    hands.draw(in: g, now: now)
                }
            }
            .frame(width: 1024, height: 834)
            .position(x: 512, y: 417)
            .allowsHitTesting(false)

            if allIn {
                Color.clear
                    .frame(width: bowlSize.width, height: bowlSize.height + 80)
                    .contentShape(Rectangle())
                    .gesture(stirGesture)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Stir the batter")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityHidden(!picked || done)
                    .accessibilityAction { if picked && !done && !stirAuto.running { runAutoStir() } }
                    .position(x: bowlCenter.x, y: bowlCenter.y - 40)
            } else {
                Color.clear
                    .frame(width: MixStepView.handLayer.width, height: MixStepView.handLayer.height)
                    .contentShape(Rectangle())
                    .gesture(handGesture)
                    .accessibilityChildren {
                        ForEach(Array(Self.ingredients.enumerated()), id: \.offset) { i, key in
                            if !added.contains(key), let ingredient = Ingredient(rawValue: key) {
                                Button("Add " + key) {
                                    guard frozenAt == nil, !hands.finished.contains(ingredient) else { return }
                                    tapPour(ingredient, slotIndex: i)
                                }
                                .frame(width: 118, height: 118)
                                .position(x: Self.slots[i].x, y: Self.slots[i].y - Self.handLayer.minY)
                                .accessibilityIdentifier("bakery.ingredient." + key)
                            }
                        }
                    }
                    .position(x: MixStepView.handLayer.midX, y: MixStepView.handLayer.midY)
            }

            if allIn && picked && !done && !stirring {
                WoodSpoon(batter: stirDistance > 0.1 ? TreatPainter.flavor(treat.flavor).color : nil)
                    .scaleEffect(0.88)
                    .offset(x: reduceMotion ? 0 : (hint ? 76 : -76), y: reduceMotion ? -95 : (hint ? -78 : -112))
                    .position(bowlCenter)
                    .transition(.identity)
                    .allowsHitTesting(false)
                    .onAppear {
                        if !reduceMotion {
                            withAnimation(.easeInOut(duration: 0.85).repeatForever(autoreverses: true)) { hint = true }
                        }
                    }
            }
            if burst > 0 { SparkleBurst(count: 16, radius: 260).id(burst).position(x: bowlCenter.x, y: bowlCenter.y - 80) }

            if allIn {
                ForEach(0..<BakeryPalette.flavors.count, id: \.self) { i in
                    PickPlate(selected: picked && treat.flavor == i, size: 96, tap: { pick(i) }) {
                        FlavorJar(sprite: "bottle", flavor: i).padding(6)
                    }
                    .accessibilityLabel(Text(BakeryPalette.flavorNames[i] + " batter"))
                    .wanted(!picked && !done && order?.flavor == i)
                    .position(flavorSpot(i))
                    .transition(.identity)
                }
            }
        }
        .onAppear {
            restoreMix()
            demo()
        }
        .onDisappear { stirAuto.cancel() }
        .onChange(of: added) { _ in checkpointMix() }
        .onChange(of: picked) { _ in checkpointMix() }
        .onChange(of: done) { _ in checkpointMix() }
        .onReceive(timer) { now in
            tick(now)
            if stirring || holding != nil { checkpointMix() }
        }
    }

    private func restoreMix() {
        let saved = resume
        added = Self.ingredients.filter { saved.added.contains($0) || (saved.pours[$0] ?? 0) >= 1 }
        progress = saved.pours.filter { Self.ingredients.contains($0.key) }
        hands.restoreProgress(added: added, pours: progress)
        picked = saved.flavorChosen
        sim.prefill(added.compactMap { Ingredient(rawValue: $0) } + (picked ? [.flavor] : []), flavor: treat.flavor)
        if picked { sim.setTarget(TreatPainter.flavor(treat.flavor).color) }
        sim.restoreMix(fraction: saved.mixed, complete: saved.done)
        done = saved.done
    }

    private func checkpointMix() {
        let pours = progress.mapValues { floor(min(1, max(0, $0)) * 8) / 8 }
        let mixed = floor(min(1, max(0, sim.progress)) * 12) / 12
        let updated = BakeryKitchenProgress.Mixing(added: added, pours: pours, flavorChosen: picked, mixed: mixed, done: done)
        if resume != updated { resume = updated }
    }

    // MARK: Ingredient plates (the recipe: each one gets a tick when it's in)

    private var ingredientPlates: some View {
        let suggested = holding == nil ? Self.ingredients.first { !added.contains($0) } : nil
        return ZStack {
            ForEach(Array(MixStepView.ingredients.enumerated()), id: \.offset) { i, name in
                let isIn = added.contains(name)
                let p = progress[name] ?? 0
                ZStack {
                    Circle().fill(Theme.cream)
                    Circle().stroke(name == suggested ? Theme.eucalyptusShade : Theme.blush,
                                    style: StrokeStyle(lineWidth: name == suggested ? 6 : 3,
                                                       dash: name == suggested ? [9, 5] : []))
                    Circle().trim(from: 0, to: CGFloat(p))
                        .stroke(Color(hex: 0x6CCB8B), style: StrokeStyle(lineWidth: 9, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .padding(2)
                    if holding != name {
                        Sprite(name, box: Box.thing)
                            .padding(10)
                            .scaleEffect(isIn ? 0.85 : 1)
                    }
                    if name == "eggs" && !isIn && holding != name {
                        HStack(spacing: 4) {
                            ForEach(0..<HandsOnBowl.eggs, id: \.self) { k in
                                Ellipse().fill(k < hands.eggsCracked ? Color(hex: 0xE8DCCF) : Color(hex: 0xFFF8EC))
                                    .overlay(Ellipse().stroke(Color(hex: 0xD9C6B4), lineWidth: 2))
                                    .frame(width: 16, height: 21)
                            }
                        }
                        .offset(y: 50)
                    }
                    if isIn {
                        ChromeIcon(name: "checkmark", size: 26)
                            .foregroundStyle(.white)
                            .frame(width: 48, height: 48)
                            .background(Circle().fill(Color(hex: 0x4FBF72)))
                            .overlay(Circle().stroke(.white, lineWidth: 4))
                            .offset(x: 38, y: 38)
                            .transition(.identity)
                    }
                }
                .frame(width: 118, height: 118)
                .paperLedge()
                .position(MixStepView.slots[i])
                .animation(.spring(response: 0.3, dampingFraction: 0.55), value: isIn)
            }
        }
    }

    // MARK: Hands

    /// Where the hands touch layer sits, in design points (it starts below the top bar).
    static let handLayer = CGRect(x: 0, y: 134, width: 1024, height: 700)

    /// A point in the touch layer -> design points (the plates and the bowl are placed in design points).
    private func design(_ p: CGPoint) -> CGPoint {
        CGPoint(x: p.x + MixStepView.handLayer.minX, y: p.y + MixStepView.handLayer.minY)
    }

    private var handGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { v in
                guard frozenAt == nil else { return }
                let now = Date()
                let loc = design(v.location)
                let b = toBowl(loc)
                if touchStart == nil {
                    touchStart = loc
                    movedIngredient = false
                    if hands.touchesParkedEgg(b) {
                        tappingParkedEgg = true
                        knocked(hands.knock(now))
                        holding = hands.holding?.rawValue
                        keepMotion(for: 1.5)
                        return
                    }
                    if let i = slot(at: loc), let w = Ingredient(rawValue: MixStepView.ingredients[i]),
                       !hands.finished.contains(w) {
                        if hands.holding == .eggs && hands.parked && w != .eggs { hands.holding = nil }
                        hands.grab(w, at: b, now: now)
                        holding = w.rawValue
                        Sound.shared.play(.pop, volume: 0.6)
                        Sound.shared.tap()
                    }
                    return
                }
                if tappingParkedEgg { return }
                guard hands.holding != nil else { return }
                if !movedIngredient && hypot(v.translation.width, v.translation.height) >= 24 { movedIngredient = true }
                knocked(hands.move(to: b, now: now))
            }
            .onEnded { v in
                defer {
                    touchStart = nil
                    tappingParkedEgg = false
                }
                if tappingParkedEgg { return }
                guard frozenAt == nil, let w = hands.holding else { return }
                let moved = hypot(v.translation.width, v.translation.height)
                if !movedIngredient, moved < 24, let i = slot(at: design(v.location)), MixStepView.ingredients[i] == w.rawValue {
                    tapPour(w, slotIndex: i)
                    return
                }
                let wentIn = hands.release(now: Date())
                if w == .butter && wentIn {
                    let land = PourEvent.fallTime(from: hands.butter.last?.from.y ?? 0, to: BowlGeo.center.y - 8)
                    DispatchQueue.main.asyncAfter(deadline: .now() + land) { BakerySound.shared.play(.plop) }
                    Sound.shared.tap()
                    finishIngredient(.butter, delay: land + 0.2)
                    keepMotion(for: land + 1.4)
                } else if w == .eggs && wentIn {
                    Sound.shared.play(.tap, volume: 0.6)
                } else if !wentIn {
                    Sound.shared.play(.whoosh, volume: 0.35)
                    keepMotion(for: 1.5)
                }
                holding = hands.holding?.rawValue
            }
    }

    private func slot(at p: CGPoint) -> Int? {
        MixStepView.slots.indices.first { hypot(MixStepView.slots[$0].x - p.x, MixStepView.slots[$0].y - p.y) < 64 }
    }

    private func knocked(_ k: HandsOnBowl.Knock) {
        switch k {
        case .none: return
        case .knock:
            Sound.shared.play(.crack, volume: 0.6)
            Sound.shared.tap()
            keepMotion(for: 0.8)
        case .crack:
            Sound.shared.play(.crack, volume: 1)
            Sound.shared.tap()
            let fall = 0.12 + PourEvent.fallTime(from: hands.broken.last.map { $0.center.y + 14 } ?? 0, to: BowlGeo.center.y)
            DispatchQueue.main.asyncAfter(deadline: .now() + fall) { BakerySound.shared.play(.plop, volume: 0.8) }
            holding = nil
            progress["eggs"] = hands.progress(.eggs)
            keepMotion(for: fall + 1.6)
            if hands.finished.contains(.eggs) {
                finishIngredient(.eggs, delay: fall + 0.2)
            } else {
                // Present the 2nd egg parked on the bowl rim right after the 1st cracks
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.52) {
                    guard frozenAt == nil, !allIn, hands.holding == nil, !hands.finished.contains(.eggs) else { return }
                    let rx: CGFloat = 236
                    let now = Date()
                    hands.grab(.eggs, at: CGPoint(x: rx, y: HandsOnBowl.rimY(rx) - 26 + HandsOnBowl.lift), now: now)
                    _ = hands.release(now: now)
                    holding = Ingredient.eggs.rawValue
                    Sound.shared.play(.pop, volume: 0.5)
                }
            }
        }
    }

    private func tapPour(_ w: Ingredient, slotIndex i: Int) {
        hands.holding = nil
        hands.parked = false
        holding = nil
        guard !hands.finished.contains(w) else { return }
        hands.finished.insert(w)
        hands.amount[w] = 1
        if w == .eggs { hands.eggsCracked = HandsOnBowl.eggs }
        let ev = sim.pour(w, from: toBowl(MixStepView.slots[i]))
        let lead = max(0, ev.start.timeIntervalSinceNow)
        keepMotion(for: lead + ev.duration + 1.0)
        Sound.shared.tap()
        func at(_ t: Double, _ f: @escaping () -> Void) {
            DispatchQueue.main.asyncAfter(deadline: .now() + lead + t, execute: f)
        }
        at(0) { Sound.shared.play(.whoosh, volume: 0.4) }
        switch w {
        case .flour:
            at(ev.pourStart) { BakerySound.shared.play(.poof, volume: 0.85) }
            at(ev.pourStart + 0.45) { BakerySound.shared.play(.shake, volume: 0.5) }
        case .sugar:
            at(ev.pourStart) { BakerySound.shared.play(.grains, volume: 0.85) }
            at(ev.pourStart + 0.45) { BakerySound.shared.play(.grains, volume: 0.7) }
        case .milk:
            at(ev.pourStart) { BakerySound.shared.play(.glug, volume: 0.85) }
            at(ev.pourStart + 0.5) { BakerySound.shared.play(.glug, volume: 0.7) }
        case .butter:
            let land = PourEvent.fallTime(from: ev.hover.y, to: BowlGeo.center.y - 8)
            at(ev.pourStart + land) { BakerySound.shared.play(.plop, volume: 0.9) }
        case .eggs:
            for k in 0..<2 {
                let tc = ev.crackTime(k)
                let fall = 0.12 + PourEvent.fallTime(from: PourEvent.eggY + 14, to: BowlGeo.center.y)
                at(tc) { Sound.shared.play(.crack, volume: 0.9) }
                at(tc + fall) { BakerySound.shared.play(.plop, volume: 0.8) }
            }
        case .flavor:
            break
        }
        withAnimation(.easeInOut(duration: max(0.35, lead + ev.pourEnd))) {
            progress[w.rawValue] = 1
        }
        at(ev.pourEnd) { burst += 1 }
        finishIngredient(w, delay: lead + ev.pourEnd)
    }

    /// Runs the pour while something is held over the bowl.
    private func tick(_ now: Date) {
        guard frozenAt == nil, !allIn, mixAnimating else { return }
        let wasPouring = hands.pouring
        let full = hands.step(now)
        if let w = hands.holding, hands.pouring {
            progress[w.rawValue] = hands.progress(w)
            if !wasPouring {
                switch w {
                case .milk: BakerySound.shared.play(.glug)
                case .sugar: BakerySound.shared.play(.grains)
                default: BakerySound.shared.play(.poof, volume: 0.8)
                }
            }
            grainAcc += 1.0 / 60
            if grainAcc > 0.45 {
                grainAcc = 0
                switch w {
                case .flour:
                    BakerySound.shared.play(.shake, volume: 0.4)
                    BakerySound.shared.play(.poof, volume: 0.5)
                case .sugar: BakerySound.shared.play(.grains, volume: 0.7)
                case .milk: BakerySound.shared.play(.glug, volume: 0.6)
                default: break
                }
            }
        } else if wasPouring {
            grainAcc = 0
        }
        for w in full {
            progress[w.rawValue] = 1
            holding = nil
            keepMotion(for: 1.8)
            Sound.shared.tap()
            finishIngredient(w, delay: 0.5)
        }
    }

    private func finishIngredient(_ w: Ingredient, delay: Double) {
        progress[w.rawValue] = 1
        checkpointMix()
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            guard !added.contains(w.rawValue) else { return }
            Sound.shared.play(.ding, volume: 0.5)
            withAnimation(.spring(response: 0.3)) { added.append(w.rawValue) }
            if added.count == MixStepView.ingredients.count {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { Sound.shared.play(.sparkle, volume: 0.7) }
            }
        }
    }

    // MARK: Flavor and stirring

    private func flavorSpot(_ i: Int) -> CGPoint { gridSpot(i, cols: 4, x0: 660, y0: 250, dx: 108, dy: 150) }

    @State private var movedWhisk = false

    private var stirGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { v in
                guard allIn && picked else { return }
                if !movedWhisk && !ToolTap.isTap(v.translation) { movedWhisk = true }
                if stirAuto.running { stirAuto.cancel() }
                applyStir(at: v.location)
            }
            .onEnded { v in
                defer { movedWhisk = false }
                if allIn && picked && !done && !movedWhisk && ToolTap.isTap(v.translation) {
                    runAutoStir()
                    return
                }
                sim.endStir()
                stirring = false
                keepMotion(for: 1.0)
            }
    }

    private func applyStir(at location: CGPoint) {
        let b = toBowl(CGPoint(x: bowlCenter.x - bowlSize.width / 2 + location.x,
                               y: bowlCenter.y - 40 - (bowlSize.height + 80) / 2 + location.y))
        var q = CGPoint(x: (b.x - 200) / 152, y: (b.y - 125) / 75)
        let len = hypot(q.x, q.y)
        if len > 0.9 { q.x *= 0.9 / len; q.y *= 0.9 / len }
        let d = sim.stir(to: q, at: Date())
        if !stirring { stirring = true }
        stirDistance += d
        swishAcc += d
        if swishAcc > 1.3 {
            swishAcc = 0
            BakerySound.shared.play(.swish, volume: 0.8)
            Sound.shared.tap()
        }
        if !done && (sim.progress >= 0.96 || stirDistance > 16) { finish() }
    }

    private func runAutoStir() {
        let c = CGPoint(x: bowlSize.width / 2, y: (bowlSize.height + 80) / 2 + 24)
        var stepCount = 0
        keepMotion(for: 1.8)
        stirAuto.run(
            from: CGPoint(x: c.x + 88, y: c.y),
            to: c,
            step: { _ in
                guard !done else { return }
                stepCount += 1
                let a = CGFloat(stepCount) * 0.28
                let r: CGFloat = 88
                applyStir(at: CGPoint(x: c.x + cos(a) * r, y: c.y + sin(a) * r * 0.65))
            },
            end: { _ in
                if !done && allIn && picked { finish() }
                sim.endStir()
                stirring = false
                keepMotion(for: 1.0)
            }
        )
    }

    private func sounds(for ev: PourEvent, lead: Double) {
        func at(_ t: Double, _ f: @escaping () -> Void) {
            DispatchQueue.main.asyncAfter(deadline: .now() + lead + t, execute: f)
        }
        at(0) { Sound.shared.play(.whoosh, volume: 0.35) }
        let ps = ev.pourStart
        at(ps) { BakerySound.shared.play(.drizzle, volume: 0.8) }
        at(ps + 0.45) { BakerySound.shared.play(.drizzle, volume: 0.6) }
    }

    private func pick(_ i: Int) {
        Sound.shared.tap()
        guard !(picked && treat.flavor == i) else {
            Sound.shared.play(.boing, volume: 0.4)
            return
        }
        let ev = sim.pour(.flavor, flavor: i, from: toBowl(flavorSpot(i)))
        let lead = max(0, ev.start.timeIntervalSinceNow)
        keepMotion(for: lead + ev.duration + 0.9)
        sim.setTarget(BakeryPalette.flavors[i].color)
        sounds(for: ev, lead: lead)
        withAnimation(.easeInOut(duration: 0.4)) {
            treat.flavor = i
            picked = true
        }
        if done { burst += 1 }
    }

    private func finish() {
        sim.finish()
        keepMotion(for: 1.0)
        withAnimation(.spring()) { done = true }
        burst += 1
        BakerySound.shared.play(.magic)
        Sound.shared.play(.sparkle, volume: 0.8)
    }

    /// Screenshot hooks (-bakeryDemo stir | pour | shake | crack).
    private func demo() {
        hands.sim = sim
        switch KitchenDemo.mode {
        case "stir":
            treat.flavor = 2
            sim.prefill([.milk, .eggs, .flour, .sugar, .butter, .flavor], flavor: treat.flavor)
            sim.setTarget(BakeryPalette.flavors[treat.flavor].color)
            added = MixStepView.ingredients
            picked = true
                stirring = true
            let t0 = Date()
            for k in 0..<60 {
                let a = Double(k) * 0.16
                let r = 0.25 + 0.35 * abs(sin(Double(k) * 0.05))
                sim.stir(to: CGPoint(x: cos(a) * r, y: sin(a) * r), at: t0.addingTimeInterval(Double(k) * 0.008))
            }
        case "pour", "shake":
            sim.prefill([.milk, .eggs])
            added = ["milk", "eggs"]
            progress = ["milk": 1, "eggs": 1]
            hands.finished = [.milk, .eggs]
            hands.eggsCracked = 2
            let t0 = Date()
            hands.grab(.flour, at: CGPoint(x: 300, y: -10), now: t0)
            holding = "flour"
            for k in 0..<50 {
                let t = t0.addingTimeInterval(Double(k) / 60)
                hands.move(to: CGPoint(x: 300 + CGFloat(sin(Double(k) * 0.9)) * 18, y: -10), now: t)
                _ = hands.step(t)
            }
            progress["flour"] = hands.progress(.flour)
            frozenAt = t0.addingTimeInterval(50.0 / 60)
        case "crack":
            sim.prefill([.milk, .flour])
            added = ["milk", "flour"]
            progress = ["milk": 1, "flour": 1]
            hands.finished = [.milk, .flour]
            let t0 = Date()
            hands.grab(.eggs, at: CGPoint(x: 165, y: HandsOnBowl.rimY(165) + 4), now: t0)
            hands.knock(t0)
            hands.knock(t0.addingTimeInterval(0.1))
            hands.grab(.eggs, at: CGPoint(x: 262, y: HandsOnBowl.rimY(262) + 4), now: t0.addingTimeInterval(0.2))
            hands.knock(t0.addingTimeInterval(0.25))
            holding = "eggs"
            progress["eggs"] = hands.progress(.eggs)
            frozenAt = t0.addingTimeInterval(0.42)
        default:
            break
        }
    }
}

/// Screenshot hooks: `-bakeryDemo <name>` freezes a kitchen step mid-action.
enum KitchenDemo {
    static let mode: String = {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-bakeryDemo"), i + 1 < a.count { return a[i + 1] }
        return ""
    }()
}

// MARK: - Frost

struct FrostStepView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var treat: Treat
    @Binding var done: Bool
    @Environment(\.bakeryOrder) private var order

    /// Spatula strokes this time (stage units): only the frosting under them shows until it's spread.
    @State private var strokes: [[CGPoint]] = []
    @State private var dragging = false
    @State private var covered = Set<Int>()
    @State private var full = false
    @State private var tool: CGPoint?
    /// Her finger while she spreads (design space), so the spatula can point from it to the blade.
    @State private var toolFinger: CGPoint?
    @State private var movedSpatula = false

    /// A quick tap on the cake: the spatula spreads that spot by itself (see `ToolTap`).
    @State private var auto = AutoTool()
    @State private var squish = false
    @State private var burst = 0
    @State private var smearAcc: CGFloat = 0
    @State private var samples: [CGPoint] = []
    @State private var hint = false
    @State private var pipeAt: Date?
    @State private var frozenPipe: CGFloat?
    @State private var holding = false
    @State private var pipeToken = 0

    private static let brush = TreatPainter.spreadBrush
    private static let pipeTime = 0.8
    private static let maxSwooshNumbers = 2400
    @State private var swooshNumberCount = 0

    private var usesSpatula: Bool { treat.kind == .cake || treat.kind == .bungeoppang }

    private var coverage: CGFloat {
        samples.isEmpty ? 0 : min(1, CGFloat(covered.count) / CGFloat(samples.count) / 0.72)
    }

    var body: some View {
        ZStack {
            if usesSpatula { spreadStage } else { cupcakeStage }
            if burst > 0 { SparkleBurst(count: 16, radius: 260).id(burst).position(x: KStage.center.x, y: KStage.center.y - 60) }
            if usesSpatula { spatula }
            picker
        }
        .onAppear {
            if treat.frosting == nil { treat.frosting = treat.kind == .cake && treat.freshCreamCrown == true ? 0 : 2 }
            if treat.kind == .cake {
                samples = FrostStepView.makeSamples(tiers: treat.tiers)
            } else if treat.kind == .bungeoppang {
                samples = FrostStepView.makeBungeoppangSamples()
            }
            if usesSpatula {
                strokes = treat.swooshPoints
                swooshNumberCount = treat.swoosh?.reduce(0) { $0 + $1.count } ?? 0
                let marks = strokes.flatMap { $0 }
                covered = Set(samples.indices.filter { i in
                    marks.contains { hypot(samples[i].x - $0.x, samples[i].y - $0.y) < Self.brush }
                })
                full = coverage >= 1 || treat.spreadFinished == true
                done = full
            }
            if treat.kind == .cupcake && treat.frostStage > 0 { done = true }
            demo()
        }
        .onDisappear { auto.cancel() }
    }

    // MARK: Cake & Bungeoppang: spread it with a spatula

    private var spreadStage: some View {
        let t = treat
        let mask: [[CGPoint]]? = full ? nil : strokes
        let dollop = full ? 0 : 1 - coverage
        return Canvas { ctx, size in
            var g = ctx
            BakeryArt.fit(&g, box: Box.stage, into: size)
            TreatPainter.draw(t, in: g, frostMask: mask, maskFade: 0)
            if dollop > 0.03, let fr = t.frosting {
                FrostStepView.drawDollop(on: t, k: dollop, color: TreatPainter.frosting(fr), in: g)
            }
        }
        .frame(width: KStage.size, height: KStage.size)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged { v in
                if auto.running { auto.cancel() }
                if !movedSpatula && !ToolTap.isTap(v.translation) { movedSpatula = true }
                spread(at: v.location, lifted: false)
            }
            .onEnded { v in
                dragging = false; tool = nil; toolFinger = nil
                defer { movedSpatula = false }
                if !movedSpatula && ToolTap.isTap(v.translation) && !full {
                    auto.run(from: CGPoint(x: v.location.x + 70, y: v.location.y + 90), to: v.location,
                             step: { q in spread(at: q, lifted: false) },
                             end: { _ in dragging = false; tool = nil; toolFinger = nil })
                }
            })
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Spread frosting")
        .accessibilityAddTraits(.isButton)
        .accessibilityHidden(full)
        .accessibilityAction {
            guard !full, !auto.running, !dragging,
                  let i = samples.indices.first(where: { !covered.contains($0) }) else { return }
            let p = samples[i]
            spread(at: CGPoint(x: p.x * KStage.k, y: p.y * KStage.k))
            dragging = false; tool = nil; toolFinger = nil
        }
        .scaleEffect(x: squish ? 1.04 : 1, y: squish ? 0.96 : 1, anchor: .bottom)
        .position(KStage.center)
    }

    @ViewBuilder private var spatula: some View {
        let load = full ? 0.15 : max(0.15, 1 - coverage)
        if let p = tool {
            let f = toolFinger ?? p
            let turn = FingerLift.turn(tip: CGPoint(x: 50, y: 170), center: CGPoint(x: 110, y: 110), finger: f, lifted: p)
            let c = CGFloat(cos(turn)), sn = CGFloat(sin(turn))
            Spatula(load: load, color: TreatPainter.frosting(treat.frosting ?? 0))
                .frame(width: 220, height: 220)
                .rotationEffect(.radians(turn))
                .position(x: p.x + 60 * c + 60 * sn, y: p.y + 60 * sn - 60 * c)
                .transaction { $0.animation = nil }
                .allowsHitTesting(false)
        } else if !done {
            let topStageY: CGFloat = treat.kind == .bungeoppang
                ? 326
                : BakeryArt.shared.tiers[max(0, min(2, treat.tiers - 1))].t
            let top = KStage.design(CGPoint(x: 300, y: topStageY))
            Spatula(load: 1, color: TreatPainter.frosting(treat.frosting ?? 0))
                .frame(width: 220, height: 220)
                .offset(x: hint ? 80 : -60, y: hint ? -6 : 8)
                .position(x: top.x + 60, y: top.y - 70)
                .opacity(0.92)
                .allowsHitTesting(false)
                .onAppear { guard !reduceMotion else { return }; withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { hint = true } }
        }
    }

    static func makeSamples(tiers: Int) -> [CGPoint] {
        var out: [CGPoint] = []
        let art = BakeryArt.shared
        for i in 0..<max(1, min(3, tiers)) {
            guard let shape = art.sprites["cake_frost\(i)"]?.first else { continue }
            let b = shape.bounds
            var y = b.minY + 8
            while y < b.maxY {
                var x = b.minX + 8
                while x < b.maxX {
                    let p = CGPoint(x: x, y: y)
                    if shape.path.contains(p) { out.append(p) }
                    x += 22
                }
                y += 22
            }
        }
        return out
    }

    static func makeBungeoppangSamples() -> [CGPoint] {
        var out: [CGPoint] = []
        let path = BungeoppangArt.glazePath()
        let b = path.boundingRect
        var y = b.minY + 6
        while y < b.maxY {
            var x = b.minX + 6
            while x < b.maxX {
                let p = CGPoint(x: x, y: y)
                if path.contains(p) { out.append(p) }
                x += 18
            }
            y += 18
        }
        return out
    }

    /// `finger`: loc is where her finger is, and the spatula works above it (see `FingerLift`).
    private func spread(at finger: CGPoint, lifted: Bool = false) {
        let stageTop = KStage.center.y - KStage.size / 2
        let stageLeft = KStage.center.x - KStage.size / 2
        let loc = lifted ? FingerLift.point(finger, top: -stageTop, bottom: DesignCanvas<EmptyView>.designHeight - stageTop) : finger
        tool = CGPoint(x: stageLeft + loc.x, y: stageTop + loc.y)
        toolFinger = lifted ? CGPoint(x: stageLeft + finger.x, y: stageTop + finger.y) : nil
        let p = CGPoint(x: loc.x / KStage.k, y: loc.y / KStage.k)
        if !dragging {
            dragging = true
            strokes.append([p])
            record(p, newStroke: true)
        } else {
            guard let l = strokes.last?.last else { return }
            let d = hypot(p.x - l.x, p.y - l.y)
            guard d > 9 else { return }
            strokes[strokes.count - 1].append(p)
            record(p, newStroke: false)
            smearAcc += d
            if smearAcc > 200 {
                smearAcc = 0
                BakerySound.shared.play(.smear, volume: 0.8)
                Sound.shared.tap()
            }
        }
        guard !full else { return }
        let r = FrostStepView.brush
        for (i, s) in samples.enumerated() where !covered.contains(i) {
            if hypot(s.x - p.x, s.y - p.y) < r { covered.insert(i) }
        }
        if !samples.isEmpty && Double(covered.count) / Double(samples.count) > 0.72 { completeSpread() }
    }

    /// Keeps the spatula marks in the treat, so they stay on the treat after this step.
    private func record(_ p: CGPoint, newStroke: Bool) {
        guard swooshNumberCount < FrostStepView.maxSwooshNumbers else { return }
        var sw = treat.swoosh ?? []
        if newStroke || sw.isEmpty { sw.append([]) }
        sw[sw.count - 1] += [Int(p.x.rounded()), Int(p.y.rounded())]
        swooshNumberCount += 2
        treat.swoosh = sw
    }

    private func completeSpread() {
        treat.spreadFinished = true
        full = true
        burst += 1
        BakerySound.shared.play(.magic)
        Sound.shared.tap()
        bounceOnce($squish)
        withAnimation(.spring()) { done = true }
    }

    /// The big blob of frosting dropped on top, getting smaller as it's spread out.
    static func drawDollop(on t: Treat, k: CGFloat, color: RGB, in g: GraphicsContext) {
        let s = 0.3 + 0.7 * k
        var d = g
        if t.kind == .bungeoppang {
            d.translateBy(x: 300 + 8 * (1 - k), y: 332)
            d.scaleBy(x: s * 0.85, y: s * 0.85)
        } else {
            let n = max(1, min(3, t.tiers))
            let tier = BakeryArt.shared.tiers[n - 1]
            d.translateBy(x: 300 + 10 * (1 - k), y: tier.t - 4)
            d.scaleBy(x: s * min(1, tier.hw / 110), y: s)
        }
        var blob = Path()
        blob.move(to: CGPoint(x: -62, y: 6))
        blob.addCurve(to: CGPoint(x: -30, y: -30), control1: CGPoint(x: -72, y: -14), control2: CGPoint(x: -52, y: -30))
        blob.addCurve(to: CGPoint(x: 4, y: -60), control1: CGPoint(x: -24, y: -50), control2: CGPoint(x: -10, y: -62))
        blob.addCurve(to: CGPoint(x: 34, y: -28), control1: CGPoint(x: 22, y: -58), control2: CGPoint(x: 30, y: -42))
        blob.addCurve(to: CGPoint(x: 62, y: 6), control1: CGPoint(x: 56, y: -28), control2: CGPoint(x: 72, y: -10))
        blob.addCurve(to: CGPoint(x: -62, y: 6), control1: CGPoint(x: 40, y: 22), control2: CGPoint(x: -40, y: 22))
        blob.closeSubpath()
        d.fill(blob, with: .color(color.color))
        d.stroke(blob, with: .color(Shades.outline(color).color), lineWidth: 4)
        var fold = Path()
        fold.move(to: CGPoint(x: -46, y: -4))
        fold.addQuadCurve(to: CGPoint(x: 42, y: -8), control: CGPoint(x: 0, y: 10))
        fold.move(to: CGPoint(x: -24, y: -32))
        fold.addQuadCurve(to: CGPoint(x: 24, y: -30), control: CGPoint(x: 2, y: -20))
        d.stroke(fold, with: .color(Shades.shade(color).color), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
        var shine = d
        shine.opacity = 0.65
        shine.fill(Path(ellipseIn: CGRect(x: -36, y: -40, width: 18, height: 9)), with: .color(.white))
        shine.fill(Path(ellipseIn: CGRect(x: -6, y: -56, width: 9, height: 6)), with: .color(.white))
    }

    // MARK: Cupcake: hold to pipe rings around

    private var cupcakeStage: some View {
        TimelineView(.animation(minimumInterval: nil, paused: pipeAt == nil)) { tl in
            let f: CGFloat = frozenPipe ?? (pipeAt.map { CGFloat(min(1, tl.date.timeIntervalSince($0) / FrostStepView.pipeTime)) } ?? 0)
            let piping = pipeAt != nil && treat.frostStage < 3
            let t = tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1000)
            ZStack {
                TreatView(treat: treat, pipe: piping ? f : 0)
                    .frame(width: KStage.size, height: KStage.size)
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 0)
                        .onChanged { _ in
                            if !holding {
                                holding = true
                                if pipeAt == nil { pipeRing() }
                            }
                        }
                        .onEnded { _ in holding = false })
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Pipe a frosting ring")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { if pipeAt == nil { pipeRing() } }
                    .scaleEffect(x: squish ? 1.07 : 1, y: squish ? 0.93 : 1, anchor: .bottom)
                    .position(KStage.center)
                if piping {
                    let n = KStage.design(Piping.nozzle(style: treat.frostStyle, stage: treat.frostStage + 1, f: f))
                    let sq = CGFloat(sin(t * 18))
                    Sprite("pipingbag", color: TreatPainter.frosting(treat.frosting ?? 0), box: Box.thing)
                        .frame(width: 150, height: 150)
                        .scaleEffect(x: 1 + 0.05 * sq, y: 1 - 0.04 * sq)
                        .rotationEffect(.degrees(-20))
                        .position(x: n.x + 30, y: n.y - 72)
                        .allowsHitTesting(false)
                } else if !done || (holding && treat.frostStage >= 3) {
                    Sprite("pipingbag", color: TreatPainter.frosting(treat.frosting ?? 0), box: Box.thing)
                        .frame(width: 130, height: 130)
                        .rotationEffect(.degrees(-20))
                        .offset(x: hint ? 70 : -70, y: hint ? -10 : 10)
                        .position(x: KStage.center.x + 40, y: KStage.center.y - 190)
                        .opacity(0.9)
                        .allowsHitTesting(false)
                        .onAppear { guard !reduceMotion else { return }; withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { hint = true } }
                }
            }
        }
    }

    private func pipeRing() {
        guard treat.frostStage < 3 else {
            Sound.shared.play(.boing, volume: 0.5)
            bounceOnce($squish)
            return
        }
        pipeAt = Date()
        pipeToken += 1
        let token = pipeToken
        BakerySound.shared.play(.squeeze)
        Sound.shared.tap()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            if token == pipeToken { BakerySound.shared.play(.squeeze, volume: 0.7) }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + FrostStepView.pipeTime) {
            guard token == pipeToken else { return }
            treat.frostStage += 1
            pipeAt = nil
            bounceOnce($squish)
            if treat.frostStage == 3 {
                burst += 1
                Sound.shared.play(.sparkle, volume: 0.8)
            }
            withAnimation(.spring()) { done = true }
            if holding && treat.frostStage < 3 { pipeRing() }
        }
    }

    // MARK: Picking

    @ViewBuilder private var picker: some View {
        if treat.kind == .cupcake {
            ForEach(Array(BakeryPalette.frostStyles.enumerated()), id: \.offset) { i, style in
                PickPlate(selected: treat.frostStyle == style, size: 110, tap: { pickStyle(style) }) {
                    TreatView(treat: { var t = treat; t.frostStyle = style; t.frostStage = 3; t.toppings = []; return t }(), plate: false)
                        .padding(8)
                }
                .accessibilityLabel(Text(style + " frosting"))
                .position(x: 720 + CGFloat(i) * 122, y: 190)
            }
        } else if treat.kind == .cake {
            // Classic Drip Cake vs Korean Strawberry Fresh-Cream Cake
            PickPlate(selected: treat.freshCreamCrown != true, size: 110, tap: { pickCakeCrown(false) }) {
                TreatView(treat: { var t = treat; t.freshCreamCrown = false; t.frosting = treat.frosting ?? 2; t.toppings = []; return t }(), plate: false)
                    .padding(10)
            }
            .accessibilityLabel("Classic drip cake")
            .position(x: 778, y: 186)

            PickPlate(selected: treat.freshCreamCrown == true, size: 110, tap: { pickCakeCrown(true) }) {
                TreatView(treat: { var t = treat; t.freshCreamCrown = true; t.frosting = 0; t.toppings = []; return t }(), plate: false)
                    .padding(10)
            }
            .accessibilityLabel("Strawberry fresh cream crown")
            .position(x: 906, y: 186)
        }
        let y0: CGFloat = (treat.kind == .cupcake || treat.kind == .cake) ? 330 : 240
        ForEach(0..<BakeryPalette.frostings.count, id: \.self) { i in
            PickPlate(selected: treat.frosting == i, size: 92, tap: { pickColor(i) }) {
                Sprite("top_cream", color: BakeryPalette.frostings[i], box: Box.topping).padding(10)
            }
            .accessibilityLabel(Text(BakeryPalette.frostingNames[i] + " frosting"))
            .wanted(treat.frosting == nil && !done && order?.frosting == i)
            .position(gridSpot(i, cols: 3, x0: 720, y0: y0, dx: 122, dy: 112))
        }
    }

    static func applyCakeCrown(_ freshCream: Bool, to treat: inout Treat) {
        treat.freshCreamCrown = freshCream
        if freshCream && treat.frosting == nil {
            treat.frosting = 0
        }
    }

    private func pickCakeCrown(_ freshCream: Bool) {
        Sound.shared.play(.sparkle, volume: 0.55)
        Sound.shared.tap()
        withAnimation(.spring(response: 0.32, dampingFraction: 0.65)) {
            Self.applyCakeCrown(freshCream, to: &treat)
        }
        if full { burst += 1 }
    }

    private func pickColor(_ i: Int) {
        Sound.shared.play(.pop, volume: 0.7)
        Sound.shared.tap()
        withAnimation(.easeInOut(duration: 0.25)) { treat.frosting = i }
        if full || treat.frostStage > 0 { burst += 1 }
    }

    private func pickStyle(_ s: String) {
        Sound.shared.play(.pop, volume: 0.7)
        Sound.shared.tap()
        withAnimation(.spring(response: 0.3)) { treat.frostStyle = s }
        if treat.frostStage > 0 { bounceOnce($squish) }
    }

    /// Screenshot hooks (-bakeryDemo spread | pipe).
    private func demo() {
        switch KitchenDemo.mode {
        case "spread" where treat.kind == .cake:
            let n = max(1, min(3, treat.tiers))
            let k = KStage.k
            for i in (0..<n).reversed() {
                let g = BakeryArt.shared.tiers[i]
                for row in 0..<3 {
                    let y = g.t - g.ry * 0.5 + CGFloat(row) * (g.b - g.t + g.ry) / 3
                    dragging = false
                    let steps = 9
                    for s in 0...steps {
                        let x = 300 - g.hw * 0.95 + 1.9 * g.hw * CGFloat(s) / CGFloat(steps)
                        let wob = CGFloat(sin(Double(s) * 1.3 + Double(row))) * 8
                        if row == 2 && s > 5 { break }
                        spread(at: CGPoint(x: x * k, y: (y + wob) * k), lifted: false)
                    }
                }
            }
            dragging = false
        case "pipe" where treat.kind == .cupcake:
            treat.frostStage = 1
            pipeAt = Date()
            frozenPipe = 0.62
        default:
            break
        }
    }
}

/// An offset spatula with frosting on its blade. The tip (where the finger is) is at (50, 170) of 220 x 220.
struct Spatula: View {
    /// How much frosting is on the blade, 0...1.
    let load: CGFloat
    let color: RGB

    var body: some View {
        Canvas { ctx, size in
            var g = ctx
            g.scaleBy(x: size.width / 220, y: size.height / 220)
            var h = Path()
            h.move(to: CGPoint(x: 132, y: 88))
            h.addLine(to: CGPoint(x: 196, y: 24))
            g.stroke(h, with: .color(Theme.timberShade), style: StrokeStyle(lineWidth: 26, lineCap: .round))
            g.stroke(h, with: .color(Theme.timber), style: StrokeStyle(lineWidth: 19, lineCap: .round))
            var b = g
            b.translateBy(x: 86, y: 134)
            b.rotate(by: .degrees(-45))
            let blade = RoundedRectangle(cornerRadius: 15, style: .continuous).path(in: CGRect(x: -58, y: -17, width: 110, height: 34))
            b.fill(blade, with: .color(Theme.lilacWash))
            b.stroke(blade, with: .color(Theme.lilacShade), lineWidth: 3)
            b.fill(Path(roundedRect: CGRect(x: 50, y: -12, width: 14, height: 24), cornerRadius: 4),
                   with: .color(Theme.lilacShade))
            if load > 0.05 {
                let w = 22 + 46 * load
                var f = Path()
                f.move(to: CGPoint(x: -56, y: 4))
                f.addCurve(to: CGPoint(x: -56 + w, y: 2), control1: CGPoint(x: -50, y: -14 - 10 * load), control2: CGPoint(x: -56 + w * 0.7, y: -12 - 8 * load))
                f.addCurve(to: CGPoint(x: -56, y: 4), control1: CGPoint(x: -56 + w * 0.6, y: 18), control2: CGPoint(x: -40, y: 16))
                f.closeSubpath()
                b.fill(f, with: .color(color.color))
                b.stroke(f, with: .color(Shades.outline(color).color), lineWidth: 2.5)
            }
        }
    }
}

// MARK: - Decorate

struct DecorateStepView: View {
    @Binding var treat: Treat
    @Binding var done: Bool
    @Environment(\.bakeryOrder) private var order

    @State private var tray = 0
    /// nil = a surprise color for every topping
    @State private var colorPick: Int?
    @State private var born: [UUID: Date] = [:]
    @State private var dropAnimating = false
    @State private var dropToken = 0
    @State private var grabbed: UUID?
    @State private var grabDelta = CGSize.zero
    @State private var previewPoint: CGPoint?
    @State private var dragStart: CGPoint?
    @State private var selected = "top_strawberry"
    @State private var history: [[UUID]] = []
    @State private var bounce = false
    @State private var shaker = false
    @State private var shakerAt = CGPoint.zero
    @State private var trayDragSprite: String?
    @State private var trayDragPos: CGPoint?

    private static let maxToppings = 220

    var body: some View {
        ZStack {
            stage
            if shaker {
                Sprite("shaker", color: Theme.pink.rgbApprox, box: Box.thing)
                    .frame(width: 140, height: 140)
                    .rotationEffect(.degrees(160))
                    .position(shakerAt)
                    .allowsHitTesting(false)
                    .transition(.scale)
            }
            trayPanel
                .position(x: 850, y: 486)
            if let sprite = trayDragSprite, let pos = trayDragPos {
                Group {
                    if sprite.hasPrefix("bit_") {
                        BitsIcon(sprite: sprite)
                    } else {
                        Sprite(sprite, color: BakeryPalette.candy[colorPick ?? 0], box: Box.topping)
                    }
                }
                .frame(width: 84, height: 84)
                .shadow(color: Theme.ink.opacity(0.25), radius: 8, y: 5)
                .position(pos)
                .allowsHitTesting(false)
            }
        }
        .coordinateSpace(name: "decorateRoot")
        .onAppear { done = true }
    }

    // MARK: Stage

    private var stage: some View {
        let t = treat
        let ages = born
        let hide = grabbed
        let preview = previewPoint
        let active = dropAnimating
        return TimelineView(.animation(minimumInterval: 1.0 / 60, paused: !active)) { tl in
            Canvas { ctx, size in
                var g = ctx
                BakeryArt.fit(&g, box: Box.stage, into: size)
                let now = tl.date
                var a: [UUID: Double] = [:]
                if active {
                    for (k, v) in ages { a[k] = now.timeIntervalSince(v) }
                }
                TreatPainter.draw(t, in: g, ages: a, hidden: hide)
                if let id = hide, let tp = t.toppings.first(where: { $0.id == id }) {
                    BakeryArt.shared.draw(tp.sprite, TreatPainter.candy(tp.color), at: preview ?? CGPoint(x: tp.x, y: tp.y),
                                          scale: CGFloat(tp.scale) * 1.15, rotation: tp.rot, in: g)
                }
            }
        }
        .frame(width: KStage.size, height: KStage.size)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged(dragChanged)
            .onEnded(dragEnded))
        .accessibilityChildren {
            ForEach(t.toppings) { piece in
                Button("Move " + piece.sprite.replacingOccurrences(of: "top_", with: "")) {
                    nudge(piece.id, dx: 0, dy: 0)
                }
                .accessibilityHint("Centers this topping. More actions move it in small steps.")
                .accessibilityAction(named: "Move left") { nudge(piece.id, dx: -24, dy: 0) }
                .accessibilityAction(named: "Move right") { nudge(piece.id, dx: 24, dy: 0) }
                .accessibilityAction(named: "Move up") { nudge(piece.id, dx: 0, dy: -24) }
                .accessibilityAction(named: "Move down") { nudge(piece.id, dx: 0, dy: 24) }
                .frame(width: 72, height: 72)
                .position(x: CGFloat(piece.x) * KStage.k, y: CGFloat(piece.y) * KStage.k)
            }
        }
        .scaleEffect(x: bounce ? 1.03 : 1, y: bounce ? 0.97 : 1, anchor: .bottom)
        .position(KStage.center)
    }

    private func triggerDropAnimation() {
        dropAnimating = true
        dropToken += 1
        let token = dropToken
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.95) {
            if dropToken == token {
                dropAnimating = false
                tidyBorn()
            }
        }
    }

    private func stagePoint(_ loc: CGPoint) -> CGPoint { CGPoint(x: loc.x / KStage.k, y: loc.y / KStage.k) }

    private func nudge(_ id: UUID, dx: Double, dy: Double) {
        guard let i = treat.toppings.firstIndex(where: { $0.id == id }) else { return }
        let center = dx == 0 && dy == 0
        treat.toppings[i].x = center ? 300 : min(590, max(10, treat.toppings[i].x + dx))
        treat.toppings[i].y = center ? 300 : min(590, max(10, treat.toppings[i].y + dy))
        Sound.shared.tap()
    }

    private func dragChanged(_ v: DragGesture.Value) {
        let p = stagePoint(v.location)
        if dragStart == nil {
            dragStart = p
            if let hit = hitTest(p), let tp = treat.toppings.first(where: { $0.id == hit }) {
                grabbed = hit
                grabDelta = CGSize(width: tp.x - p.x, height: tp.y - p.y)
                Sound.shared.play(.tap, volume: 0.8)
                Sound.shared.tap()
            }
        }
        if grabbed != nil { previewPoint = liftedPoint(v) }
    }

    // Lift over a fixed travel distance, independent of input sampling rate.
    // Keep drag previews out of the persisted creation until a valid drop.
    private func liftedPoint(_ v: DragGesture.Value) -> CGPoint {
        let p = stagePoint(v.location)
        let design = KStage.design(p)
        let up = FingerLift.offset(design, lift: FingerLift.item, bottom: DesignCanvas<EmptyView>.designHeight)
        let travel = hypot(v.translation.width, v.translation.height)
        let t = min(1, max(0, (travel - 8) / 40))
        let lift = t * t * (3 - 2 * t)
        let dx = grabDelta.width + (up.width / KStage.k - grabDelta.width) * lift
        let dy = grabDelta.height + (up.height / KStage.k - grabDelta.height) * lift
        return CGPoint(x: p.x + dx, y: p.y + dy)
    }

    private func dragEnded(_ v: DragGesture.Value) {
        let p = stagePoint(v.location)
        let moved = hypot(v.translation.width, v.translation.height) > 12
        if let id = grabbed {
            let at = liftedPoint(v)
            if at.x < -10 || at.x > 610 || at.y < -10 || at.y > 610 {
                Sound.shared.play(.boing, volume: 0.38)
            } else if !moved {
                Sound.shared.play(.boing, volume: 0.5)
                born[id] = Date().addingTimeInterval(-0.18)
                triggerDropAnimation()
            } else if let i = treat.toppings.firstIndex(where: { $0.id == id }) {
                treat.toppings[i].x = Double(at.x)
                treat.toppings[i].y = Double(at.y)
                Sound.shared.tap()
                BakerySound.shared.play(.plop, volume: 0.6)
            }
        } else if !moved {
            if selected.hasPrefix("bit_") {
                scatter(selected, around: p, radius: 60, count: 10)
            } else {
                place(selected, at: p)
            }
        }
        previewPoint = nil
        grabbed = nil
        dragStart = nil
    }

    private func hitTest(_ p: CGPoint) -> UUID? {
        for tp in treat.toppings.reversed() {
            let r: CGFloat = (tp.sprite.hasPrefix("bit_") ? 22 : 46) * CGFloat(tp.scale)
            if hypot(CGFloat(tp.x) - p.x, CGFloat(tp.y) - p.y) < r { return tp.id }
        }
        return nil
    }

    // MARK: Adding

    private func colorFor(_ sprite: String) -> Int {
        if let c = colorPick { return c }
        return Int.random(in: 0..<BakeryPalette.candy.count)
    }

    private func place(_ sprite: String, at p: CGPoint) {
        guard treat.toppings.count < DecorateStepView.maxToppings else { return }
        let upright = ["top_candle", "top_cane", "top_lollipop", "top_horn", "top_crown", "top_wafer"].contains(sprite)
        let tp = PlacedTopping(sprite: sprite, x: Double(p.x), y: Double(p.y),
                               rot: upright ? Double.random(in: -6...6) : Double.random(in: -18...18),
                               scale: Double.random(in: 0.92...1.05), color: colorFor(sprite))
        treat.toppings.append(tp)
        born[tp.id] = Date()
        triggerDropAnimation()
        history.append([tp.id])
        Sound.shared.play(.pop, volume: 0.8)
        Sound.shared.tap()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { bounceOnce($bounce) }
        tidyBorn()
    }

    private func scatter(_ sprite: String, around center: CGPoint?, radius: CGFloat, count: Int) {
        var ids: [UUID] = []
        for _ in 0..<count {
            guard treat.toppings.count < DecorateStepView.maxToppings else { break }
            var p: CGPoint
            if let c = center {
                let a = CGFloat.random(in: 0...(2 * .pi)), r = radius * sqrt(CGFloat.random(in: 0...1))
                p = CGPoint(x: c.x + cos(a) * r, y: c.y + sin(a) * r * 0.6)
            } else {
                p = TreatPainter.randomSpot(on: treat)
            }
            let tp = PlacedTopping(sprite: sprite, x: Double(p.x), y: Double(p.y), rot: Double.random(in: 0...360),
                                   scale: Double.random(in: 0.85...1.15),
                                   color: sprite == "bit_curl" ? 0 : colorFor(sprite))
            treat.toppings.append(tp)
            born[tp.id] = Date().addingTimeInterval(-Double.random(in: 0...0.12))
            ids.append(tp.id)
        }
        guard !ids.isEmpty else { return }
        triggerDropAnimation()
        history.append(ids)
        BakerySound.shared.play(.shake)
        Sound.shared.tap()
        shakerAt = KStage.design(CGPoint(x: (center?.x ?? 300) + 30, y: (center?.y ?? TreatPainter.topY(treat)) - 120))
        withAnimation(.spring(response: 0.25)) { shaker = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { withAnimation(.easeOut(duration: 0.2)) { shaker = false } }
        tidyBorn()
    }

    private func tidyBorn() {
        let now = Date()
        born = born.filter { now.timeIntervalSince($0.value) < 1.5 }
    }

    private func tapTray(_ item: String) {
        if item.hasPrefix("*") {
            selected = "bit_" + item.dropFirst()
            scatter(selected, around: nil, radius: 0, count: 20)
        } else {
            selected = "top_" + item
            place(selected, at: TreatPainter.randomSpot(on: treat))
        }
    }

    private func undo() {
        guard let last = history.popLast() else { return }
        Sound.shared.play(.whoosh, volume: 0.6)
        Sound.shared.tap()
        let set = Set(last)
        withAnimation(.easeOut(duration: 0.2)) { treat.toppings.removeAll { set.contains($0.id) } }
    }

    private func clearAll() {
        guard !treat.toppings.isEmpty else { return }
        Sound.shared.play(.whoosh)
        Sound.shared.tap()
        withAnimation(.easeOut(duration: 0.2)) { treat.toppings = [] }
        history = []
        bounceOnce($bounce)
    }

    // MARK: Tray

    private var trayPanel: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                ForEach(Array(BakeryPalette.trays.enumerated()), id: \.offset) { i, t in
                    Button {
                        Sound.shared.play(.flip, volume: 0.7)
                        Sound.shared.tap()
                        tray = i
                    } label: {
                        Group {
                            if t.icon.hasPrefix("bit_") { BitsIcon(sprite: t.icon) } else { Sprite(t.icon, color: BakeryPalette.candy[0], box: Box.topping) }
                        }
                        .padding(9)
                        .frame(width: 56, height: 56)
                        .background(Circle().fill(tray == i ? Theme.blush : Color(hex: 0xFFF7F2)))
                        .overlay(Circle().stroke(tray == i ? Theme.pink : .clear, lineWidth: 4))
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel(Text(BakeryPalette.trayNames[i]))
                    .accessibilityAddTraits(tray == i ? .isSelected : [])
                    .wanted(order.map { o in
                        i != tray && !treat.toppings.contains { $0.sprite == o.topping }
                            && t.items.contains { "top_" + $0 == o.topping }
                    } ?? false, size: 24, out: 4)
                }
            }
            ScrollView(.vertical, showsIndicators: false) {
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(86), spacing: 10), count: 3), spacing: 10) {
                    ForEach(BakeryPalette.trays[min(tray, BakeryPalette.trays.count - 1)].items, id: \.self) { item in
                        let sprite = item.hasPrefix("*") ? "bit_" + item.dropFirst() : "top_" + item
                        Button { tapTray(item) } label: {
                            Group {
                                if item.hasPrefix("*") { BitsIcon(sprite: sprite) }
                                else { Sprite(sprite, color: BakeryPalette.candy[colorPick ?? 0], box: Box.topping) }
                            }
                            .padding(10)
                            .frame(width: 86, height: 86)
                            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color(hex: 0xFFF7F2)))
                            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .stroke(selected == sprite ? Theme.pink : Theme.blush, lineWidth: selected == sprite ? 5 : 3))
                        }
                        .buttonStyle(Squish())
                        .accessibilityLabel(Text("Add " + item.replacingOccurrences(of: "*", with: "")))
                        .accessibilityAddTraits(selected == sprite ? .isSelected : [])
                        .wanted(order?.topping == sprite && !treat.toppings.contains { $0.sprite == sprite }, size: 30, out: 0)
                        .simultaneousGesture(
                            DragGesture(minimumDistance: 12, coordinateSpace: .named("decorateRoot"))
                                .onChanged { v in
                                    if trayDragSprite == nil {
                                        guard v.translation.width < -14,
                                              abs(v.translation.width) > abs(v.translation.height) * 0.7 else { return }
                                        trayDragSprite = sprite
                                        selected = sprite
                                        Sound.shared.tap()
                                    }
                                    guard trayDragSprite == sprite else { return }
                                    trayDragPos = FingerLift.point(v.location, lift: FingerLift.item, bottom: 834, width: 1024)
                                }
                                .onEnded { v in
                                    guard trayDragSprite == sprite else { return }
                                    let lifted = FingerLift.point(v.location, lift: FingerLift.item, bottom: 834, width: 1024)
                                    trayDragSprite = nil
                                    trayDragPos = nil
                                    let stageOrigin = CGPoint(x: KStage.center.x - KStage.size / 2, y: KStage.center.y - KStage.size / 2)
                                    let sp = CGPoint(x: (lifted.x - stageOrigin.x) / KStage.k, y: (lifted.y - stageOrigin.y) / KStage.k)
                                    if sp.x >= 0 && sp.x <= 600 && sp.y >= 0 && sp.y <= 600 {
                                        if sprite.hasPrefix("bit_") {
                                            scatter(sprite, around: sp, radius: 60, count: 12)
                                        } else {
                                            place(sprite, at: sp)
                                        }
                                    }
                                }
                        )
                    }
                }
                .padding(.vertical, 6)
            }
            .frame(height: tray == 0 ? 465 : 368)
            .scrollDisabled(trayDragSprite != nil)

            if tray != 0 {
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(42), spacing: 7), count: 6), spacing: 7) {
                    Button { Sound.shared.play(.sparkle, volume: 0.5); colorPick = nil } label: {
                        Circle()
                            .fill(AngularGradient(colors: [Theme.pink, Theme.lemon, Theme.mint, Theme.sky, Theme.lilac, Theme.pink], center: .center))
                            .frame(width: 42, height: 42)
                            .overlay(Circle().stroke(colorPick == nil ? Theme.ink : .white, lineWidth: 3))
                    }
                    .accessibilityLabel("Surprise colors")
                    .accessibilityAddTraits(colorPick == nil ? .isSelected : [])
                    ForEach(0..<min(11, BakeryPalette.candy.count), id: \.self) { i in
                        Button { Sound.shared.play(.tap); colorPick = i } label: {
                            Circle().fill(BakeryPalette.candy[i].color)
                                .frame(width: 42, height: 42)
                                .overlay(Circle().stroke(colorPick == i ? Theme.ink : Theme.blush, lineWidth: 3))
                        }
                        .accessibilityLabel(Text(BakeryPalette.candyNames[i]))
                        .accessibilityAddTraits(colorPick == i ? .isSelected : [])
                    }
                }
            }
            HStack(spacing: 20) {
                RoundButton(symbol: "arrow.uturn.backward", tint: Theme.lilac, size: 64) { undo() }
                    .accessibilityLabel("Undo most recent topping")
                    .disabled(history.isEmpty)
                ProtectedResetButton(
                    symbol: "trash.fill",
                    tint: Theme.pink,
                    size: 64,
                    requiresConfirm: !treat.toppings.isEmpty,
                    accessibilityLabel: "Clear Toppings"
                ) { clearAll() }
            }
        }
        .padding(16)
        .frame(width: 330, height: 690)
        .background(RoundedRectangle(cornerRadius: 40, style: .continuous).fill(Theme.cream.opacity(0.96)))
        .overlay(RoundedRectangle(cornerRadius: 40, style: .continuous).stroke(Theme.ledge, lineWidth: 3))
        .paperLedge()
    }
}

/// A little cluster of sprinkles for the tray.
struct BitsIcon: View {
    let sprite: String
    var body: some View {
        Canvas { ctx, size in
            var g = ctx
            BakeryArt.fit(&g, box: CGRect(x: -40, y: -40, width: 80, height: 80), into: size)
            let spots: [(CGFloat, CGFloat, Double)] = [(-22, -18, 20), (8, -24, 110), (24, 2, 60), (-6, 2, 150),
                                                        (-26, 16, 80), (10, 22, 30), (28, -22, 170), (-12, -30, 45)]
            for (i, s) in spots.enumerated() {
                BakeryArt.shared.draw(sprite, BakeryPalette.candy[(i * 5) % BakeryPalette.candy.count],
                                      at: CGPoint(x: s.0, y: s.1), scale: 1.2, rotation: s.2, in: g)
            }
        }
    }
}

extension Color {
    /// Rough RGB for tinting a sprite with a theme color.
    var rgbApprox: RGB {
        let u = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        u.getRed(&r, green: &g, blue: &b, alpha: &a)
        return RGB(Double(r), Double(g), Double(b))
    }
}
