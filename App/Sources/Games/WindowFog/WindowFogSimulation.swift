import CoreGraphics
import Foundation

/// A physical water condensation droplet on cold glass that can coalesce with neighbors
/// and run downward under gravity, carving a clear rivulet trail through the fog.
struct FogDroplet: Identifiable, Equatable {
    let id: Int
    var x: Float         // normalized [0, 1]
    var y: Float         // normalized [0, 1]
    var mass: Float      // controls size & gravity breakaway threshold
    var vy: Float        // normalized downward velocity (units/sec)
    var wobblePhase: Float
    var age: Float = 0
    var trailCooldown: Float = 0

    /// Visual radius in normalized height units.
    var radius: Float {
        0.0065 + 0.0115 * powf(max(0.05, min(2.2, mass)), 0.36)
    }

    var isRunning: Bool { vy > 0.012 }
}

/// Real-time condensation-on-glass simulation:
/// - Full-pane milky breath condensation with heavier breath center & micro-droplet texture
/// - Finger wipe with directional streak ridges + displaced water film edges (no clean mask cutout)
/// - Coalescing gravity droplets that run down carving clear rivulets and re-fogging trails behind them
/// - Edge-first re-misting over ~25-45s + interactive breath-puff fogging
/// - Zero grid-cell mask reveal.
final class WindowFogSimulation {
    static let gridWidth = 192
    static let gridHeight = 120
    static let cellCount = gridWidth * gridHeight
    static let maxDroplets = 96
    static let runMassThreshold: Float = 0.44

    let width = WindowFogSimulation.gridWidth
    let height = WindowFogSimulation.gridHeight

    /// Continuous condensation density [0 = glass-clear, 1 = dense milky fog].
    private(set) var fog: [Float]
    /// Displaced water film along wipe edges & rivulets [0...1] for glossy streaks.
    private(set) var waterFilm: [Float]
    /// Static cold-glass micro-droplet condensation grain [0...1].
    private let microGrain: [Float]
    /// Target equilibrium condensation profile (heavier where warm breath hit + frosty corners).
    private let breathProfile: [Float]

    private var nextFog: [Float]
    private var fogMaskBuffer: [UInt8]
    private var filmBuffer: [UInt8]

    private(set) var droplets: [FogDroplet] = []
    private var nextDropletID = 1
    private var wipeAccumDistance: Float = 0
    private var rngState: UInt32 = 0x5A17_9C3D
    private(set) var overlaysDirty = true

    /// Count of droplet coalescences/runs since last query (used to trigger crystalline plinks).
    private(set) var pendingPlinkMass: Float?

    init() {
        let n = Self.cellCount
        microGrain = Self.buildMicroDropletGrain(width: Self.gridWidth, height: Self.gridHeight)
        breathProfile = Self.buildBreathProfile(width: Self.gridWidth, height: Self.gridHeight)
        fog = breathProfile
        nextFog = breathProfile
        waterFilm = [Float](repeating: 0, count: n)
        fogMaskBuffer = [UInt8](repeating: 255, count: n * 4)
        filmBuffer = [UInt8](repeating: 0, count: n * 4)
        seedAmbientBeads()
    }

    func resetToFullBreathFog() {
        fog = breathProfile
        nextFog = breathProfile
        for i in 0..<Self.cellCount { waterFilm[i] = 0 }
        droplets.removeAll()
        seedAmbientBeads()
        overlaysDirty = true
    }

    func consumeDirty() -> Bool {
        defer { overlaysDirty = false }
        return overlaysDirty
    }

    func consumePlinkMass() -> Float? {
        defer { pendingPlinkMass = nil }
        return pendingPlinkMass
    }

    // MARK: - Finger Wipe with Streaks, Film Trails & Bead Spawning

