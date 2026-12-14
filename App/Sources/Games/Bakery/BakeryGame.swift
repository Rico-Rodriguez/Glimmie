import SwiftUI

// MARK: - Bakery (a game in the drawer)
//
// A sweet shop. Cute animal customers come to the counter dreaming of a treat. She bakes cakes,
// cupcakes, and bungeoppang (add the ingredients, pick a flavor, stir, pour, bake, frost),
// decorates with 37 toppings and five kinds of sprinkles, then serves it and the customer gobbles it up.
// Every flavor, color and topping is open. No voice, no words to read.
//
// Art: tools/bakery/build.py -> App/Resources/Games/Bakery/bakery.json. Sounds: tools/bakery/sounds.py.

enum BakeryGame {
    static let entry = GameEntry(
        id: "bakery",
        title: "Bakery",
        tint: Color(hex: 0xF2A45A),
        icon: { AnyView(TreatView(treat: .tile, plate: false, box: CGRect(x: 150, y: 150, width: 300, height: 395))) },
        play: { exit in AnyView(BakeryGameView(exit: exit)) },
        stickers: BakeryFind.stickers
    )
}

struct BakeryGameView: View {
    let exit: () -> Void
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var store = BakeryStore()
    @State private var parked = false
    @State private var making: Treat?
    @State private var ready: Treat?
    @State private var fromShowcase = false
    @State private var startStep = 0
    @State private var kitchenProgress = BakeryKitchenProgress()
    @State private var order = BakeryOrder.random(customer: Int.random(in: 0..<BakeryPalette.customers.count))

    var body: some View {
        ZStack {
            ShopView(
                store: store,
                ready: $ready,
                order: $order,
                fromShowcase: $fromShowcase,
                isActive: making == nil || parked,
                parkedTreat: parked ? making : nil,
                resume: { parked = false },
                discard: {
                    making = nil
                    parked = false
                    saveCounter()
                },
                exit: exit
            ) { kind in
                guard TreatKind.kitchenCases.contains(kind) else { return }
                BakerySound.shared.play(.plop)
                Sound.shared.tap()
                if parked { parked = false; return }
                startStep = 0
                kitchenProgress = BakeryKitchenProgress()
                fromShowcase = false
                withAnimation(.easeInOut(duration: 0.35)) { making = Treat(kind: kind) }
            }
            .opacity(making == nil || parked ? 1 : 0)
            .animation(nil, value: making == nil || parked)
            .allowsHitTesting(making == nil || parked)
            .accessibilityHidden(making != nil && !parked)

            if let t = making {
                KitchenView(treat: Binding(get: { making ?? t }, set: { making = $0 }), order: order, step: $startStep,
                            progress: $kitchenProgress,
                            onDone: { finished in
                                withAnimation(.easeInOut(duration: 0.35)) {
                                    fromShowcase = false
                                    ready = finished
                                    making = nil
                                    parked = false
                                    saveCounter()
                                }
                            },
                            onShop: { parked = true; saveCounter() })
                    .opacity(parked ? 0 : 1)
                    .animation(nil, value: parked)
                    .allowsHitTesting(!parked)
                    .accessibilityHidden(parked)
                    .transition(.identity)
                    .zIndex(2)
            }
        }
        .onAppear {
            if let draft = store.draft {
                order = draft.order
                startStep = max(0, min(3, draft.step))
                kitchenProgress = draft.progress ?? BakeryKitchenProgress()
                if draft.readyToServe == true { ready = draft.treat }
                else { making = draft.treat; parked = true }
            }
            applyLaunchArguments()
        }
        .onChange(of: kitchenProgress) { _ in saveCounter() }
        .onChange(of: making) { _ in saveCounter() }
        .onChange(of: startStep) { _ in saveCounter() }
        .onChange(of: ready) { _ in saveCounter() }
        .onChange(of: scenePhase) { phase in
            if phase != .active { saveCounter() }
        }
        .onDisappear { saveCounter() }
    }

