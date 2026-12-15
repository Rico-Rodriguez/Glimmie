import SwiftUI

enum WaterPaintGame {
    static let entry = GameEntry(
        id: "water-paint", title: "Water Paint", tint: Color(hex: 0xABD7E1),
        icon: { AnyView(WaterPaintTile()) },
        play: { exit in AnyView(WaterPaintRoom(exit: exit)) }
    )
}

private struct WaterPaintTile: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 42).fill(Color(hex: 0xFFF0CB)).padding(42)
            ChromeIcon(name: "paintbrush.pointed.fill", size: 96).foregroundStyle(Color(hex: 0x2B9AD8))
            ChromeIcon(name: "drop.fill", size: 54).foregroundStyle(Color(hex: 0xE85872)).offset(x: 56, y: -42)
        }
        .accessibilityHidden(true)
    }
}

/// Real-time watercolor painting studio: loaded brush on cold-press paper, wet-on-wet capillary
/// bleed, speed/dwell pooling, subtractive CMY mixing, drying sheen shift, and permanent saves.
struct WaterPaintRoom: View {
    let exit: () -> Void

    @StateObject private var galleryStore = WatercolorGalleryStore()
    @State private var page: WaterPaintScene = .castleGarden
    @State private var choosing = false

    @State private var simulation = WatercolorSimulation()
    @State private var brush = WatercolorBrushState()
    @State private var pigmentImage: CGImage?
    @State private var sheenImage: CGImage?

    // Active drag & dwell pooling tracking
    @State private var isPainting = false
    @State private var lastPoint: CGPoint?
    @State private var lastPointTime: TimeInterval = 0
    @State private var brushVisualPosition: CGPoint?
    @State private var brushAngle: Double = -0.45
    @State private var lastStepTime: TimeInterval = ProcessInfo.processInfo.systemUptime
    @State private var dipRipplePan: WatercolorPigment?
    @State private var dipRippleNonce = 0
    @State private var didLoadInitialPage = false
    @State private var saveNotice = false

    @GestureState private var contactActive = false
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geometry in
            let trayHeight: CGFloat = geometry.size.height < 460 ? 60 : 74
            let rightWidth = max(1, geometry.size.width - WaterPaintLayout.rail)
            let paperSize = CGSize(width: rightWidth, height: max(1, geometry.size.height - (choosing ? 0 : trayHeight)))