    /// Wipe condensation along a finger segment (`from` -> `to`, normalized 0...1).
    /// Returns average cleared resistance in [0, 1] for squeak audio & rigid haptic scaling.
    @discardableResult
    func wipe(from: CGPoint, to: CGPoint, speed: Float) -> Float {
        guard from.x.isFinite, from.y.isFinite, to.x.isFinite, to.y.isFinite else { return 0 }
        let dx = Float(to.x - from.x)
        let dy = Float(to.y - from.y)
        let dist = hypot(dx, dy)
        let dirX: Float = dist > 0.0005 ? dx / dist : 1.0
        let dirY: Float = dist > 0.0005 ? dy / dist : 0.0
        let perpX: Float = -dirY
        let perpY: Float = dirX

        let steps = max(1, Int(ceil(dist * Float(width) * 0.85)))
        let radius: Float = max(5.5, min(9.8, 8.6 - speed * 1.1))
        var clearedTotal: Float = 0
        var clearedSamples = 0

        for s in 0...steps {
            let t = steps == 0 ? 1.0 : Float(s) / Float(steps)
            let nx = Float(from.x) + dx * t
            let ny = Float(from.y) + dy * t
            let res = stampFingerStreak(nx: nx, ny: ny, perpX: perpX, perpY: perpY, radius: radius)
            clearedTotal += res
            clearedSamples += 1
        }

        let avgResistance = clearedSamples > 0 ? clearedTotal / Float(clearedSamples) : 0
        wipeAccumDistance += dist

        // Spawn condensation beads along the lower/outer rim of the finger wipe where fog was pushed aside!
        if avgResistance > 0.06 && (wipeAccumDistance >= 0.042 || dist < 0.004) {
            wipeAccumDistance = 0
            let side: Float = (nextRand() > 0.5) ? 1.0 : -1.0
            let offsetR = (radius / Float(width)) * 0.92
            let bx = max(0.02, min(0.98, Float(to.x) + perpX * offsetR * side + (nextRand() - 0.5) * 0.01))
            let by = max(0.02, min(0.95, Float(to.y) + perpY * offsetR * side + offsetR * 0.35))
            // Heavier cleared fog builds bigger droplets faster so they coalesce & run!
            let mass = 0.24 + avgResistance * 0.34 + nextRand() * 0.16
            spawnDroplet(x: bx, y: by, mass: mass)
        }

        // Nudging existing droplets under the finger pushes & merges water into them!
        for i in 0..<droplets.count {
            let d = hypot(droplets[i].x - Float(to.x), droplets[i].y - Float(to.y))
            if d < 0.055 {
                droplets[i].mass = min(2.0, droplets[i].mass + avgResistance * 0.16)
                droplets[i].x = max(0.02, min(0.98, droplets[i].x + dx * 0.35))
                droplets[i].y = max(0.02, min(0.98, droplets[i].y + dy * 0.35))
            }
        }

        overlaysDirty = true
        return min(1.0, avgResistance * 2.2)
    }

    private func stampFingerStreak(nx: Float, ny: Float, perpX: Float, perpY: Float, radius: Float) -> Float {
        let cx = nx * Float(width - 1)
        let cy = ny * Float(height - 1)
        let rInt = Int(ceil(radius * 1.35)) + 1
        let minX = max(1, Int(floor(cx)) - rInt)
        let maxX = min(width - 2, Int(ceil(cx)) + rInt)
        let minY = max(1, Int(floor(cy)) - rInt)
        let maxY = min(height - 2, Int(ceil(cy)) + rInt)
        guard minX <= maxX, minY <= maxY else { return 0 }

        var clearedSum: Float = 0
        var touched = 0

        for y in minY...maxY {
            let dy = Float(y) - cy
            let row = y * width
            for x in minX...maxX {
                let dx = Float(x) - cx
                let dist = hypot(dx, dy)
                guard dist < radius * 1.32 else { continue }
                let idx = row + x

                if dist < radius {
                    let u = dist / radius
                    // Finger pad streak ridges perpendicular to wipe motion (authentic streaky glass wipe!)
                    let cross = (dx * perpX + dy * perpY) / max(1.0, radius)
                    let streakWave = 0.5 + 0.5 * sin(cross * 15.5 + 0.7) * cos(cross * 7.2)
                    let edgeSoft = max(0, 1.0 - u * u)
                    // Core clears cleanly, while subtle thin film streaks remain along fingertip ridges
                    let clearStrength = edgeSoft * (0.74 + 0.26 * (1.0 - streakWave * 0.55))
                    let oldFog = fog[idx]
                    let residualStreak = streakWave * 0.11 * (0.35 + 0.65 * u)
                    let newFog = max(residualStreak, oldFog * (1.0 - clearStrength))
                    let removed = max(0, oldFog - newFog)
                    fog[idx] = newFog
                    if removed > 0.01 {
                        // Thin wet film streak lingers right along wiped finger ridges
                        waterFilm[idx] = min(1.0, waterFilm[idx] + removed * (0.28 + 0.35 * streakWave))
                        clearedSum += removed
                        touched += 1
                    }
                } else {
                    // Displaced condensation piles up into a wet beaded rim right outside the finger edge!
                    let rimU = (dist - radius) / (radius * 0.32)
                    let rim = max(0, 1.0 - rimU)
                    waterFilm[idx] = min(1.0, waterFilm[idx] + rim * 0.22)
                    fog[idx] = min(1.0, fog[idx] + rim * 0.025)
                }
            }
        }
        return touched > 0 ? clearedSum / Float(touched) : 0
    }