    private func saveCounter() {
        if let making {
            store.draft = BakeryDraft(treat: making, order: order, step: startStep, progress: kitchenProgress)
        } else if let ready, !fromShowcase {
            store.draft = BakeryDraft(treat: ready, order: order, step: 3, progress: kitchenProgress, readyToServe: true)
        } else {
            store.draft = nil
        }
        store.save()
    }

    /// Simulator screenshot hooks: -bakeryDecorate <cake|cupcake|bungeoppang>, -bakeryServe, -bakeryStep <n>.
    private func applyLaunchArguments() {
        let args = ProcessInfo.processInfo.arguments
        if args.contains(where: { $0.hasPrefix("-bakery") }) { order = BakeryOrder.random(customer: 2, seed: 11) }
        if let i = args.firstIndex(of: "-bakeryDecorate"), i + 1 < args.count,
           let k = TreatKind(rawValue: args[i + 1]), TreatKind.kitchenCases.contains(k) {
            startStep = 3
            making = Treat.sample(k, seed: 5)
        }
        if let i = args.firstIndex(of: "-bakeryStep"), i + 2 < args.count,
           let k = TreatKind(rawValue: args[i + 1]), TreatKind.kitchenCases.contains(k), let n = Int(args[i + 2]) {
            startStep = max(0, min(n, 3))
            var t = Treat(kind: k)
            if n > 0 { t = Treat.sample(k, seed: 2); t.toppings = []; if k == .cake || k == .bungeoppang { t.frosting = nil }; if k == .cupcake { t.frostStage = 0 } }
            making = t
        }
        if args.contains("-bakeryServe") { ready = Treat.sample(.cake, seed: 9) }
        if args.contains("-bakeryRated") {
            // the exact order, served: three stars
            ready = order.picture
            ShopView.demoServe = true
            Coins.shared.demo = true
        }
    }
}

// MARK: - The shop

struct ShopView: View {
    @ScaledMetric(relativeTo: .headline) private var heartPointSize: CGFloat = 22
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject var store: BakeryStore
    @Binding var ready: Treat?
    @Binding var order: BakeryOrder
    @Binding var fromShowcase: Bool
    let isActive: Bool
    let parkedTreat: Treat?
    let resume: () -> Void
    let discard: () -> Void
    let exit: () -> Void
    let make: (TreatKind) -> Void

    private enum Phase { case arriving, waiting, eating, happy, leaving }
    @State private var phase: Phase = .arriving
    /// The treat just served and its stars (shown while the customer is happy).
    @State private var rated: (treat: Treat, stars: Int)?
    @State private var inFlight: Treat?
    /// Screenshot hook (-bakeryRated): serve the ready treat right away and stay.
    static var demoServe = false

    private var customer: Int { order.customer }
    private var wish: TreatKind { order.kind }
    @State private var custX: CGFloat = 900
    @State private var eyes = "open"
    @State private var mouth = "smile"
    @State private var bob = false
    @State private var bites = 0
    @State private var treatLift = false
    @State private var hearts = 0
    @State private var jarBounce = false
    @State private var showCase = false
    @State private var showStickers = false
    @State private var burst = 0
    @State private var nextCustomerWork: DispatchWorkItem?
    @State private var servingID: UUID?
    @State private var servingSaveFailed = false

