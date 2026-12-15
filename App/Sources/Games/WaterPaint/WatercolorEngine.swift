import CoreGraphics
import Foundation
import SwiftUI

/// Subtractive watercolor pan pigments stored as optical CMY absorption coefficients.
/// Blue + Yellow naturally mixes to vibrant Green via Beer-Lambert transmittance.
enum WatercolorPigment: String, CaseIterable, Codable, Identifiable {
    case cerulean
    case buttercup
    case coralRose
    case meadow
    case berryPlum
    case tangerine
    case cleanWater

    var id: String { rawValue }

    static var paintPans: [WatercolorPigment] {
        [.coralRose, .tangerine, .buttercup, .meadow, .cerulean, .berryPlum]
    }

    var accessibilityName: String {
        switch self {
        case .cerulean: return "Sky Blue watercolor"
        case .buttercup: return "Sunshine Yellow watercolor"
        case .coralRose: return "Coral Rose watercolor"
        case .meadow: return "Meadow Green watercolor"
        case .berryPlum: return "Lavender Plum watercolor"
        case .tangerine: return "Warm Tangerine watercolor"
        case .cleanWater: return "Clean Water Cup"
        }
    }

    /// Display color for the paint pan and loaded brush badge.
    var swatchHex: UInt32 {
        switch self {
        case .cerulean: return 0x2B9AD8
        case .buttercup: return 0xF5C838
        case .coralRose: return 0xE85872
        case .meadow: return 0x4CAE62
        case .berryPlum: return 0x915EC2
        case .tangerine: return 0xEE8B3B
        case .cleanWater: return 0xCBE8F2
        }
    }

    /// Subtractive absorption (C, M, Y) in [0, 1].
    var cmy: (c: Float, m: Float, y: Float) {
        switch self {
        case .cerulean:   return (0.88, 0.22, 0.03)
        case .buttercup:  return (0.02, 0.16, 0.92)
        case .coralRose:  return (0.05, 0.80, 0.40)
        case .meadow:     return (0.72, 0.08, 0.78)
        case .berryPlum:  return (0.44, 0.74, 0.08)
        case .tangerine:  return (0.03, 0.50, 0.88)
        case .cleanWater: return (0.00, 0.00, 0.00)
        }
    }

    var isWater: Bool { self == .cleanWater }
}

/// Tracks the physical brush's current pigment, water saturation, and depletion.
struct WatercolorBrushState: Equatable {
    var pigment: WatercolorPigment = .cerulean
    var pigmentLoad: Float = 0.95
    var waterLoad: Float = 0.92

    var hasUsableLoad: Bool { waterLoad > 0.06 }

    mutating func dip(in pan: WatercolorPigment) {
        pigment = pan
        if pan.isWater {
            pigmentLoad = 0.0
            waterLoad = 1.0
        } else {
            pigmentLoad = 1.0
            waterLoad = 0.94
        }
    }

    /// Deplete brush naturally as it travels normalized distance `distance` across paper.
    /// Forgiving for toddlers: ~2.1 screen widths of big painting before fading out.
    mutating func deplete(distance: Float, dwell: Float = 0) {
        let travelCost = max(0, distance) * 0.42
        let dwellCost = max(0, dwell) * 0.14
        if !pigment.isWater {
            pigmentLoad = max(0.04, pigmentLoad - travelCost * 1.08 - dwellCost * 0.7)
        }
        waterLoad = max(0.05, waterLoad - travelCost * 0.82 - dwellCost * 0.6)
    }
}

/// Compact persisted snapshot of dried permanent watercolor pigment on a scene.
struct WatercolorPaintingSnapshot: Codable, Equatable {
    let width: Int
    let height: Int
    /// Quantized CMY channels (0...255 representing 0...2.5 optical density) stored as Data.
    let dryC: Data
    let dryM: Data
    let dryY: Data

    var isValid: Bool {
        let expected = width * height
        return width > 0 && height > 0 && expected <= 65_536
            && dryC.count == expected && dryM.count == expected && dryY.count == expected
    }
}

struct WatercolorGalleryBoard: Codable, Equatable {
    private let version: Int
    private var paintings: [String: WatercolorPaintingSnapshot]

    init() {
        version = 1
        paintings = [:]
    }