    // MARK: - Breath Puff (Instant Warm Condensation Bloom)

    /// Warm breath huff from lower-center blooms fresh dense condensation across the glass!
    func applyBreathPuff(strength: Float = 1.0, center: CGPoint = CGPoint(x: 0.5, y: 0.68)) {
        let cx = Float(center.x) * Float(width - 1)
        let cy = Float(center.y) * Float(height - 1)
        let rx = Float(width) * 0.68
        let ry = Float(height) * 0.76
        let amount = max(0.08, min(1.0, strength))

        for y in 0..<height {
            let dy = (Float(y) - cy) / ry
            let row = y * width
            for x in 0..<width {
                let dx = (Float(x) - cx) / rx
                let d2 = dx * dx + dy * dy
                let falloff = exp(-d2 * 1.15)
                let idx = row + x
                let target = max(breathProfile[idx], 0.88 + 0.12 * microGrain[idx])
                let blend = min(1.0, amount * (0.42 + 0.58 * falloff))
                fog[idx] = fog[idx] + (target - fog[idx]) * blend
                waterFilm[idx] *= (1.0 - blend * 0.7)
            }
        }

        // Fresh warm breath spawns fine condensation beads across the lower pane
        if droplets.count < Self.maxDroplets - 6 {
            for _ in 0..<4 {
                let bx = 0.16 + nextRand() * 0.68
                let by = 0.24 + nextRand() * 0.58
                spawnDroplet(x: bx, y: by, mass: 0.16 + nextRand() * 0.18)
            }
        }
        overlaysDirty = true
    }

    // MARK: - Physics Tick (Droplet Gravity Runs, Coalescence, Rivulets & Edge-First Re-Misting)

    /// Advance condensation & droplet physics by `dt` seconds.
    func step(dt rawDt: Float) {
        guard rawDt.isFinite, rawDt > 0 else { return }
        let dt = min(0.08, rawDt)

        let dropletsChanged = stepDroplets(dt: dt)
        let mistChanged = stepRemisting(dt: dt)
        if dropletsChanged || mistChanged {
            overlaysDirty = true
        }
    }