    var body: some View {
        ZStack {
            ShopBackground()
            DesignCanvas {
                ZStack {
                    customerLayer
                    counterLayer
                    topBar
                    StickerToast(game: BakeryStore.game, target: GameChromeLayout.stickerTarget)
                }
                .frame(width: 1024, height: 834)
                .coinPurse(game: "bakery")
                .accessibilityHidden(showStickers || showCase)
            }
            if showCase {
                TreatCase(store: store, canServe: phase == .waiting && parkedTreat == nil && ready == nil, close: { withAnimation(.spring(response: 0.4)) { showCase = false } }) { t in
                    withAnimation(.spring(response: 0.4)) { showCase = false }
                    if phase == .waiting && parkedTreat == nil {
                        BakerySound.shared.play(.magic)
                        bites = 0
                        treatLift = false
                        fromShowcase = true
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { ready = t }
                    }
                }
                .transition(.identity)
                .zIndex(3)
            }
            if showStickers {
                StickerBookView(game: BakeryStore.game) {
                    withAnimation(.spring(response: 0.35)) { showStickers = false }
                }
                .transition(.identity)
                .zIndex(4)
            }
        }
        .onAppear {
            if !ShopView.demoServe { store.reconcileSales() }
            if phase == .arriving { arrive() }
            if ShopView.demoServe { DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) { serve() } }
        }
        .onDisappear {
            cancelScheduledTransitions()
        }
        .alert("Could not save this treat", isPresented: $servingSaveFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your treat is still on the counter. Check device space and ring the bell again.")
        }
        .task { await blinkLoop() }
    }

    // MARK: Layers

    private var customerLayer: some View {
        ZStack {
            // The pinned picture is the wish, not a second bell or resume button.
            if phase == .waiting || phase == .happy {
                Group {
                    if phase == .happy, let result = rated {
                        RoomPictureShelf(label: "Next bakery customer", width: 144, height: 104,
                                         isNext: true, action: { if !ShopView.demoServe { leave() } }) {
                            StarRating(filled: result.stars, size: 31)
                        }
                    } else {
                        TreatView(treat: order.picture, plate: false)
                            .frame(width: 104, height: 104)
                            .background(Theme.cream, in: RoundedRectangle(cornerRadius: 20))
                            .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Theme.ink, lineWidth: 3))
                            .paperLedge(Theme.ledge, depth: 4)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(Text(order.spokenWish))
                            .allowsHitTesting(false)
                    }
                }
                .position(x: 765, y: 252)
                .accessibilityIdentifier("bakery.orderShelf")
            }
            BakeryCustomerSprite(name: BakeryPalette.customers[customer], eyes: eyes, mouth: mouth)
            .frame(width: 360, height: 396)
            .offset(y: bob ? -6 : 4)
            .position(x: 452 + custX, y: 366)
            .onTapGesture { tickle() }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Tickle the customer")
            .accessibilityHidden(phase != .waiting)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { tickle() }
            // floating hearts track the customer cleanly
            ForEach(0..<hearts, id: \.self) { i in
                FloatingHeart(index: i).position(x: 470 + custX, y: 260)
            }
        }
    }

    private var counterLayer: some View {
        ZStack {
            if BakeryFlat.isAvailable {
                Canvas { ctx, _ in
                    ctx.translateBy(x: 788, y: 540)
                    let shop = Bakehouse(g: ctx)
                    shop.counter()
                    shop.oval(452 + custX, 5, 111, 13, Theme.cocoa.opacity(0.15))
                    if ready != nil || inFlight != nil {
                        shop.oval(470, 63, 135, 17, Theme.cocoa.opacity(0.22))
                        shop.oval(750, 65, 78, 11, Theme.cocoa.opacity(0.22))
                    }
                }
                .frame(width: 2600, height: 834)
                .position(x: 512, y: 417)
                .allowsHitTesting(false)
            } else {
                Counter()
                    .frame(width: 2400, height: 260)
                    .position(x: 512, y: 704)
            }
            if let t = ready ?? inFlight {
                // Preserve the plate's contact with the counter after seating
                // the fish. Its picture is a 330 pt copy of the 600 pt stage.
                let dishLift = t.kind == .bungeoppang ? BungeoppangArt.plateOffset * 330 / Box.stage.height : 0
                let restY: CGFloat = BakeryFlat.isAvailable ? 451 : 520
                ZStack {
                    TreatView(treat: t, bites: bites)
                        .frame(width: 330, height: 330)
                    SparkleBurst(colors: [.white, Theme.lemon, Theme.pink], count: 14, radius: 190).id(burst)
                }
                .scaleEffect(treatLift ? 0.86 : 1)
                .position(x: 470, y: treatLift ? 414 : restY - dishLift)
                .allowsHitTesting(false)
                .transition(.identity)
                if phase == .waiting {
                    Button(action: serve) {
                        Sprite("bell", box: Box.thing)
                            .frame(width: 152, height: 152)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel("Ring the bell to serve")
                    .accessibilityIdentifier("bakery.counterBell")
                    .position(x: 750, y: BakeryFlat.isAvailable ? 541 : 600)
                }
            } else if let parkedTreat, phase == .waiting {
                HStack(spacing: 20) {
                    Button(action: resume) {
                        TreatView(treat: parkedTreat)
                            .frame(width: 190, height: 150)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 62))
                            .overlay(alignment: .bottomTrailing) {
                                ChromeIcon(name: "play.circle.fill", size: 38).foregroundStyle(Theme.mint)
                            }
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel("Continue baking")
                    ProtectedResetButton(symbol: "trash.fill", size: 52, requiresConfirm: true, accessibilityLabel: "Clear counter", action: discard)
                }
                .position(x: 510, y: 652)
            } else if phase == .waiting {
                HStack(spacing: 34) {
                    MakeButton(kind: .cake, wished: wish == .cake) { startMaking(.cake) }
                    MakeButton(kind: .cupcake, wished: wish == .cupcake) { startMaking(.cupcake) }
                    MakeButton(kind: .bungeoppang, wished: wish == .bungeoppang) { startMaking(.bungeoppang) }
                }
                .position(x: 512, y: 685)
            }
        }
    }

    private var topBar: some View {
        HStack(spacing: 14) {
            HomeButton(size: GameChromeLayout.buttonSize) { store.save(); exit() }
            StickerBookButton(game: BakeryStore.game, size: GameChromeLayout.buttonSize) {
                withAnimation(.spring(response: 0.35)) { showStickers = true }
            }
            Spacer()
            CoinCounter(game: "bakery", height: GameChromeLayout.buttonSize)
            ZStack(alignment: .bottomTrailing) {
                Sprite("heartjar", box: Box.thing).frame(width: 78, height: 78)
                Text("\(store.hearts)")
                    .font(.system(size: min(34, heartPointSize), weight: .heavy, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.4)
                .frame(maxWidth: 80)
                    .foregroundStyle(Theme.ink)
                    .accessibilityLabel("Hearts: \(store.hearts)")
                    .padding(.horizontal, 9).padding(.vertical, 2)
                    .background(Capsule().fill(Theme.cream))
                    .offset(x: 8, y: 4)
            }
            .scaleEffect(jarBounce ? 1.3 : 1)
            RoundButton(symbol: "square.grid.2x2.fill", tint: Theme.mintShade, size: GameChromeLayout.buttonSize) {
                Sound.shared.play(.whoosh)
                withAnimation(.spring(response: 0.4)) { showCase = true }
            }
            .accessibilityLabel("Treat Case")
        }
        .padding(.horizontal, 22)
        .padding(.top, 18)
        .frame(maxHeight: .infinity, alignment: .top)
    }

    // MARK: Story

    private func cancelScheduledTransitions() {
        nextCustomerWork?.cancel()
        nextCustomerWork = nil
        servingID = nil
    }

    private func startMaking(_ kind: TreatKind) {
        guard phase == .waiting, ready == nil else { return }
        cancelScheduledTransitions()
        make(kind)
    }

    private func arrive() {
        cancelScheduledTransitions()
        custX = 900
        eyes = "open"; mouth = "smile"; bites = 0; treatLift = false
        BakerySound.shared.play(.doorbell, volume: 0.7)
        withAnimation(.spring(response: 0.9, dampingFraction: 0.75)) { custX = 0 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) { phase = .waiting }
            Sound.shared.play(.bubble, volume: 0.6)
        }
    }

    private func tickle() {
        if phase == .happy {
            leave()
            return
        }
        guard phase == .waiting else { return }
        Sound.shared.play(.boing, volume: 0.7)
        Sound.shared.tap()
        eyes = "happy"; mouth = "open"
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            if phase == .waiting { eyes = "open"; mouth = "smile" }
        }
    }

    private func serve() {
        guard let t = ready, phase == .waiting else { return }
        cancelScheduledTransitions()
        let stars = order.stars(for: t)
        if !fromShowcase && !ShopView.demoServe {
            guard store.recordCounterSale(t, stars: stars) else {
                servingSaveFailed = true
                return
            }
        }
        inFlight = t
        ready = nil
        fromShowcase = false
        phase = .eating
        let serving = UUID()
        servingID = serving
        Sound.shared.play(.whoosh, volume: 0.6)
        withAnimation(.easeInOut(duration: 0.4)) { treatLift = true }
        eyes = "happy"; mouth = "open"
        for k in 1...3 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25 + Double(k) * 0.55) {
                guard servingID == serving, phase == .eating, isActive else { return }
                if scenePhase == .active && !showStickers && !showCase {
                    BakerySound.shared.play(.nom)
                    Sound.shared.tap()
                }
                mouth = "chew"
                withAnimation(.easeOut(duration: 0.12)) { bites = k }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    guard servingID == serving, phase == .eating else { return }
                    mouth = "open"
                }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            guard servingID == serving, phase == .eating, isActive else { return }
            servingID = nil
            let matched = stars == 3
            withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                rated = (t, stars)
                phase = .happy
            }
            eyes = matched ? "star" : "happy"
            mouth = "open"
            withAnimation(.easeOut(duration: 0.25)) { inFlight = nil }
            if scenePhase == .active && !showStickers && !showCase && isActive {
                BakerySound.shared.play(.yay, volume: 0.72)
            }
            hearts = reduceMotion ? 0 : 2 + stars * 2
            if !reduceMotion {
                withAnimation(.spring(response: 0.25, dampingFraction: 0.72)) { jarBounce = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.72)) { jarBounce = false }
                }
            }
        }
        // The celebration stays visible until the child calls the next customer.
    }

    private func leave() {
        guard phase == .happy else { return }
        cancelScheduledTransitions()
        withAnimation(.easeOut(duration: 0.25)) { phase = .leaving }
        hearts = 0
        Sound.shared.play(.whoosh, volume: 0.5)
        withAnimation(.easeIn(duration: 0.6)) { custX = -1000 }
        let nextWork = DispatchWorkItem {
            var next = Int.random(in: 0..<BakeryPalette.customers.count)
            if next == customer { next = (next + 1) % BakeryPalette.customers.count }
            order = BakeryOrder.random(customer: next)
            rated = nil
            phase = .arriving
            arrive()
        }
        nextCustomerWork = nextWork
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.85, execute: nextWork)
    }

    private func blinkLoop() async {
        guard !reduceMotion else { return }
        withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { bob = true }
        while !Task.isCancelled {
            try? await Task.sleep(nanoseconds: UInt64(Double.random(in: 2.2...4.2) * 1_000_000_000))
            if eyes == "open" {
                eyes = "blink"
                try? await Task.sleep(nanoseconds: 140_000_000)
                if eyes == "blink" { eyes = "open" }
            }
        }
    }
}