    private enum CodingKeys: String, CodingKey { case version, paintings }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = try c.decode(Int.self, forKey: .version)
        paintings = try c.decode([String: WatercolorPaintingSnapshot].self, forKey: .paintings)
        guard version == 1, paintings.count <= 32,
              paintings.allSatisfy({ !$0.key.isEmpty && $0.value.isValid }) else {
            throw DecodingError.dataCorruptedError(forKey: .paintings, in: c, debugDescription: "Invalid watercolor board")
        }
    }

    func snapshot(for scene: WaterPaintScene) -> WatercolorPaintingSnapshot? {
        paintings[scene.rawValue]
    }

    mutating func set(_ snapshot: WatercolorPaintingSnapshot?, for scene: WaterPaintScene) -> Bool {
        if let snapshot {
            guard snapshot.isValid, paintings[scene.rawValue] != nil || paintings.count < 32 else { return false }
            paintings[scene.rawValue] = snapshot
        } else {
            paintings.removeValue(forKey: scene.rawValue)
        }
        return true
    }
}

/// Real-time 2D physical watercolor material simulation on cold-press paper:
/// - Wet-on-wet capillary bleed & organic irregular diffusion (1-3s after brush lift)
/// - Speed & dwell pooling (fast = thin pale streak, slow/hold = saturated bloom + glossy wet sheen)
/// - Subtractive CMY optical color mixing when wet + non-destructive glazing over dried paint
/// - Drying over 12-24s: sheen fades, pigment lightens gently, darker edges granulate/settle (backruns)
/// - Zero pixel-clearing / zero cell-mask reveal.
final class WatercolorSimulation {
    static let gridWidth = 192
    static let gridHeight = 120
    static let cellCount = gridWidth * gridHeight
    static let maxDensity: Float = 1.65

    let width = WatercolorSimulation.gridWidth
    let height = WatercolorSimulation.gridHeight

    // Active wet pigment & water layers
    private(set) var wetC: [Float]
    private(set) var wetM: [Float]
    private(set) var wetY: [Float]
    private(set) var water: [Float]

    // Permanent dried pigment fixed into cold-press paper fibers
    private(set) var dryC: [Float]
    private(set) var dryM: [Float]
    private(set) var dryY: [Float]

    // Accumulated capillary edge pigment (backrun / bloom rim darkening)
    private var edgeAccum: [Float]

    // Procedural cold-press paper tooth heightfield in [0, 1]
    private let paperGrain: [Float]

    // Scratch buffers for allocation-free diffusion ticks
    private var nextWater: [Float]
    private var nextWetC: [Float]
    private var nextWetM: [Float]
    private var nextWetY: [Float]
    private var pixelBuffer: [UInt8]
    private var sheenBuffer: [UInt8]

    private(set) var hasActiveMoisture = false
    private(set) var activeWetCells = 0