    private func stepDroplets(dt: Float) -> Bool {
        guard !droplets.isEmpty else { return false }
        var changed = false
        var shed: [(Float, Float, Float)] = []

        // 1. Update gravity, organic wobble, rivulet carving & collect shed micro-beads safely
        for i in 0..<droplets.count {
            droplets[i].age += dt
            droplets[i].trailCooldown = max(0, droplets[i].trailCooldown - dt)

            if droplets[i].mass >= Self.runMassThreshold {
                // Gravity overcomes surface tension; heavier drops accelerate faster!
                let excess = droplets[i].mass - Self.runMassThreshold
                let targetVy = min(0.42, 0.085 + excess * 0.34)
                droplets[i].vy += (targetVy - droplets[i].vy) * min(1.0, dt * 4.5)
                droplets[i].wobblePhase += dt * (7.0 + excess * 4.0)

                let prevX = droplets[i].x
                let prevY = droplets[i].y
                let meander = sin(droplets[i].wobblePhase) * 0.018 * dt
                droplets[i].x = max(0.015, min(0.985, prevX + meander))
                droplets[i].y = prevY + droplets[i].vy * dt
                changed = true

                // Carve a crisp clear rivulet trail through the fog!
                let absorbed = carveRivulet(fromX: prevX, fromY: prevY,
                                            toX: droplets[i].x, toY: droplets[i].y,
                                            radiusPx: max(1.6, droplets[i].radius * Float(height) * 0.85))
                // Picking up fog adds tiny mass; shedding trail loses tiny mass
                droplets[i].mass = max(0.18, min(2.2, droplets[i].mass + absorbed * 0.045 - dt * 0.025))

                // Defer shedding tiny stationary bead until loop finishes
                if droplets[i].trailCooldown <= 0 && droplets[i].mass > 0.56 && (droplets.count + shed.count) < Self.maxDroplets {
                    droplets[i].trailCooldown = 0.28 + nextRand() * 0.24
                    droplets[i].mass -= 0.06
                    shed.append((prevX, prevY, 0.14 + nextRand() * 0.08))
                }
            } else {
                // Stationary bead gently slows and waits for coalescence
                if droplets[i].vy > 0.0005 { changed = true }
                droplets[i].vy *= max(0, 1.0 - dt * 8.0)
            }
        }

        for (sx, sy, sm) in shed {
            spawnDroplet(x: sx, y: sy, mass: sm)
        }

        // 2. Coalescence: nearby droplets merge into one larger drop (which then runs!)
        var merged = [Bool](repeating: false, count: droplets.count)
        let count = droplets.count
        for i in 0..<count {
            if merged[i] { continue }
            for j in (i + 1)..<count {
                if merged[j] { continue }
                let dx = (droplets[i].x - droplets[j].x) * (Float(width) / Float(height))
                let dy = droplets[i].y - droplets[j].y
                let threshold = (droplets[i].radius + droplets[j].radius) * 1.18
                if dx * dx + dy * dy <= threshold * threshold {
                    let totalMass = min(2.2, droplets[i].mass + droplets[j].mass)
                    let w1 = droplets[i].mass / max(0.001, totalMass)
                    let w2 = 1.0 - w1
                    let wasBelow = droplets[i].mass < Self.runMassThreshold && droplets[j].mass < Self.runMassThreshold
                    droplets[i].x = droplets[i].x * w1 + droplets[j].x * w2
                    droplets[i].y = droplets[i].y * w1 + droplets[j].y * w2
                    droplets[i].vy = max(droplets[i].vy, droplets[j].vy)
                    droplets[i].mass = totalMass
                    merged[j] = true
                    changed = true
                    if wasBelow && totalMass >= Self.runMassThreshold {
                        pendingPlinkMass = max(pendingPlinkMass ?? 0, totalMass)
                    }
                }
            }
        }

        var kept: [FogDroplet] = []
        kept.reserveCapacity(droplets.count)
        for i in 0..<droplets.count where !merged[i] {
            let d = droplets[i]
            // Remove droplets that ran off the bottom sill or evaporated very old tiny beads
            if d.y < 1.01 && (d.mass > 0.11 || d.age < 32) {
                kept.append(d)
            } else {
                changed = true
            }
        }
        droplets = kept
        return changed
    }