private struct MakeButton: View {
    let kind: TreatKind
    let wished: Bool
    let tap: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var wiggle = false

    var body: some View {
        let seed = kind == .cake ? 4 : kind == .cupcake ? 7 : kind == .bungeoppang ? 9 : 12
        Button(action: tap) {
            TreatView(treat: Treat.sample(kind, seed: seed), plate: false)
                .padding(12)
                .frame(width: 190, height: 190)
                .background(Circle().fill(.white))
                .overlay(Circle().stroke(wished ? Theme.pink : Theme.blush, lineWidth: wished ? 9 : 6))
                .paperLedge(Theme.ledge, depth: 5)
                .rotationEffect(.degrees(reduceMotion || !wished ? 0 : wiggle ? 5 : -5))
                .overlay(alignment: .topTrailing) {
                    if wished {
                        ChromeIcon(name: "heart.fill", size: 26)
                            .foregroundStyle(Theme.ink)
                            .frame(width: 49, height: 49)
                            .background(Theme.cream, in: Circle())
                            .overlay(Circle().strokeBorder(Theme.ink, lineWidth: 3))
                    }
                }
        }
        .buttonStyle(Squish())
        .accessibilityLabel("Bake \(kind.rawValue)")
        .accessibilityValue(wished ? "Customer's wish" : "")
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true)) { wiggle = true }
        }
    }
}