    // Undo / redo history of permanent + settled states
    private var undoStack: [WatercolorPaintingSnapshot] = []
    private var redoStack: [WatercolorPaintingSnapshot] = []
    private static let historyLimit = 16

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }

    init() {
        let n = Self.cellCount
        wetC = [Float](repeating: 0, count: n)
        wetM = [Float](repeating: 0, count: n)
        wetY = [Float](repeating: 0, count: n)
        water = [Float](repeating: 0, count: n)
        dryC = [Float](repeating: 0, count: n)
        dryM = [Float](repeating: 0, count: n)
        dryY = [Float](repeating: 0, count: n)
        edgeAccum = [Float](repeating: 0, count: n)
        nextWater = [Float](repeating: 0, count: n)
        nextWetC = [Float](repeating: 0, count: n)
        nextWetM = [Float](repeating: 0, count: n)
        nextWetY = [Float](repeating: 0, count: n)
        pixelBuffer = [UInt8](repeating: 255, count: n * 4)
        sheenBuffer = [UInt8](repeating: 0, count: n * 4)
        paperGrain = Self.buildColdPressPaper(width: Self.gridWidth, height: Self.gridHeight)
    }

    // MARK: - Persistence & Undo

    func load(snapshot: WatercolorPaintingSnapshot?) {
        clearAll(keepHistory: false)
        guard let snapshot, snapshot.width == width, snapshot.height == height, snapshot.isValid else { return }
        let scale = Self.maxDensity / 255.0
        for i in 0..<Self.cellCount {
            dryC[i] = Float(snapshot.dryC[i]) * scale
            dryM[i] = Float(snapshot.dryM[i]) * scale
            dryY[i] = Float(snapshot.dryY[i]) * scale
        }
    }

    /// Export permanent pigment (baking any remaining wet paint gently into the snapshot for saving).
    func makeSnapshot(includeWet: Bool = true) -> WatercolorPaintingSnapshot {
        let inv = 255.0 / Self.maxDensity
        var cBytes = [UInt8](repeating: 0, count: Self.cellCount)
        var mBytes = [UInt8](repeating: 0, count: Self.cellCount)
        var yBytes = [UInt8](repeating: 0, count: Self.cellCount)
        for i in 0..<Self.cellCount {
            let c = dryC[i] + (includeWet ? wetC[i] * 0.88 : 0)
            let m = dryM[i] + (includeWet ? wetM[i] * 0.88 : 0)
            let y = dryY[i] + (includeWet ? wetY[i] * 0.88 : 0)
            cBytes[i] = UInt8(max(0, min(255, Int((c * inv).rounded()))))
            mBytes[i] = UInt8(max(0, min(255, Int((m * inv).rounded()))))
            yBytes[i] = UInt8(max(0, min(255, Int((y * inv).rounded()))))
        }
        return WatercolorPaintingSnapshot(width: width, height: height,
                                          dryC: Data(cBytes), dryM: Data(mBytes), dryY: Data(yBytes))
    }

    func pushUndoPoint() {
        undoStack.append(makeSnapshot(includeWet: true))
        if undoStack.count > Self.historyLimit { undoStack.removeFirst() }
        redoStack.removeAll()
    }

    @discardableResult
    func undo() -> Bool {
        guard let previous = undoStack.popLast() else { return false }
        redoStack.append(makeSnapshot(includeWet: true))
        restoreDried(previous)
        return true
    }

    @discardableResult
    func redo() -> Bool {
        guard let next = redoStack.popLast() else { return false }
        undoStack.append(makeSnapshot(includeWet: true))
        restoreDried(next)
        return true
    }

    func clearAll(keepHistory: Bool) {
        if !keepHistory {
            undoStack.removeAll()
            redoStack.removeAll()
        }
        for i in 0..<Self.cellCount {
            wetC[i] = 0; wetM[i] = 0; wetY[i] = 0
            water[i] = 0
            dryC[i] = 0; dryM[i] = 0; dryY[i] = 0
            edgeAccum[i] = 0
        }
        hasActiveMoisture = false
        activeWetCells = 0
    }

    private func restoreDried(_ snap: WatercolorPaintingSnapshot) {
        let scale = Self.maxDensity / 255.0
        for i in 0..<Self.cellCount {
            wetC[i] = 0; wetM[i] = 0; wetY[i] = 0
            water[i] = 0; edgeAccum[i] = 0
            dryC[i] = Float(snap.dryC[i]) * scale
            dryM[i] = Float(snap.dryM[i]) * scale
            dryY[i] = Float(snap.dryY[i]) * scale
        }
        hasActiveMoisture = false
        activeWetCells = 0
    }

    // MARK: - Brush Deposition

    /// Paint a physical wet brush stroke from normalized `from` to `to` (both in 0...1).
    /// Speed (normalized units/sec) controls pooling vs fast pale dry-brush streak.
    func applyStroke(from: CGPoint, to: CGPoint, speed: Float, brush: inout WatercolorBrushState) {
        guard from.x.isFinite, from.y.isFinite, to.x.isFinite, to.y.isFinite else { return }
        let dx = Float(to.x - from.x)
        let dy = Float(to.y - from.y)
        let dist = hypot(dx, dy)
        let steps = max(1, Int(ceil(dist * Float(width) * 0.72)))
        let stepDist = dist / Float(steps)

        // Speed shaping: slow (<0.25) pools heavily; fast (>0.95) lays a thin pale streak.
        let slowness = max(0.0, min(1.0, 1.0 - (speed - 0.14) / 0.95))
        let baseRadius: Float = (5.2 + slowness * 3.8) * (0.62 + 0.45 * brush.waterLoad)

        for s in 0...steps {
            let t = steps == 0 ? 1.0 : Float(s) / Float(steps)
            let nx = Float(from.x) + dx * t
            let ny = Float(from.y) + dy * t
            depositDab(nx: nx, ny: ny, radius: baseRadius, slowness: slowness, brush: brush)
            if s > 0 {
                brush.deplete(distance: stepDist)
            }
        }
        hasActiveMoisture = true
    }

    /// Holding the loaded brush in one spot pools extra water + pigment for a lush wet bloom.
    func poolAt(point: CGPoint, dt: Float, brush: inout WatercolorBrushState) {
        guard point.x.isFinite, point.y.isFinite, dt > 0 else { return }
        let radius: Float = (6.5 + 3.8 * brush.waterLoad)
        depositDab(nx: Float(point.x), ny: Float(point.y), radius: radius,
                   slowness: 1.0, brush: brush, strengthScale: min(1.0, dt * 3.2))
        brush.deplete(distance: 0, dwell: dt)
        hasActiveMoisture = true
    }

    private func depositDab(nx: Float, ny: Float, radius: Float, slowness: Float,
                            brush: WatercolorBrushState, strengthScale: Float = 1.0) {
        let cx = nx * Float(width - 1)
        let cy = ny * Float(height - 1)
        let r = max(2.2, min(14.0, radius))
        let rInt = Int(ceil(r)) + 1
        let minX = max(1, Int(floor(cx)) - rInt)
        let maxX = min(width - 2, Int(ceil(cx)) + rInt)
        let minY = max(1, Int(floor(cy)) - rInt)
        let maxY = min(height - 2, Int(ceil(cy)) + rInt)
        guard minX <= maxX, minY <= maxY else { return }

        let cmy = brush.pigment.cmy
        let waterAmount = (0.28 + 0.62 * slowness) * brush.waterLoad * strengthScale
        let pigmentAmount = brush.pigment.isWater ? 0.0 : (0.14 + 0.34 * slowness) * brush.pigmentLoad * strengthScale
        let drySkipThreshold: Float = (1.0 - brush.waterLoad) * 0.58 + (1.0 - slowness) * 0.22

        for y in minY...maxY {
            let dy = Float(y) - cy
            let row = y * width
            for x in minX...maxX {
                let dx = Float(x) - cx
                let d = hypot(dx, dy)
                let idx = row + x
                // Modulate bristle boundary by paper tooth so edge is organic, never a circular stamp.
                let grain = paperGrain[idx]
                let noisyR = r * (0.80 + 0.36 * grain)
                guard d < noisyR else { continue }
                let u = d / noisyR
                let falloff = (1.0 - u * u) * (1.0 - u * u)

                // Dry-brush paper tooth skip when brush is depleting or moving fast!
                if drySkipThreshold > 0.16 && grain > (1.02 - drySkipThreshold * 0.72) {
                    continue
                }

                let addedWater = waterAmount * falloff
                let prevWater = water[idx]
                let newWater = min(1.0, prevWater + addedWater * (1.0 - prevWater * 0.45))
                water[idx] = newWater

                if brush.pigment.isWater {
                    // Clean water brush pushes & dilutes wet pigment slightly for watery blooms!
                    let push = 1.0 - min(0.28, addedWater * 0.32)
                    wetC[idx] *= push
                    wetM[idx] *= push
                    wetY[idx] *= push
                } else {
                    // Wet pigment mixes subtractively in CMY with soft headroom to prevent muddy black pooling!
                    let existingTotal = wetC[idx] + wetM[idx] + wetY[idx]
                    let headroom = max(Float(0.0), 1.0 - existingTotal / 2.35)
                    let deposit = pigmentAmount * falloff * (0.72 + 0.48 * (1.0 - grain)) * (0.25 + 0.75 * headroom)
                    wetC[idx] = min(Self.maxDensity, wetC[idx] + cmy.c * deposit)
                    wetM[idx] = min(Self.maxDensity, wetM[idx] + cmy.m * deposit)
                    wetY[idx] = min(Self.maxDensity, wetY[idx] + cmy.y * deposit)
                }
            }
        }
    }

    // MARK: - Wet-on-Wet Diffusion, Backrun Rim Settling & Drying Tick

    /// Advance physical watercolor simulation by `dt` seconds.
    /// - 0..3s: rapid wet-on-wet bleed outward into damp paper + color mixing
    /// - 10..26s: glossy sheen fades, pigment lightens slightly, edges granulate/settle permanently into dry paper
    func step(dt rawDt: Float) {
        guard hasActiveMoisture, rawDt.isFinite, rawDt > 0 else { return }
        let dt = min(0.08, rawDt)
        let w = width
        let h = height

        // Copy current state into next buffers
        nextWater = water
        nextWetC = wetC
        nextWetM = wetM
        nextWetY = wetY

        // Wet-on-wet diffusion speed: strong capillary bleed over 1-3s while water > 0.12
        let waterDiffRate: Float = dt * 3.4
        let pigmentDiffRate: Float = dt * 2.9
        let backrunPush: Float = dt * 0.55

        for y in 1..<(h - 1) {
            let row = y * w
            for x in 1..<(w - 1) {
                let i = row + x
                let wi = water[i]
                guard wi > 0.035 else { continue }

                let ci = wetC[i], mi = wetM[i], yi = wetY[i]
                let n0 = i - 1, n1 = i + 1, n2 = i - w, n3 = i + w

                // Bleed outward into neighbors modulated by paper grain valleys (organic blooms!)
                var totalOutWater: Float = 0
                var totalOutC: Float = 0, totalOutM: Float = 0, totalOutY: Float = 0

                @inline(__always)
                func transfer(to j: Int) {
                    let wj = water[j]
                    let diff = wi - wj
                    guard diff > 0.01 else { return }
                    // Paper fiber permeability creates feathery irregular watercolor edges
                    let permeability = 0.52 + 0.96 * (1.0 - paperGrain[j])
                    let flow = min(0.20, diff * waterDiffRate * permeability)
                    let pFlow = min(0.20, (diff * pigmentDiffRate + (wj < 0.14 ? backrunPush * wi : 0)) * permeability)

                    nextWater[j] += flow * 0.92
                    totalOutWater += flow * 0.92

                    // Capillary pull carries pigment toward drier wash boundary (edge darkening / backruns)
                    let fc = ci * pFlow
                    let fm = mi * pFlow
                    let fy = yi * pFlow
                    nextWetC[j] += fc
                    nextWetM[j] += fm
                    nextWetY[j] += fy
                    totalOutC += fc * 0.92
                    totalOutM += fm * 0.92
                    totalOutY += fy * 0.92

                    if wj < 0.24 && wi > 0.30 {
                        edgeAccum[j] = min(1.0, edgeAccum[j] + (fc + fm + fy) * 0.72)
                    }
                }

                transfer(to: n0)
                transfer(to: n1)
                transfer(to: n2)
                transfer(to: n3)

                nextWater[i] = max(0, nextWater[i] - totalOutWater)
                nextWetC[i] = max(0, nextWetC[i] - totalOutC)
                nextWetM[i] = max(0, nextWetM[i] - totalOutM)
                nextWetY[i] = max(0, nextWetY[i] - totalOutY)

                // Equalize wet pigment between two adjacent wet pools (wet-on-wet mixing!)
                for j in [n1, n3] {
                    let wj = water[j]
                    guard wj > 0.18 && wi > 0.18 else { continue }
                    let mix = min(0.18, dt * 3.8 * min(wi, wj))
                    let dC = (wetC[j] - ci) * mix
                    let dM = (wetM[j] - mi) * mix
                    let dY = (wetY[j] - yi) * mix
                    nextWetC[i] += dC; nextWetC[j] -= dC
                    nextWetM[i] += dM; nextWetM[j] -= dM
                    nextWetY[i] += dY; nextWetY[j] -= dY
                }
            }
        }

        // Evaporation & permanent settling (10-24s drying curve)
        var wetCount = 0
        for i in 0..<Self.cellCount {
            var wi = min(1.0, nextWater[i])
            var wc = max(0, min(Self.maxDensity, nextWetC[i]))
            var wm = max(0, min(Self.maxDensity, nextWetM[i]))
            var wy = max(0, min(Self.maxDensity, nextWetY[i]))

            if wi > 0.002 || wc > 0.001 || wm > 0.001 || wy > 0.001 {
                // Thinner edges dry faster (~11s), thick pools take longer (~22s)
                let baseEvap = dt * (0.048 + 0.032 * (1.0 - wi) + 0.015 * paperGrain[i])
                let prevW = max(0.001, wi)
                wi = max(0, wi - baseEvap)
                let driedFraction = wi <= 0.002 ? 1.0 : min(1.0, (prevW - wi) / prevW)

                // Natural watercolor drying shift: interior lightens ~13% while backrun rims granulate darker
                let granulation = 0.78 + 0.14 * (1.0 - paperGrain[i]) + 0.30 * edgeAccum[i]
                let settle = driedFraction * granulation

                dryC[i] = min(Self.maxDensity, dryC[i] + wc * settle)
                dryM[i] = min(Self.maxDensity, dryM[i] + wm * settle)
                dryY[i] = min(Self.maxDensity, dryY[i] + wy * settle)

                let remain = 1.0 - driedFraction
                wc *= remain
                wm *= remain
                wy *= remain

                if wi > 0.005 {
                    wetCount += 1
                } else {
                    wi = 0; wc = 0; wm = 0; wy = 0
                    edgeAccum[i] *= 0.96
                }
            }

            water[i] = wi
            wetC[i] = wc
            wetM[i] = wm
            wetY[i] = wy
        }

        activeWetCells = wetCount
        hasActiveMoisture = wetCount > 0
    }

    // MARK: - Rendering (Translucent Pigment Multiply Image + Dynamic Wet Sheen / Buckling Image)

    /// Render the translucent watercolor pigment layer (designed to composite in `.multiply`
    /// over cold-press paper so white paper stays luminous and paper tooth shines through).
    func renderPigmentImage() -> CGImage? {
        for i in 0..<Self.cellCount {
            // Wet paint appears deeper/richer before drying; backrun rims settle slightly darker
            let tooth = 0.88 + 0.24 * (1.0 - paperGrain[i])
            let rim = 1.0 + 0.28 * edgeAccum[i]
            let c = (dryC[i] * rim + wetC[i] * 1.24) * tooth
            let m = (dryM[i] * rim + wetM[i] * 1.24) * tooth
            let y = (dryY[i] * rim + wetY[i] * 1.24) * tooth

            let p = i * 4
            if c < 0.003 && m < 0.003 && y < 0.003 {
                pixelBuffer[p] = 255
                pixelBuffer[p + 1] = 255
                pixelBuffer[p + 2] = 255
                pixelBuffer[p + 3] = 255
                continue
            }

            // Beer-Lambert optical transmittance with soft-knee cap (prevents muddy black pooling!)
            let (r, g, b) = Self.opticalRGB(c: c, m: m, y: y)

            // Subtle warm cold-press fiber lift in tiny peaks
            let lift: Float = 0.04 * paperGrain[i] * min(1.0, (c + m + y) * 0.45)
            pixelBuffer[p]     = UInt8(max(0, min(255, Int(((r + lift) * 255.0).rounded()))))
            pixelBuffer[p + 1] = UInt8(max(0, min(255, Int(((g + lift) * 255.0).rounded()))))
            pixelBuffer[p + 2] = UInt8(max(0, min(255, Int(((b + lift) * 255.0).rounded()))))
            pixelBuffer[p + 3] = 255
        }
        return Self.makeCGImage(from: pixelBuffer, width: width, height: height, premultipliedAlpha: false)
    }

    /// Render live glossy wet specular sheen + subtle paper buckling highlight where water pools.
    /// Localized to the curved wet meniscus so pooled pigment stays rich and dark until it dries.
    func renderWetSheenImage() -> CGImage? {
        guard hasActiveMoisture else { return nil }
        let w = width
        let h = height
        for i in 0..<sheenBuffer.count { sheenBuffer[i] = 0 }

        for y in 1..<(h - 1) {
            let row = y * w
            for x in 1..<(w - 1) {
                let i = row + x
                let wi = water[i]
                guard wi > 0.12 else { continue }

                // Water surface slope from top-left studio light -> crisp glossy meniscus + paper buckle
                let gx = water[i + 1] - water[i - 1]
                let gy = water[i + w] - water[i - w]
                let slope = (-gx * 0.72 - gy * 0.72)

                // Crisp specular glint on curved wet puddle surface (never milky over whole wash)
                let baseSheen = max(0, (wi - 0.34) * 0.14)
                let meniscus = max(Float(0), powf(max(Float(0), slope * 2.2), 1.35)) * min(Float(1.0), wi * 1.7)
                let buckleShadow = max(0, -slope * 0.95) * min(1.0, wi * 1.4)

                let p = i * 4
                if meniscus + baseSheen > buckleShadow {
                    let a = min(0.62, baseSheen + meniscus)
                    let alphaByte = UInt8(max(0, min(255, Int((a * 255.0).rounded()))))
                    sheenBuffer[p]     = UInt8(Int(Float(alphaByte) * 1.00))
                    sheenBuffer[p + 1] = UInt8(Int(Float(alphaByte) * 0.99))
                    sheenBuffer[p + 2] = UInt8(Int(Float(alphaByte) * 0.95))
                    sheenBuffer[p + 3] = alphaByte
                } else if buckleShadow > 0.025 {
                    let a = min(0.18, buckleShadow * 0.34)
                    let alphaByte = UInt8(max(0, min(255, Int((a * 255.0).rounded()))))
                    sheenBuffer[p]     = UInt8(Int(Float(alphaByte) * 0.32))
                    sheenBuffer[p + 1] = UInt8(Int(Float(alphaByte) * 0.38))
                    sheenBuffer[p + 2] = UInt8(Int(Float(alphaByte) * 0.46))
                    sheenBuffer[p + 3] = alphaByte
                }
            }
        }
        return Self.makeCGImage(from: sheenBuffer, width: width, height: height, premultipliedAlpha: true)
    }

    // MARK: - Diagnostics for Tests & Material Verification

    /// Count cells with noticeable pigment (either wet or dried).
    var pigmentedCellCount: Int {
        var count = 0
        for i in 0..<Self.cellCount {
            if dryC[i] + dryM[i] + dryY[i] + wetC[i] + wetM[i] + wetY[i] > 0.04 { count += 1 }
        }
        return count
    }

    /// Sample RGB at a normalized point (useful for verifying subtractive Blue+Yellow -> Green).
    func sampleRGB(at point: CGPoint) -> (r: Float, g: Float, b: Float) {
        let x = max(0, min(width - 1, Int((Float(point.x) * Float(width - 1)).rounded())))
        let y = max(0, min(height - 1, Int((Float(point.y) * Float(height - 1)).rounded())))
        let i = y * width + x
        let c = dryC[i] + wetC[i]
        let m = dryM[i] + wetM[i]
        let yv = dryY[i] + wetY[i]
        return Self.opticalRGB(c: c, m: m, y: yv)
    }

    private static func opticalRGB(c rawC: Float, m rawM: Float, y rawY: Float) -> (r: Float, g: Float, b: Float) {
        let total = rawC + rawM + rawY
        let scale: Float
        if total > 1.75 {
            let compressed = 1.75 + 0.42 * tanhf((total - 1.75) / 0.90)
            scale = compressed / total
        } else {
            scale = 1.0
        }
        let c = rawC * scale
        let m = rawM * scale
        let y = rawY * scale
        let r = 0.14 + 0.86 * expf(-c * 1.55)
        let g = 0.14 + 0.86 * expf(-m * 1.55)
        let b = 0.14 + 0.86 * expf(-y * 1.55)
        return (r, g, b)
    }

    /// Total moisture currently on the paper (drops smoothly as paint dries).
    var totalWater: Float {
        var sum: Float = 0
        for w in water { sum += w }
        return sum
    }

    // MARK: - Helpers

    private static func makeCGImage(from bytes: [UInt8], width: Int, height: Int, premultipliedAlpha: Bool) -> CGImage? {
        let data = Data(bytes)
        guard let provider = CGDataProvider(data: data as CFData) else { return nil }
        let bitmapInfo: CGBitmapInfo = premultipliedAlpha
            ? CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
            : CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue)
        return CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: bitmapInfo,
            provider: provider,
            decode: nil,
            shouldInterpolate: true,
            intent: .defaultIntent
        )
    }

    /// Deterministic multi-octave cold-press watercolor paper tooth heightfield.
    private static func buildColdPressPaper(width: Int, height: Int) -> [Float] {
        func hash(_ x: Int, _ y: Int) -> Float {
            var n = UInt32(truncatingIfNeeded: x) &* 374_761_393 &+ UInt32(truncatingIfNeeded: y) &* 668_265_263
            n = (n ^ (n >> 13)) &* 1_274_126_177
            n = n ^ (n >> 16)
            return Float(n & 0xFFFF) / 65535.0
        }
        func smoothNoise(_ fx: Float, _ fy: Float) -> Float {
            let x0 = Int(floor(fx)), y0 = Int(floor(fy))
            let tx = fx - Float(x0), ty = fy - Float(y0)
            let ux = tx * tx * (3 - 2 * tx), uy = ty * ty * (3 - 2 * ty)
            let a = hash(x0, y0), b = hash(x0 + 1, y0)
            let c = hash(x0, y0 + 1), d = hash(x0 + 1, y0 + 1)
            return (a + (b - a) * ux) + ((c + (d - c) * ux) - (a + (b - a) * ux)) * uy
        }
        var out = [Float](repeating: 0.5, count: width * height)
        for y in 0..<height {
            for x in 0..<width {
                let fx = Float(x), fy = Float(y)
                let coarse = smoothNoise(fx * 0.08, fy * 0.08)
                let mid = smoothNoise(fx * 0.24, fy * 0.24)
                let fine = hash(x, y)
                out[y * width + x] = coarse * 0.35 + mid * 0.42 + fine * 0.23
            }
        }
        return out
    }

    /// Cached 256x256 seamless cold-press cotton paper texture for crisp Retina paper grain.
    static let coldPressGrainImage: CGImage? = buildColdPressGrainTile(size: 256)

    private static func buildColdPressGrainTile(size: Int) -> CGImage? {
        func hash(_ x: Int, _ y: Int) -> Float {
            var n = UInt32(truncatingIfNeeded: x) &* 374_761_393 &+ UInt32(truncatingIfNeeded: y) &* 668_265_263
            n = (n ^ (n >> 13)) &* 1_274_126_177
            n = n ^ (n >> 16)
            return Float(n & 0xFFFF) / 65535.0
        }
        func periodicNoise(_ fx: Float, _ fy: Float, period: Int) -> Float {
            let x0 = Int(floor(fx)), y0 = Int(floor(fy))
            let tx = fx - Float(x0), ty = fy - Float(y0)
            let ux = tx * tx * (3 - 2 * tx), uy = ty * ty * (3 - 2 * ty)
            let px0 = ((x0 % period) + period) % period
            let px1 = (px0 + 1) % period
            let py0 = ((y0 % period) + period) % period
            let py1 = (py0 + 1) % period
            let a = hash(px0, py0), b = hash(px1, py0)
            let c = hash(px0, py1), d = hash(px1, py1)
            return (a + (b - a) * ux) + ((c + (d - c) * ux) - (a + (b - a) * ux)) * uy
        }
        var bytes = [UInt8](repeating: 255, count: size * size * 4)
        for y in 0..<size {
            for x in 0..<size {
                let fx = Float(x), fy = Float(y)
                let coarse = periodicNoise(fx / 16.0, fy / 16.0, period: max(1, size / 16))
                let mid = periodicNoise(fx / 4.0, fy / 4.0, period: max(1, size / 4))
                let fine = hash(x & 255, y & 255)
                let tooth = coarse * 0.36 + mid * 0.40 + fine * 0.24
                let tone = 232.0 + tooth * 23.0
                let p = (y * size + x) * 4
                bytes[p]     = UInt8(max(230, min(255, Int(tone.rounded()))))
                bytes[p + 1] = UInt8(max(229, min(255, Int((tone - 1.0).rounded()))))
                bytes[p + 2] = UInt8(max(226, min(255, Int((tone - 3.0).rounded()))))
                bytes[p + 3] = 255
            }
        }
        return makeCGImage(from: bytes, width: size, height: size, premultipliedAlpha: false)
    }
}