            HStack(spacing: 0) {
                leftRail(height: geometry.size.height)
                    .frame(width: WaterPaintLayout.rail)
                if choosing {
                    picker(size: CGSize(width: rightWidth, height: geometry.size.height))
                } else {
                    VStack(spacing: 0) {
                        watercolorPaper(size: paperSize)
                        paintTinTray(height: trayHeight)
                    }
                    .frame(width: rightWidth, height: geometry.size.height)
                }
            }
            .background(Theme.cream.ignoresSafeArea())
        }
        .onAppear {
            if !didLoadInitialPage {
                didLoadInitialPage = true
                loadPage(page)
            }
        }
        .onChange(of: contactActive) { active in
            if !active && isPainting {
                DispatchQueue.main.async {
                    if !contactActive && isPainting { endStroke() }
                }
            }
        }
        .onChange(of: phase) { next in
            if next != .active {
                endStroke()
                persistCurrentPainting()
            }
        }
        .onDisappear {
            endStroke()
            persistCurrentPainting()
        }
        .alert("Check saved paintings", isPresented: $saveNotice) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("This painting could not be saved. Your earlier picture was kept safe. Ask a grown-up to check device space.")
        }
    }

    // MARK: - Left Control Rail (Separated from Paper)

    private func leftRail(height: CGFloat) -> some View {
        VStack(spacing: 7) {
            railButton("house.fill", name: "Home") {
                endStroke()
                persistCurrentPainting()
                guard !saveNotice else { return }
                exit()
                PlayControlFeedback.turn()
            }
            railButton("square.grid.2x2.fill", name: choosing ? "Back to painting" : "Choose picture") {
                endStroke()
                persistCurrentPainting()
                guard !saveNotice else { return }
                choosing.toggle()
                PlayControlFeedback.turn()
            }
            Spacer(minLength: 4)
            if !choosing {
                if simulation.canUndo {
                    railButton("arrow.uturn.backward", name: "Undo brush stroke") {
                        performUndo(redo: false)
                    }
                }
                if simulation.canRedo {
                    railButton("arrow.uturn.forward", name: "Redo brush stroke") {
                        performUndo(redo: true)
                    }
                }
                loadedBrushIndicator
                    .padding(.top, 4)
            }
        }
        .padding(.vertical, 6)
        .frame(maxHeight: .infinity)
        .background(Theme.cream)
        .overlay(alignment: .trailing) {
            Rectangle().fill(Theme.ink.opacity(0.22)).frame(width: 2)
        }
    }

    private func railButton(_ symbol: String, name: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ChromeIcon(name: symbol, size: 23)
                .foregroundStyle(Theme.ink)
                .frame(width: 46, height: 46)
                .background(Theme.cream, in: RoundedRectangle(cornerRadius: 15))
                .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(Theme.ink, lineWidth: 2))
        }
        .buttonStyle(Squish())
        .accessibilityLabel(name)
    }

    /// Shows the toddler how full their brush is with pigment + water so dipping feels tactile & clear.
    private var loadedBrushIndicator: some View {
        let level = CGFloat(brush.pigment.isWater ? brush.waterLoad : max(brush.pigmentLoad, brush.waterLoad * 0.45))
        let color = Color(hex: brush.pigment.swatchHex)
        return VStack(spacing: 3) {
            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Theme.oat)
                    .frame(width: 40, height: 52)
                RoundedRectangle(cornerRadius: 10)
                    .fill(color.opacity(0.25 + 0.72 * Double(level)))
                    .frame(width: 34, height: max(6, 44 * level))
                    .padding(.bottom, 4)
                ChromeIcon(name: brush.pigment.isWater ? "drop.fill" : "paintbrush.pointed.fill", size: 20)
                    .foregroundStyle(Theme.ink)
                    .padding(.bottom, 14)
            }
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.ink, lineWidth: 2))
        }
        .accessibilityLabel("Brush load \(Int(level * 100)) percent")
    }

    // MARK: - Bottom Watercolor Paint Tin & Water Cup Tray (Separated from Play Surface)

    private func paintTinTray(height: CGFloat) -> some View {
        let panSize = max(40, min(56, height - 14))
        return HStack(spacing: 10) {
            // Water Cup (rinse / pure wet-on-wet water wash)
            waterCupButton(size: panSize)

            Rectangle()
                .fill(Theme.timberShade.opacity(0.35))
                .frame(width: 2, height: panSize * 0.72)

            // Ceramic watercolor paint pans
            HStack(spacing: 8) {
                ForEach(WatercolorPigment.paintPans) { pan in
                    paintPanButton(pan: pan, size: panSize)
                }
            }
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
        .background(
            LinearGradient(
                colors: [Color(hex: 0xF3E6CE), Color(hex: 0xE6D3B3)],
                startPoint: .top, endPoint: .bottom
            )
        )
        .overlay(alignment: .top) {
            Rectangle().fill(Theme.ink).frame(height: 2)
        }
    }

    private func waterCupButton(size: CGFloat) -> some View {
        let selected = brush.pigment.isWater
        return Button {
            dipBrush(in: .cleanWater)
        } label: {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(hex: 0xEBF9FC), Color(hex: 0x8FD0E2)],
                            center: .init(x: 0.38, y: 0.35),
                            startRadius: 2, endRadius: size * 0.55
                        )
                    )
                    .frame(width: size, height: size)
                Circle()
                    .strokeBorder(Color.white.opacity(0.75), lineWidth: 3)
                    .frame(width: size - 6, height: size - 6)
                ChromeIcon(name: "drop.fill", size: size * 0.44)
                    .foregroundStyle(Color(hex: 0x2B7FA8))
                if dipRipplePan == .cleanWater {
                    Circle()
                        .stroke(Color.white.opacity(0.85), lineWidth: 2.5)
                        .frame(width: size - 4, height: size - 4)
                        .id(dipRippleNonce)
                }
            }
            .overlay(
                Circle().strokeBorder(selected ? Theme.ink : Theme.ink.opacity(0.55), lineWidth: selected ? 3.5 : 2)
            )
            .scaleEffect(selected ? 1.07 : 1.0)
        }
        .buttonStyle(Squish())
        .accessibilityLabel(WatercolorPigment.cleanWater.accessibilityName)
    }

    private func paintPanButton(pan: WatercolorPigment, size: CGFloat) -> some View {
        let selected = brush.pigment == pan
        let swatch = Color(hex: pan.swatchHex)
        return Button {
            dipBrush(in: pan)
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(hex: 0xFDF9F0))
                    .frame(width: size + 8, height: size)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(selected ? Theme.ink : Theme.ink.opacity(0.5), lineWidth: selected ? 3.5 : 2)
                    )
                // Glossy watercolor cake inside ceramic well
                RoundedRectangle(cornerRadius: 10)
                    .fill(
                        RadialGradient(
                            colors: [swatch.opacity(0.92), swatch],
                            center: .init(x: 0.35, y: 0.3),
                            startRadius: 2, endRadius: size * 0.55
                        )
                    )
                    .frame(width: size - 2, height: size - 10)
                    .overlay(alignment: .topLeading) {
                        Capsule()
                            .fill(Color.white.opacity(0.42))
                            .frame(width: size * 0.42, height: 5)
                            .padding(.top, 5)
                            .padding(.leading, 6)
                    }
                if selected && brush.pigmentLoad < 0.25 {
                    // Gentle visual nudge when brush is running dry
                    ChromeIcon(name: "drop.fill", size: 15)
                        .foregroundStyle(.white.opacity(0.92))
                }
            }
            .scaleEffect(selected ? 1.08 : 1.0)
            .offset(y: selected ? -2 : 0)
        }
        .buttonStyle(Squish())
        .accessibilityLabel(pan.accessibilityName)
    }

    // MARK: - Cold-Press Paper Canvas + Live Watercolor Simulation

    private func watercolorPaper(size: CGSize) -> some View {
        let shouldAnimate = phase == .active && !choosing && (simulation.hasActiveMoisture || isPainting)
        return TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !shouldAnimate)) { timeline in
            ZStack {
                Canvas { context, dimensions in
                    let rect = CGRect(origin: .zero, size: dimensions)
                    // 1. Cold-press watercolor paper + gentle sepia underdrawing
                    WaterPaintArt.draw(page.rawValue, in: rect, ctx: context, wet: false)

                    // 2. Translucent subtractive watercolor washes in `.multiply` blend mode
                    //    so white of paper is the white and cold-press texture shines through!
                    if let pigmentImage {
                        var multiplyCtx = context
                        multiplyCtx.blendMode = .multiply
                        multiplyCtx.draw(Image(decorative: pigmentImage, scale: 1.0), in: rect)
                    }

                    // 2b. Crisp Retina cold-press cotton grain tiled seamlessly
                    if let grainTile = WatercolorSimulation.coldPressGrainImage {
                        var grainCtx = context
                        grainCtx.clip(to: Path(rect))
                        grainCtx.blendMode = .multiply
                        grainCtx.opacity = 0.28
                        let tileW = CGFloat(grainTile.width)
                        let tileH = CGFloat(grainTile.height)
                        if tileW > 0, tileH > 0 {
                            let grainImg = Image(decorative: grainTile, scale: 1.0)
                            for y in stride(from: rect.minY, to: rect.maxY, by: tileH) {
                                for x in stride(from: rect.minX, to: rect.maxX, by: tileW) {
                                    grainCtx.draw(grainImg, in: CGRect(x: x, y: y, width: tileW, height: tileH))
                                }
                            }
                        }
                    }

                    // 3. Glossy wet specular sheen + subtle paper-buckling highlight while wet
                    if let sheenImage {
                        context.draw(Image(decorative: sheenImage, scale: 1.0), in: rect)
                    }
                }
                .onChange(of: timeline.date) { _ in
                    advanceSimulation(size: size)
                }

                // 4. Live loaded paintbrush visual while painting (shows color + remaining load)
                if let pos = brushVisualPosition, isPainting, !reduceMotion {
                    loadedBrushCursor(position: pos)
                        .allowsHitTesting(false)
                }
            }
            .frame(width: size.width, height: size.height)
            .clipped()
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .local)
                    .updating($contactActive) { _, active, _ in active = true }
                    .onChanged { value in
                        handlePaintTouch(at: value.location, in: size)
                    }
                    .onEnded { value in
                        handlePaintTouch(at: value.location, in: size)
                        endStroke()
                    }
            )
        }
        .accessibilityHidden(true)
    }

    private func loadedBrushCursor(position: CGPoint) -> some View {
        let load = CGFloat(brush.pigment.isWater ? brush.waterLoad : brush.pigmentLoad)
        let bristleColor = Color(hex: brush.pigment.swatchHex).opacity(0.28 + 0.68 * Double(load))
        return ZStack {
            // Soft damp contact halo
            Circle()
                .fill(bristleColor.opacity(0.32))
                .frame(width: 44 + 14 * load, height: 44 + 14 * load)
            // Fat toddler watercolor brush tip & wooden ferrule tilted naturally away from finger
            VStack(spacing: -2) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color(hex: 0xD9A773))
                    .frame(width: 14, height: 46)
                    .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Theme.ink, lineWidth: 1.6))
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color(hex: 0xB8C2CC))
                    .frame(width: 16, height: 11)
                    .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(Theme.ink, lineWidth: 1.4))
                Ellipse()
                    .fill(bristleColor)
                    .frame(width: 24, height: 28)
                    .overlay(Ellipse().strokeBorder(Theme.ink.opacity(0.6), lineWidth: 1.4))
            }
            .offset(y: -36)
            .rotationEffect(.radians(brushAngle), anchor: .center)
        }
        .position(position)
    }

    // MARK: - Picture Picker

    private func picker(size: CGSize) -> some View {
        let featured: [WaterPaintScene] = [.castleGarden, .reefParade]
        let scenes = featured + WaterPaintScene.allCases.filter { !featured.contains($0) }
        let rows = CGFloat((scenes.count + 3) / 4)
        let width = max(64, min(210, (size.width - 44) / 4))
        let height = min(width * 0.75, max(44, (size.height - 76 - 10 * (rows - 1)) / rows))
        return LazyVGrid(columns: Array(repeating: GridItem(.fixed(width), spacing: 10), count: 4), spacing: 10) {
            ForEach(scenes, id: \.self) { scene in
                Button {
                    PlayControlFeedback.turn()
                    persistCurrentPainting()
                    page = scene
                    loadPage(scene)
                    choosing = false
                } label: {
                    Canvas { ctx, canvasSize in
                        WaterPaintArt.draw(scene.rawValue, in: CGRect(origin: .zero, size: canvasSize), ctx: ctx, wet: true)
                    }
                    .frame(width: width, height: height)
                    .clipShape(RoundedRectangle(cornerRadius: 15))
                    .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(Theme.ink, lineWidth: 2))
                }
                .buttonStyle(Squish())
                .accessibilityLabel(scene == .kingfisher ? "Kingfisher at Willow Bridge" : AccessColor.words(scene.rawValue))
            }
        }
        .frame(width: size.width, height: size.height)
        .accessibilityElement(children: .contain)
    }

    // MARK: - Actions & Physics Loop

    private func dipBrush(in pan: WatercolorPigment) {
        endStroke()
        brush.dip(in: pan)
        dipRipplePan = pan
        dipRippleNonce &+= 1
        WatercolorSound.shared.playDip(isWaterCup: pan.isWater)
    }

    private func handlePaintTouch(at location: CGPoint, in size: CGSize) {
        guard !choosing, phase == .active, size.width > 0, size.height > 0,
              location.x.isFinite, location.y.isFinite else { return }
        guard CGRect(origin: .zero, size: size).contains(location) else {
            lastPoint = nil
            brushVisualPosition = nil
            return
        }

        let now = ProcessInfo.processInfo.systemUptime
        let normalized = CGPoint(x: location.x / size.width, y: location.y / size.height)
        brushVisualPosition = location

        if !isPainting {
            isPainting = true
            simulation.pushUndoPoint()
            lastPoint = normalized
            lastPointTime = now
            lastStepTime = now
            simulation.applyStroke(from: normalized, to: normalized, speed: 0.15, brush: &brush)
            refreshImages()
            WatercolorSound.shared.playDab(load: brush.pigment.isWater ? brush.waterLoad : brush.pigmentLoad)
            return
        }

        let previous = lastPoint ?? normalized
        let dt = max(0.008, now - lastPointTime)
        let dist = hypot(Float(normalized.x - previous.x), Float(normalized.y - previous.y))
        let speed = dist / Float(dt)

        if dist > 0.002 {
            let dx = Double(normalized.x - previous.x)
            let dy = Double(normalized.y - previous.y)
            brushAngle = max(-0.95, min(0.95, atan2(dx, -dy) * 0.28 - 0.35))
            simulation.applyStroke(from: previous, to: normalized, speed: speed, brush: &brush)
            WatercolorSound.shared.playSwish(speed: speed, load: brush.waterLoad)
        } else {
            // Holding the brush still pools more water + pigment for a deeper wet bloom
            simulation.poolAt(point: normalized, dt: Float(min(0.05, dt)), brush: &brush)
        }

        lastPoint = normalized
        lastPointTime = now
        refreshImages()
    }

    private func endStroke() {
        guard isPainting else { return }
        isPainting = false
        lastPoint = nil
        brushVisualPosition = nil
        persistCurrentPainting()
    }

    private func advanceSimulation(size: CGSize) {
        let now = ProcessInfo.processInfo.systemUptime
        let dt = Float(max(0.004, min(0.06, now - lastStepTime)))
        lastStepTime = now

        // Continuous pooling while toddler holds brush still on paper
        if isPainting, let pt = lastPoint, now - lastPointTime > 0.05 {
            simulation.poolAt(point: pt, dt: dt, brush: &brush)
        }

        if simulation.hasActiveMoisture {
            simulation.step(dt: dt)
            refreshImages()
            if !simulation.hasActiveMoisture {
                persistCurrentPainting()
            }
        }
    }

    private func loadPage(_ scene: WaterPaintScene) {
        simulation.load(snapshot: galleryStore.board.snapshot(for: scene))
        refreshImages()
    }

    private func persistCurrentPainting() {
        guard simulation.pigmentedCellCount > 0 || galleryStore.board.snapshot(for: page) != nil else { return }
        let saved = galleryStore.save(simulation.makeSnapshot(includeWet: true), for: page)
        if !saved && (galleryStore.status == .protected || galleryStore.status == .writeFailed) {
            saveNotice = true
        }
    }

    private func performUndo(redo: Bool) {
        endStroke()
        let ok = redo ? simulation.redo() : simulation.undo()
        if ok {
            refreshImages()
            persistCurrentPainting()
        }
        PlayControlFeedback.history(saved: ok)
    }

    private func refreshImages() {
        pigmentImage = simulation.renderPigmentImage()
        sheenImage = simulation.renderWetSheenImage()
    }
}