private struct FloatingHeart: View {
    let index: Int
    @State private var go = false
    var body: some View {
        let dx = CGFloat((index * 53) % 220) - 110
        Sprite("top_heart", color: BakeryPalette.candy[index % 3], box: Box.topping)
            .frame(width: 70, height: 70)
            .offset(x: go ? dx : 0, y: go ? -260 - CGFloat(index % 3) * 40 : 0)
            .scaleEffect(go ? 1.1 : 0.3)
            .scaleEffect(go ? 0 : 1)
            .allowsHitTesting(false)
            .onAppear {
                withAnimation(.easeOut(duration: 1.6).delay(Double(index) * 0.12)) { go = true }
            }
    }
}

// MARK: - Backgrounds

struct ShopBackground: View {
    var body: some View {
        ZStack(alignment: .top) {
            if BakeryFlat.plateImage("backdrop") != nil, BakeryFlat.plateImage("awning") != nil {
                Canvas { ctx, size in Bakehouse(g: ctx).room(size, kitchen: false) }
            } else {
            Canvas { ctx, size in
                ctx.fill(
                    Path(CGRect(origin: .zero, size: size)),
                    with: .linearGradient(
                        Gradient(colors: [Theme.cream, Theme.oat]),
                        startPoint: .zero,
                        endPoint: CGPoint(x: 0, y: size.height)
                    )
                )
                // Sunlit diagonal morning beam from window
                var beam = Path()
                beam.move(to: CGPoint(x: size.width * 0.05, y: 0))
                beam.addLine(to: CGPoint(x: size.width * 0.42, y: 0))
                beam.addLine(to: CGPoint(x: size.width * 0.72, y: size.height))
                beam.addLine(to: CGPoint(x: size.width * 0.20, y: size.height))
                beam.closeSubpath()
                ctx.fill(beam, with: .color(Color(hex: 0xFFFDF5).opacity(0.45)))

                // Quiet cream-parchment wallpaper polka dots
                var y: CGFloat = 148
                var row = 0
                while y < size.height * 0.75 {
                    var dx: CGFloat = row % 2 == 0 ? 36 : 96
                    while dx < size.width {
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: dx - 6, y: y - 6, width: 12, height: 12)),
                            with: .color(Theme.blush.opacity(0.42))
                        )
                        dx += 120
                    }
                    y += 96; row += 1
                }
            }
            GeometryReader { geo in
                let s = geo.size.height / 834
                Canvas { ctx, size in
                    var x: CGFloat = 0
                    while x < size.width {
                        var g = ctx
                        g.translateBy(x: x, y: 0)
                        g.scaleBy(x: s, y: s)
                        BakeryArt.shared.draw("awning", in: g)
                        x += 1200 * s
                    }
                    for wx in [size.width * 0.08, size.width * 0.78] {
                        var g = ctx
                        g.translateBy(x: wx, y: 150 * s)
                        g.scaleBy(x: s * 0.8, y: s * 0.8)
                        BakeryArt.shared.draw("window", in: g)
                    }
                }
            }
            }
        }
        .ignoresSafeArea()
    }
}

