import SwiftUI
import UIKit

enum WindowFogGame {
    static let entry = GameEntry(
        id: "window-fog", title: "Foggy Window", tint: Color(hex: 0x9BBFCB),
        icon: { AnyView(WindowFogTile()) },
        play: { exit in AnyView(WindowFogRoom(exit: exit)) }
    )
}

private struct WindowFogTile: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 39).fill(Color(hex: 0xC18D66)).padding(42)
            RoundedRectangle(cornerRadius: 32).fill(Color(hex: 0xCBDFE1)).padding(55)
            ChromeIcon(name: "hand.draw.fill", size: 92).foregroundStyle(Theme.ink)
            ChromeIcon(name: "drop.fill", size: 46).foregroundStyle(Color(hex: 0x5B98B6)).offset(x: 54, y: -44)
        }
        .accessibilityHidden(true)
    }
}

private struct WindowFogSnapshot: Identifiable {
    let id = UUID()
    let scene: WindowFogScene
    let image: UIImage
    let takenAt: Date
}

/// Real-time breath-fogged window simulation:
/// - Full-pane milky condensation blurring the outdoor scene behind frosty glass
/// - Finger wipe clears with streaks, thin film trails, and squeaky stick-slip feedback
/// - Displaced water coalesces into gravity-running droplets carving clear rivulets
/// - Cleared paths naturally re-mist edges-first; press-and-hold Breath huffs fresh fog
/// - Impermanence is the game: Save = Photo Snapshot with grown-up Photos export.
private struct WindowFogRoom: View {
    let exit: () -> Void

    @State private var page: WindowFogScene = .garden
    @State private var choosing = false

    @State private var simulation = WindowFogSimulation()
    @State private var fogOverlayImage: CGImage?
    @State private var waterFilmImage: CGImage?

    // Finger wipe + parallax + breath hold state
    @State private var isWiping = false
    @State private var lastWipePoint: CGPoint?
    @State private var lastWipeTime: TimeInterval = 0
    @State private var lastStepTime: TimeInterval = ProcessInfo.processInfo.systemUptime
    @State private var parallaxOffset: CGSize = .zero
    @State private var targetParallax: CGSize = .zero

    @State private var isBreathing = false
    @State private var breathBloomTime: Date?

    // Photo Snapshot gallery (impermanent fog saved as camera snapshots)
    @State private var snapshots: [WindowFogSnapshot] = []
    @State private var viewingSnapshot: WindowFogSnapshot?
    @State private var flashOpacity: Double = 0
    @State private var exportRequest: CaregiverPhotoGate.Request?
    @State private var exportResult: PhotoExportResult?
    @State private var didInitialize = false