    private func carveRivulet(fromX: Float, fromY: Float, toX: Float, toY: Float, radiusPx: Float) -> Float {
        let ax = fromX * Float(width - 1), ay = fromY * Float(height - 1)
        let bx = toX * Float(width - 1), by = toY * Float(height - 1)
        let steps = max(1, Int(ceil(hypot(bx - ax, by - ay) * 1.4)))
        let rInt = max(1, Int(ceil(radiusPx)))
        var swept: Float = 0

        for s in 0...steps {
            let t = steps == 0 ? 1.0 : Float(s) / Float(steps)
            let cx = ax + (bx - ax) * t
            let cy = ay + (by - ay) * t
            let minX = max(1, Int(floor(cx)) - rInt)
            let maxX = min(width - 2, Int(ceil(cx)) + rInt)
            let minY = max(1, Int(floor(cy)) - rInt)
            let maxY = min(height - 2, Int(ceil(cy)) + rInt)
            guard minX <= maxX, minY <= maxY else { continue }
            for y in minY...maxY {
                let dy = Float(y) - cy
                let row = y * width
                for x in minX...maxX {
                    let dx = Float(x) - cx
                    let dist = hypot(dx, dy)
                    guard dist <= radiusPx else { continue }
                    let u = dist / max(0.5, radiusPx)
                    let clear = 1.0 - u * u
                    let idx = row + x
                    let old = fog[idx]
                    let next = min(old, max(0.03, old * (1.0 - clear * 0.92)))
                    swept += max(0, old - next)
                    fog[idx] = next
                    waterFilm[idx] = min(1.0, waterFilm[idx] + clear * 0.36)
                }
            }
        }
        return swept
    }

    /// Cleared areas reform condensation over ~25-45s, EDGES FIRST (diffusion from foggy perimeter
    /// plus gentle uniform cool-glass re-misting), while thin water film streaks slowly evaporate.
    private func stepRemisting(dt: Float) -> Bool {
        let w = width
        let h = height
        nextFog = fog
        var changed = false

        // Tuned so thin rivulets & wipe edges visibly haze back in ~12-20s and full pane ~30-48s
        let edgeCreepRate = dt * 0.52
        let ambientCondenseRate = dt * 0.022
        let filmDecay = max(0, 1.0 - dt * 0.28)

        for y in 1..<(h - 1) {
            let row = y * w
            for x in 1..<(w - 1) {
                let i = row + x
                let oldFilm = waterFilm[i]
                if oldFilm > 0.0005 {
                    let nextFilm = oldFilm * filmDecay
                    waterFilm[i] = nextFilm < 0.0005 ? 0 : nextFilm
                    if abs(oldFilm - waterFilm[i]) > 0.0002 { changed = true }
                } else {
                    waterFilm[i] = 0
                }
                let fi = fog[i]
                let target = breathProfile[i]
                guard fi < target else { continue }

                let avgNeighbors = (fog[i - 1] + fog[i + 1] + fog[i - w] + fog[i + w]) * 0.25
                // Edge-first inward misting: only pulls upward where neighbors are foggier!
                let edgePull = max(0, avgNeighbors - fi) * edgeCreepRate
                // Ambient cold-glass condensation modulated slightly by micro-droplet grain
                let ambient = (target - fi) * ambientCondenseRate * (0.75 + 0.50 * microGrain[i])
                let nf = min(target, fi + edgePull + ambient)
                if abs(nf - fi) > 0.0002 { changed = true }
                nextFog[i] = nf
            }
        }
        fog = nextFog
        return changed
    }

    private func spawnDroplet(x: Float, y: Float, mass: Float) {
        if droplets.count >= Self.maxDroplets {
            // Recycle oldest small stationary bead
            if let victim = droplets.indices.min(by: { droplets[$0].mass < droplets[$1].mass }) {
                droplets.remove(at: victim)
            }
        }
        let d = FogDroplet(
            id: nextDropletID,
            x: max(0.02, min(0.98, x)),
            y: max(0.02, min(0.96, y)),
            mass: max(0.12, min(1.8, mass)),
            vy: 0,
            wobblePhase: nextRand() * 6.28
        )
        nextDropletID += 1
        droplets.append(d)
    }

    private func seedAmbientBeads() {
        for _ in 0..<24 {
            let bx = 0.05 + nextRand() * 0.90
            let by = 0.06 + nextRand() * 0.84
            // Small stationary condensation beads waiting to be collected & merged by a wipe!
            spawnDroplet(x: bx, y: by, mass: 0.14 + nextRand() * 0.22)
        }
    }