private struct Counter: View {
    var body: some View {
        Canvas { ctx, size in
            var g = ctx
            g.scaleBy(x: size.height / 260, y: size.height / 260)
            BakeryArt.shared.draw("counter", in: g)
            var g2 = ctx
            g2.translateBy(x: 1200 * size.height / 260, y: 0)
            g2.scaleBy(x: size.height / 260, y: size.height / 260)
            BakeryArt.shared.draw("counter", in: g2)
        }
    }
}

struct KitchenBackground: View {
    var body: some View {
        Canvas { ctx, size in
            if BakeryFlat.isAvailable {
                Bakehouse(g: ctx).room(size, kitchen: true)
                return
            }
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Theme.cream))
            let tile: CGFloat = 64
            let wallH = size.height * 0.7
            var y: CGFloat = 0
            var r = 0
            while y < wallH {
                var x: CGFloat = 0
                var c = r
                while x < size.width {
                    let tileRect = CGRect(x: x + 3, y: y + 3, width: tile - 6, height: tile - 6)
                    if c % 2 == 0 {
                        ctx.fill(Path(roundedRect: tileRect, cornerRadius: 10), with: .color(Theme.oat.opacity(0.82)))
                        ctx.fill(
                            Path(roundedRect: CGRect(x: tileRect.minX + 6, y: tileRect.minY + 4, width: tileRect.width - 12, height: 6), cornerRadius: 3),
                            with: .color(.white.opacity(0.35))
                        )
                    }
                    x += tile; c += 1
                }
                y += tile; r += 1
            }