/// Persisted store for permanent watercolor paintings (one painting per picture-book page).
final class WatercolorGalleryStore: ObservableObject {
    enum Status: Equatable { case ready, recovered, protected, writeFailed }
    static let gameID = "water-paint"
    static let file = "watercolor-paintings.json"

    @Published private(set) var board: WatercolorGalleryBoard
    @Published private(set) var status: Status
    private let write: (WatercolorGalleryBoard) -> Bool

    convenience init() {
        self.init(
            read: GameStorage.read(WatercolorGalleryBoard.self, game: Self.gameID, file: Self.file),
            write: { GameStorage.save($0, game: Self.gameID, file: Self.file) }
        )
    }

    init(read: GameStorage.ReadResult<WatercolorGalleryBoard>,
         write: @escaping (WatercolorGalleryBoard) -> Bool) {
        self.write = write
        switch read {
        case .missing: board = WatercolorGalleryBoard(); status = .ready
        case .saved(let saved): board = saved; status = .ready
        case .recovered(let saved): board = saved; status = .recovered
        case .protected: board = WatercolorGalleryBoard(); status = .protected
        }
    }

    @discardableResult
    func save(_ snapshot: WatercolorPaintingSnapshot, for scene: WaterPaintScene) -> Bool {
        guard status != .protected else { return false }
        var next = board
        guard next.set(snapshot, for: scene), write(next) else {
            status = .writeFailed
            return false
        }
        board = next
        status = .ready
        return true
    }
}