    // MARK: - Rendering Smooth Condensation Alpha + Streak Film Layer

    /// Render the milky frosted condensation overlay (alpha driven smoothly by continuous `fog` field
    /// + micro-droplet speckle + icy edge vignette — zero hard cutout edges or stair-steps!).
    func renderFogOverlayImage() -> CGImage? {
        let w = width
        let h = height
        for y in 0..<h {
            let ny = Float(y) / Float(h - 1)
            let dyEdge = abs(ny - 0.5) * 2.0
            let row = y * w
            for x in 0..<w {
                let nx = Float(x) / Float(w - 1)
                let dxEdge = abs(nx - 0.5) * 2.0
                let i = row + x
                let f = fog[i]
                let grain = microGrain[i]

                // Frosty pale-ice crystallization around cold corners/edges
                let edgeDist = max(dxEdge, dyEdge)
                let frostEdge = max(0, (edgeDist - 0.78) / 0.22)
                let frostBoost = frostEdge * frostEdge * (0.20 + 0.16 * grain)

                let density = min(1.0, max(0, f * (0.86 + 0.14 * grain) + frostBoost))
                let alpha = min(0.92, density * 0.88)

                // Cool milky condensation tint, subtly warmer near breath center & icier at corners
                let r: Float = 0.86 + 0.10 * grain + 0.04 * (1.0 - frostEdge)
                let g: Float = 0.92 + 0.06 * grain
                let b: Float = 0.95 + 0.04 * grain + 0.02 * frostEdge

                let aByte = UInt8(max(0, min(255, Int((alpha * 255.0).rounded()))))
                let p = i * 4
                fogMaskBuffer[p]     = UInt8(max(0, min(255, Int((r * Float(aByte)).rounded()))))
                fogMaskBuffer[p + 1] = UInt8(max(0, min(255, Int((g * Float(aByte)).rounded()))))
                fogMaskBuffer[p + 2] = UInt8(max(0, min(255, Int((b * Float(aByte)).rounded()))))
                fogMaskBuffer[p + 3] = aByte
            }
        }
        return Self.makeCGImage(from: fogMaskBuffer, width: w, height: h)
    }

    /// Render subtle glossy water-film streaks & wipe-edge sheen trails.
    func renderWaterFilmImage() -> CGImage? {
        let w = width
        let h = height
        for i in 0..<Self.cellCount {
            let film = waterFilm[i]
            let p = i * 4
            if film < 0.04 {
                filmBuffer[p] = 0; filmBuffer[p + 1] = 0; filmBuffer[p + 2] = 0; filmBuffer[p + 3] = 0
                continue
            }
            let a = min(0.38, film * 0.36)
            let aByte = UInt8(max(0, min(255, Int((a * 255.0).rounded()))))
            filmBuffer[p]     = UInt8(Int(Float(aByte) * 0.88))
            filmBuffer[p + 1] = UInt8(Int(Float(aByte) * 0.96))
            filmBuffer[p + 2] = aByte
            filmBuffer[p + 3] = aByte
        }
        return Self.makeCGImage(from: filmBuffer, width: w, height: h)
    }

    // MARK: - Diagnostics for Tests & Material Verification

    func fogDensity(at point: CGPoint) -> Float {
        let x = max(0, min(width - 1, Int((Float(point.x) * Float(width - 1)).rounded())))
        let y = max(0, min(height - 1, Int((Float(point.y) * Float(height - 1)).rounded())))
        return fog[y * width + x]
    }

    var averageFogDensity: Float {
        var sum: Float = 0
        for f in fog { sum += f }
        return sum / Float(Self.cellCount)
    }

    var runningDropletCount: Int {
        droplets.filter(\.isRunning).count
    }

    /// Expose controlled droplet spawning for unit tests (verifying coalescence + gravity rivulets).
    func addTestDroplet(x: Float, y: Float, mass: Float) {
        spawnDroplet(x: x, y: y, mass: mass)
        overlaysDirty = true
    }