            // Soft backsplash shadow right above the counter
            ctx.fill(
                Path(CGRect(x: 0, y: wallH - 14, width: size.width, height: 14)),
                with: .linearGradient(
                    Gradient(colors: [Theme.ink.opacity(0), Theme.ink.opacity(0.08)]),
                    startPoint: CGPoint(x: 0, y: wallH - 14),
                    endPoint: CGPoint(x: 0, y: wallH)
                )
            )

            // Countertop with subtle lip depth and top highlight
            ctx.fill(
                Path(CGRect(x: 0, y: wallH, width: size.width, height: 28)),
                with: .linearGradient(
                    Gradient(colors: [Color(hex: 0xFBF6EB), Color(hex: 0xEFE4D0)]),
                    startPoint: CGPoint(x: 0, y: wallH),
                    endPoint: CGPoint(x: 0, y: wallH + 28)
                )
            )
            ctx.fill(Path(CGRect(x: 0, y: wallH, width: size.width, height: 4)), with: .color(.white.opacity(0.85)))
            ctx.fill(Path(CGRect(x: 0, y: wallH + 28, width: size.width, height: size.height - wallH)), with: .color(Color(hex: 0xDFC096)))
            ctx.fill(
                Path(CGRect(x: 0, y: wallH + 28, width: size.width, height: 12)),
                with: .linearGradient(
                    Gradient(colors: [Color(hex: 0xC9A47A).opacity(0.75), Color(hex: 0xDFC096).opacity(0)]),
                    startPoint: CGPoint(x: 0, y: wallH + 28),
                    endPoint: CGPoint(x: 0, y: wallH + 40)
                )
            )