    @GestureState private var contactActive = false
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geometry in
            let surface = CGSize(width: geometry.size.width, height: max(1, geometry.size.height - 59))
            VStack(spacing: 0) {
                controls(surface: surface).frame(height: 59)
                if choosing {
                    picker(size: surface)
                } else {
                    windowPaneView(size: surface)
                }
            }
            .background(Theme.cream.ignoresSafeArea())
        }
        .onAppear {
            if !didInitialize {
                didInitialize = true
                refreshOverlays()
            }
        }
        .onChange(of: contactActive) { active in
            if !active && isWiping {
                DispatchQueue.main.async {
                    if !contactActive && isWiping { endWipe() }
                }
            }
        }
        .onChange(of: phase) { next in
            if next != .active {
                endWipe()
                isBreathing = false
            }
        }
        .onDisappear {
            endWipe()
            isBreathing = false
        }
        .sheet(item: $viewingSnapshot) { snap in
            snapshotViewer(snap)
        }
        .photoExportSheet($exportRequest, result: $exportResult)
    }

    // MARK: - Top Control Bar (Separated from Glass Surface)

    private func controls(surface: CGSize) -> some View {
        HStack(spacing: 8) {
            tool("house.fill", title: "Home") {
                endWipe()
                exit()
                PlayControlFeedback.turn()
            }
            tool("square.grid.2x2.fill", title: choosing ? "Back to the window" : "Choose a window") {
                endWipe()
                choosing.toggle()
                PlayControlFeedback.turn()
            }
            Spacer(minLength: 0)
            if !choosing {
                if let latest = snapshots.first {
                    Button {
                        endWipe()
                        PlayControlFeedback.turn()
                        viewingSnapshot = latest
                    } label: {
                        Image(uiImage: latest.image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 54, height: 42)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.ink, lineWidth: 2))
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel("View saved window photo")
                }

                // Breath button: tap or press-and-hold to huff warm fog onto the glass!
                breathButton

                // Photo Snapshot button: fog is temporary — save = photo snapshot!
                tool("camera.fill", title: "Take a photo snapshot of this foggy window",
                     hint: "Fog fades on its own. Take a photo to keep your drawing.",
                     prominent: true) {
                    Task { @MainActor in
                        captureSnapshot(surface: surface)
                    }
                }
            }
        }
        .padding(.horizontal, 8)
        .background(Theme.cream)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Theme.ink).frame(height: 2).allowsHitTesting(false)
        }
    }

    private var breathButton: some View {
        ChromeIcon(name: "wind", size: 23)
            .foregroundStyle(Theme.ink)
            .frame(width: 56, height: 47)
            .background(
                Color(hex: isBreathing ? 0xB8DCE6 : 0xD7E5E3),
                in: RoundedRectangle(cornerRadius: 15)
            )
            .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(Theme.ink, lineWidth: isBreathing ? 3 : 2))
            .scaleEffect(isBreathing ? 0.94 : 1.0)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if !isBreathing {
                            isBreathing = true
                            triggerBreathPuff(strength: 0.72)
                        }
                    }
                    .onEnded { _ in
                        isBreathing = false
                    }
            )
            .accessibilityLabel("Breathe fog onto the glass")
            .accessibilityHint("Tap or hold to huff warm condensation back onto the window.")
            .accessibilityAddTraits(.isButton)
    }

    private func tool(_ symbol: String, title: String, hint: String = "", prominent: Bool = false,
                      action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ChromeIcon(name: symbol, size: 23)
                .foregroundStyle(Theme.ink)
                .frame(width: 47, height: 47)
                .background(Color(hex: prominent ? 0xF3D18F : 0xD7E5E3), in: RoundedRectangle(cornerRadius: 15))
                .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(Theme.ink, lineWidth: 2))
        }
        .buttonStyle(Squish())
        .accessibilityLabel(title)
        .accessibilityHint(hint)
    }

    // MARK: - Window Scene Picker

    private func picker(size: CGSize) -> some View {
        let width = min((size.width - 42) / 3, 305)
        let height = min(size.height - 24, width * 0.81)
        return HStack(spacing: 10) {
            ForEach(WindowFogScene.allCases, id: \.self) { scene in
                Button {
                    PlayControlFeedback.turn()
                    page = scene
                    simulation.resetToFullBreathFog()
                    refreshOverlays()
                    choosing = false
                } label: {
                    Canvas { ctx, extent in
                        WindowFogArt.draw(scene.rawValue, in: CGRect(origin: .zero, size: extent), ctx: ctx)
                    }
                    .frame(width: width, height: height)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Theme.ink, lineWidth: 3))
                }
                .buttonStyle(Squish())
                .accessibilityLabel(AccessColor.words(scene.rawValue) + " window")
            }
        }
        .frame(width: size.width, height: size.height)
    }

    // MARK: - Interactive Fogged Window Pane

    private func windowPaneView(size: CGSize) -> some View {
        let pane = WindowFogDetails.pane(in: size)
        let isActive = phase == .active && !choosing
        return TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !isActive)) { timeline in
            ZStack(alignment: .topLeading) {
                // Warm timber window frame & cozy interior sill glow
                Canvas { ctx, dimensions in
                    let bounds = CGRect(origin: .zero, size: dimensions)
                    WindowFogDetails.drawCasing(ctx, bounds: bounds, pane: pane)
                    drawWarmInteriorFrameGlow(ctx, bounds: bounds, pane: pane)
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)

                // Interactive condensation glass pane
                Canvas { ctx, dimensions in
                    let rect = CGRect(origin: .zero, size: dimensions)
                    drawGlassPane(ctx, rect: rect, now: timeline.date)
                }
                .frame(width: pane.width, height: pane.height)
                .clipped()
                .contentShape(Rectangle())
                .offset(x: pane.minX, y: pane.minY)
                .gesture(
                    DragGesture(minimumDistance: 0, coordinateSpace: .local)
                        .updating($contactActive) { _, active, _ in active = true }
                        .onChanged { value in
                            handleWipeTouch(at: value.location, in: pane.size)
                        }
                        .onEnded { value in
                            handleWipeTouch(at: value.location, in: pane.size)
                            endWipe()
                        }
                )
                .accessibilityHidden(true)

                // Camera snapshot shutter flash
                if flashOpacity > 0.01 {
                    Color.white.opacity(flashOpacity)
                        .frame(width: size.width, height: size.height)
                        .allowsHitTesting(false)
                }
            }
            .onChange(of: timeline.date) { _ in
                advanceSimulation()
            }
        }
        .frame(width: size.width, height: size.height)
    }

    // MARK: - Layered Optical Glass Renderer

    private func drawGlassPane(_ ctx: GraphicsContext, rect: CGRect, now: Date) {
        let parallax = reduceMotion ? CGSize.zero : parallaxOffset

        // 1. Crisp outdoor picture-book scene seen through cleared glass (with subtle parallax!)
        WindowFogArt.draw(page.rawValue, in: rect, ctx: ctx, parallax: parallax)

        // 2. Blurred outdoor scene + milky breath condensation masked smoothly by continuous `fog` field
        if let fogOverlayImage {
            ctx.drawLayer { layer in
                WindowFogArt.drawBlurred(page.rawValue, in: rect, ctx: layer, parallax: parallax)
                // Milky condensation scattering tint over the blurred outdoor scene
                layer.fill(
                    Path(rect),
                    with: .linearGradient(
                        Gradient(colors: [
                            Color(hex: 0xE6F2F4).opacity(0.62),
                            Color(hex: 0xCFE4EA).opacity(0.72)
                        ]),
                        startPoint: rect.origin,
                        endPoint: CGPoint(x: rect.midX, y: rect.maxY)
                    )
                )
                // Crisp Retina micro-droplet condensation frost detail (clears cleanly with fog mask)
                if let mistTile = WindowFogSimulation.microMistTileImage {
                    layer.drawLayer { mistCtx in
                        mistCtx.opacity = 0.22
                        let tw = CGFloat(mistTile.width)
                        let th = CGFloat(mistTile.height)
                        if tw > 0, th > 0 {
                            let mistImg = Image(decorative: mistTile, scale: 1.0)
                            for y in stride(from: rect.minY, to: rect.maxY, by: th) {
                                for x in stride(from: rect.minX, to: rect.maxX, by: tw) {
                                    mistCtx.draw(mistImg, in: CGRect(x: x, y: y, width: tw, height: th))
                                }
                            }
                        }
                    }
                }
                // Mask blurred milky glass smoothly by continuous condensation density (zero cutouts!)
                layer.blendMode = .destinationIn
                layer.draw(Image(decorative: fogOverlayImage, scale: 1.0), in: rect)
            }
            // Add delicate micro-droplet frost light scatter directly from overlay
            var scatter = ctx
            scatter.opacity = 0.42
            scatter.draw(Image(decorative: fogOverlayImage, scale: 1.0), in: rect)
        }

        // 3. Streaky displaced water film trails along finger wipes & rivulet edges
        if let waterFilmImage {
            ctx.draw(Image(decorative: waterFilmImage, scale: 1.0), in: rect)
        }

        // 4. Physical coalescing & gravity-running water droplets
        drawDroplets(ctx, in: rect)

        // 5. Expanding warm breath bloom cloud when Breath button is pressed/held
        if let breathBloomTime, !reduceMotion {
            let elapsed = now.timeIntervalSince(breathBloomTime)
            if elapsed < WindowFogDetails.breathDuration {
                let cloud = WindowFogDetails.breathCloud(in: rect, elapsed: elapsed)
                if !cloud.isNull {
                    let fade = max(0, 1.0 - elapsed / WindowFogDetails.breathDuration)
                    ctx.fill(
                        Path(ellipseIn: cloud),
                        with: .radialGradient(
                            Gradient(colors: [
                                Color.white.opacity(0.45 * fade),
                                Color(hex: 0xD7ECEF).opacity(0.24 * fade),
                                Color.clear
                            ]),
                            center: CGPoint(x: cloud.midX, y: cloud.midY),
                            startRadius: 4,
                            endRadius: max(cloud.width, cloud.height) * 0.5
                        )
                    )
                }
            }
        }

        // 6. Cold glass cues: frosty ice-rim corners + warm cozy room reflection near the sill
        drawColdGlassAndWarmRoomCues(ctx, in: rect)

        // Crisp glass pane seating line
        ctx.stroke(Path(rect.insetBy(dx: 1, dy: 1)), with: .color(Color(hex: 0x5D5665)), lineWidth: 2)
    }

    private func drawDroplets(_ ctx: GraphicsContext, in rect: CGRect) {
        let minDim = min(rect.width, rect.height)
        for drop in simulation.droplets {
            let cx = rect.minX + CGFloat(drop.x) * rect.width
            let cy = rect.minY + CGFloat(drop.y) * rect.height
            let r = max(2.0, CGFloat(drop.radius) * minDim)
            let stretch: CGFloat = drop.isRunning ? 1.65 : 1.15
            let w = r * 1.85
            let h = r * 1.85 * stretch
            let box = CGRect(x: cx - w * 0.5, y: cy - h * 0.55, width: w, height: h)

            // Soft offset refraction shadow on glass
            ctx.fill(
                Path(ellipseIn: box.offsetBy(dx: 1.5, dy: 2.2)),
                with: .color(Color(hex: 0x345668).opacity(0.35))
            )
            // Translucent clear water dome
            ctx.fill(
                Path(ellipseIn: box),
                with: .color(Color(hex: 0xD0E8F0).opacity(0.36))
            )
            // Subtle lower refractive rim arc
            let rimArc = Path(ellipseIn: box).trimmedPath(from: 0.06, to: 0.44)
            ctx.stroke(
                rimArc,
                with: .color(Color(hex: 0x548094).opacity(0.49)),
                style: StrokeStyle(lineWidth: max(1.2, r * 0.24), lineCap: .round)
            )
            // Crisp top-left glass specular crescent
            let spec = CGRect(
                x: box.minX + box.width * 0.18,
                y: box.minY + box.height * 0.14,
                width: max(1.6, box.width * 0.36),
                height: max(1.6, box.height * 0.26)
            )
            ctx.fill(Path(ellipseIn: spec), with: .color(Color.white.opacity(0.93)))
            // Subtle bottom internal caustic glint
            let glint = CGRect(
                x: box.minX + box.width * 0.36,
                y: box.maxY - box.height * 0.24,
                width: max(1.2, box.width * 0.30),
                height: max(1.0, box.height * 0.14)
            )
            ctx.fill(Path(ellipseIn: glint), with: .color(Color(hex: 0xEEFCFF).opacity(0.71)))
        }
    }

    private func drawColdGlassAndWarmRoomCues(_ ctx: GraphicsContext, in rect: CGRect) {
        // Icy frosty corners (cold outdoor winter/morning glass)
        let cornerRadius = min(rect.width, rect.height) * 0.36
        let corners = [
            CGPoint(x: rect.minX, y: rect.minY),
            CGPoint(x: rect.maxX, y: rect.minY),
            CGPoint(x: rect.minX, y: rect.maxY),
            CGPoint(x: rect.maxX, y: rect.maxY)
        ]
        for corner in corners {
            ctx.fill(
                Path(rect),
                with: .radialGradient(
                    Gradient(colors: [
                        Color(hex: 0xEAF6FA).opacity(0.46),
                        Color(hex: 0xCFE8F2).opacity(0.18),
                        Color.clear
                    ]),
                    center: corner,
                    startRadius: 4,
                    endRadius: cornerRadius
                )
            )
        }

        // Warm interior lamp glow softly washing up from the cozy wooden sill
        ctx.fill(
            Path(rect),
            with: .linearGradient(
                Gradient(colors: [
                    Color.clear,
                    Color(hex: 0xFFE3A8).opacity(0.08),
                    Color(hex: 0xFFCE78).opacity(0.18)
                ]),
                startPoint: CGPoint(x: rect.midX, y: rect.height * 0.70),
                endPoint: CGPoint(x: rect.midX, y: rect.maxY)
            )
        )
    }

    private func drawWarmInteriorFrameGlow(_ ctx: GraphicsContext, bounds: CGRect, pane: CGRect) {
        let sillGlow = CGRect(x: 0, y: pane.maxY, width: bounds.width, height: max(1, bounds.maxY - pane.maxY))
        ctx.fill(
            Path(sillGlow),
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0xFFE5A8).opacity(0.26), Color.clear]),
                startPoint: CGPoint(x: bounds.midX, y: sillGlow.minY),
                endPoint: CGPoint(x: bounds.midX, y: sillGlow.maxY)
            )
        )
    }

    // MARK: - Touch, Physics & Snapshot Actions

    private func handleWipeTouch(at location: CGPoint, in size: CGSize) {
        guard phase == .active, !choosing, size.width > 0, size.height > 0,
              location.x.isFinite, location.y.isFinite else { return }
        guard CGRect(origin: .zero, size: size).contains(location) else {
            lastWipePoint = nil
            return
        }

        let now = ProcessInfo.processInfo.systemUptime
        let normalized = CGPoint(x: location.x / size.width, y: location.y / size.height)

        // Subtle outside scene parallax responding to viewing angle / touch position
        targetParallax = CGSize(
            width: (0.5 - normalized.x) * 14.0,
            height: (0.5 - normalized.y) * 9.0
        )

        if !isWiping {
            isWiping = true
            lastWipePoint = normalized
            lastWipeTime = now
            lastStepTime = now
            let res = simulation.wipe(from: normalized, to: normalized, speed: 0.25)
            refreshOverlays()
            if res > 0.05 { WindowFogSound.shared.playTouch() }
            else { WindowFogSound.shared.playDab() }
            return
        }

        let previous = lastWipePoint ?? normalized
        let dt = max(0.008, now - lastWipeTime)
        let dist = hypot(Float(normalized.x - previous.x), Float(normalized.y - previous.y))
        let speed = dist / Float(dt)

        if dist > 0.0015 {
            let resistance = simulation.wipe(from: previous, to: normalized, speed: speed)
            refreshOverlays()
            if resistance > 0.04 {
                WindowFogSound.shared.playSqueak(speed: speed, resistance: resistance)
            }
        }

        lastWipePoint = normalized
        lastWipeTime = now
    }

    private func endWipe() {
        guard isWiping else { return }
        isWiping = false
        lastWipePoint = nil
        targetParallax = .zero
    }

    private func triggerBreathPuff(strength: Float) {
        simulation.applyBreathPuff(strength: strength)
        breathBloomTime = Date()
        refreshOverlays()
        WindowFogSound.shared.playBreathHuff()
    }

    private func advanceSimulation() {
        let now = ProcessInfo.processInfo.systemUptime
        let dt = Float(max(0.004, min(0.06, now - lastStepTime)))
        lastStepTime = now

        if isBreathing {
            simulation.applyBreathPuff(strength: min(0.55, dt * 3.8))
            if breathBloomTime == nil || Date().timeIntervalSince(breathBloomTime ?? .distantPast) > 0.48 {
                breathBloomTime = Date()
                WindowFogSound.shared.playBreathHuff()
            }
        }

        simulation.step(dt: dt)

        // Smooth parallax interpolation
        let lerp = CGFloat(min(1.0, dt * 6.5))
        parallaxOffset = CGSize(
            width: parallaxOffset.width + (targetParallax.width - parallaxOffset.width) * lerp,
            height: parallaxOffset.height + (targetParallax.height - parallaxOffset.height) * lerp
        )

        if let plinkMass = simulation.consumePlinkMass() {
            WindowFogSound.shared.playDropletPlink(mass: plinkMass)
        }

        if simulation.consumeDirty() {
            refreshOverlays()
        }
    }

    private func refreshOverlays() {
        fogOverlayImage = simulation.renderFogOverlayImage()
        waterFilmImage = simulation.renderWaterFilmImage()
    }

    // MARK: - Photo Snapshot Capture (Temporary Fog -> Saved Snapshot)

    @MainActor
    private func captureSnapshot(surface: CGSize) {
        endWipe()
        let pane = WindowFogDetails.pane(in: surface)
        let renderSize = CGSize(width: max(600, pane.width), height: max(400, pane.height))
        let snapCanvas = Canvas { ctx, size in
            drawGlassPane(ctx, rect: CGRect(origin: .zero, size: size), now: Date())
        }
        .frame(width: renderSize.width, height: renderSize.height)

        let renderer = ImageRenderer(content: snapCanvas)
        renderer.scale = 1.5
        if let image = renderer.uiImage {
            let shot = WindowFogSnapshot(scene: page, image: image, takenAt: Date())
            snapshots.insert(shot, at: 0)
            if snapshots.count > 12 { snapshots.removeLast() }
            Sound.shared.play(.pop, volume: 0.45)
            Sound.shared.pop()
            if !reduceMotion {
                flashOpacity = 0.72
                withAnimation(.easeOut(duration: 0.28)) { flashOpacity = 0 }
            }
        }
    }

    private func snapshotViewer(_ snap: WindowFogSnapshot) -> some View {
        VStack(spacing: 14) {
            HStack {
                Text("Window Photo")
                    .font(.storyDisplay(22))
                    .foregroundStyle(Theme.ink)
                Spacer()
                Button("Done") { viewingSnapshot = nil }
                    .font(.storyLabel(17))
                    .foregroundStyle(Theme.ink)
            }
            Image(uiImage: snap.image)
                .resizable()
                .scaledToFit()
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Theme.ink, lineWidth: 3))
            Button {
                let img = snap.image
                viewingSnapshot = nil
                exportRequest = CaregiverPhotoGate.Request { auth in
                    PhotoSaver.save(image: img, authorization: auth) { res in
                        exportResult = res
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    ChromeIcon(name: "lock.fill", size: 16)
                    Text("Grown-ups: Save Copy to Photos")
                        .font(.storyLabel(16))
                }
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(Theme.mint, in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.ink, lineWidth: 2))
            }
            .buttonStyle(Squish())
        }
        .padding(20)
        .background(Theme.cream.ignoresSafeArea())
    }
}