    // MARK: - Helpers

    private func nextRand() -> Float {
        rngState = rngState &* 1664525 &+ 1013904223
        return Float((rngState >> 8) & 0xFFFF) / 65535.0
    }

    private static func makeCGImage(from bytes: [UInt8], width: Int, height: Int) -> CGImage? {
        let data = Data(bytes)
        guard let provider = CGDataProvider(data: data as CFData) else { return nil }
        return CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider,
            decode: nil,
            shouldInterpolate: true,
            intent: .defaultIntent
        )
    }

    private static func buildMicroDropletGrain(width: Int, height: Int) -> [Float] {
        func hash(_ x: Int, _ y: Int) -> Float {
            var n = UInt32(truncatingIfNeeded: x) &* 2_654_435_761 &+ UInt32(truncatingIfNeeded: y) &* 2_246_822_519
            n = (n ^ (n >> 15)) &* 3_266_489_917
            n = n ^ (n >> 13)
            return Float(n & 0xFFFF) / 65535.0
        }
        var out = [Float](repeating: 0.5, count: width * height)
        for y in 0..<height {
            for x in 0..<width {
                let h1 = hash(x, y)
                let h2 = hash(x / 2, y / 2)
                let h3 = hash(x / 5, y / 5)
                out[y * width + x] = h1 * 0.45 + h2 * 0.35 + h3 * 0.20
            }
        }
        return out
    }

    /// Cached 256x256 seamless micro-droplet condensation frost tile for Retina glass sharpness.
    static let microMistTileImage: CGImage? = buildMicroMistTile(size: 256)

    private static func buildMicroMistTile(size: Int) -> CGImage? {
        func hash(_ x: Int, _ y: Int) -> Float {
            var n = UInt32(truncatingIfNeeded: x) &* 2_654_435_761 &+ UInt32(truncatingIfNeeded: y) &* 2_246_822_519
            n = (n ^ (n >> 15)) &* 3_266_489_917
            n = n ^ (n >> 13)
            return Float(n & 0xFFFF) / 65535.0
        }
        var bytes = [UInt8](repeating: 0, count: size * size * 4)
        for y in 0..<size {
            for x in 0..<size {
                let hFine = hash(x & 255, y & 255)
                let hCell = hash((x / 2) & 127, (y / 2) & 127)
                // Crisp micro-droplet specular dots + misty vapor texture
                let glint = hFine > 0.84 ? (hFine - 0.84) / 0.16 : 0.0
                let mist = hCell * 0.42 + hFine * 0.25 + glint * 0.65
                let alpha = min(1.0, max(0.0, mist))
                let aByte = UInt8(max(0, min(255, Int((alpha * 255.0).rounded()))))
                let p = (y * size + x) * 4
                bytes[p]     = UInt8(Int(Float(aByte) * 0.94))
                bytes[p + 1] = UInt8(Int(Float(aByte) * 0.98))
                bytes[p + 2] = aByte
                bytes[p + 3] = aByte
            }
        }
        return makeCGImage(from: bytes, width: size, height: size)
    }

    /// Full-pane breath condensation: entire window is thoroughly fogged (0.80...1.0),
    /// heavier where warm breath landed in the lower-middle and frosty in the cold corners.
    private static func buildBreathProfile(width: Int, height: Int) -> [Float] {
        var out = [Float](repeating: 0.88, count: width * height)
        for y in 0..<height {
            let ny = Float(y) / Float(height - 1)
            for x in 0..<width {
                let nx = Float(x) / Float(width - 1)
                let bx = (nx - 0.5) / 0.48
                let by = (ny - 0.62) / 0.46
                let breathBoost = exp(-(bx * bx + by * by) * 0.9) * 0.14
                let cornerBoost = max(0, hypot(nx - 0.5, ny - 0.5) - 0.42) * 0.22
                out[y * width + x] = min(1.0, 0.82 + breathBoost + cornerBoost)
            }
        }
        return out
    }
}