            // Honey-oak recessed cabinet doors with trim and ceramic cream knobs
            let cabTrim = StorybookArt.outline(for: 0xC9A47A, factor: 0.8)
            let knobOutline = StorybookArt.outline(for: 0xC9A47A, factor: 0.72)
            let doorH = max(40, size.height - wallH - 86)
            var x: CGFloat = 28
            while x < size.width {
                let doorRect = CGRect(x: x, y: wallH + 54, width: 146, height: doorH)
                let doorPath = Path(roundedRect: doorRect, cornerRadius: 18)
                ctx.fill(doorPath, with: .color(Color(hex: 0xE8CEAA)))
                ctx.stroke(doorPath, with: .color(cabTrim.opacity(0.55)), lineWidth: 3)

                let insetRect = doorRect.insetBy(dx: 12, dy: 12)
                if insetRect.height > 12 {
                    let insetPath = Path(roundedRect: insetRect, cornerRadius: 11)
                    ctx.fill(insetPath, with: .color(Color(hex: 0xDFC096).opacity(0.65)))
                    ctx.stroke(insetPath, with: .color(Color(hex: 0xFDF8EE).opacity(0.5)), lineWidth: 2)
                }

                // Ceramic cream cabinet knob
                let knobC = CGPoint(x: doorRect.maxX - 24, y: doorRect.minY + min(34, doorH * 0.35))
                let knob = Path(ellipseIn: CGRect(x: knobC.x - 9, y: knobC.y - 9, width: 18, height: 18))
                ctx.fill(knob.offsetBy(dx: 0, dy: 2.5), with: .color(Theme.ink.opacity(0.14)))
                StorybookArt.fillAndStroke(ctx, knob, fill: Theme.cream, stroke: knobOutline, width: 2.5)
                StorybookArt.highlight(ctx, in: CGRect(x: knobC.x - 5, y: knobC.y - 5.5, width: 5, height: 3.5), opacity: 0.85)

                x += 178
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - The treat case (every treat she has served)

struct TreatCase: View {
    @ObservedObject var store: BakeryStore
    var canServe = true
    let close: () -> Void
    let pick: (Treat) -> Void
    @State private var preview: Treat?

    var body: some View {
        ZStack {
            Color.black.opacity(0.25).ignoresSafeArea().onTapGesture(perform: close)
            DesignCanvas {
                VStack(spacing: 16) {
                    HStack {
                        Spacer()
                        RoundButton(symbol: "xmark", tint: Theme.pink, action: close)
                            .accessibilityLabel("Close saved treats")
                    }
                    if let preview {
                        TreatView(treat: preview)
                            .frame(width: 400, height: 400)
                        HStack(spacing: 24) {
                            RoundButton(symbol: "arrow.left", tint: Theme.lilacShade, size: 92) {
                                self.preview = nil
                            }
                            .accessibilityLabel("Back to saved treats")
                            if canServe {
                                RoundButton(symbol: "bell.fill", tint: Theme.eucalyptusShade, size: 92) { pick(preview) }
                                    .accessibilityLabel("Serve this treat again")
                                    .accessibilityHint("Plays the serving again without earning another reward.")
                            }
                        }
                    } else if store.served.isEmpty {
                        Sprite("thought", box: Box.thought).frame(width: 300, height: 270)
                            .overlay(TreatView(treat: .tile, plate: false).frame(width: 150, height: 150).offset(x: 24, y: -28).opacity(0.5))
                        Spacer()
                    } else {
                        ScrollView(.vertical, showsIndicators: false) {
                            LazyVGrid(columns: Array(repeating: GridItem(.fixed(292), spacing: 18), count: 3), spacing: 18) {
                                ForEach(Array(store.served.enumerated()), id: \.offset) { idx, t in
                                    HStack(spacing: 4) {
                                        Button { preview = t } label: {
                                            TreatView(treat: t)
                                                .padding(10)
                                                .frame(width: 170, height: 170)
                                                .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Theme.cream))
                                                .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).stroke(Theme.blush, lineWidth: 4))
                                                .paperLedge(depth: 3)
                                        }
                                        .buttonStyle(Squish())
                                        .accessibilityLabel("Preview \(t.kind.rawValue) \(idx + 1)")

                                        ProtectedResetButton(
                                            symbol: "trash.fill",
                                            tint: Theme.pink,
                                            size: 48,
                                            requiresConfirm: true,
                                            accessibilityLabel: "Delete saved \(t.kind.rawValue) \(idx + 1)"
                                        ) {
                                            Sound.shared.play(.whoosh, volume: 0.5)
                                            withAnimation(.spring(response: 0.3)) {
                                                guard store.served.indices.contains(idx), store.served[idx] == t else { return }
                                                store.removeServed(at: idx)
                                            }
                                        }
                                        .frame(width: 118)
                                    }
                                }
                            }
                            .padding(.top, 10)
                            .padding(.horizontal, 10)
                            .padding(.bottom, 30)
                        }
                    }
                }
                .padding(28)
                .frame(width: 1000, height: 760)
                .background(RoundedRectangle(cornerRadius: 50, style: .continuous).fill(Theme.cream))
                .overlay(RoundedRectangle(cornerRadius: 50, style: .continuous).stroke(Theme.ledge, lineWidth: 4))
                .paperLedge(depth: 6)
            }
        }
    }
}
