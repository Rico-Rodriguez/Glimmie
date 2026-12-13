import SwiftUI

/// Paint the actual simulation guides, not a replacement wig. A run of equal
/// point colors is a single ribbon panel; arbitrary dipped ends, partially
/// applied dye and reloaded RLE colors stay at their original nodes.
extension HairPainter {
    static func flatWet(_ color: RGB, _ wet: CGFloat) -> RGB {
        let k = 1 - 0.18 * Double(min(1, max(0, wet)))
        return color.mul(k, k, k)
    }

    /// Saved colors are untagged RGB. Preserve every base; only the shadow
    /// plane gets a palette index. A loaded rainbow has the same fixed HSV
    /// endpoints as SalonWorld.dyeFor, rounded by HairSim.Save to 8 bits.
    static func flatShade(_ color: RGB, wet: CGFloat, strand: Int?) -> RGB {
        var base = color
        if let flat = SalonFlat.shared {
            if let dye = SalonWorld.dyeColors.firstIndex(of: color) {
                base = flat.dyes[dye]
            } else if let strand, max(color.r, color.g, color.b) == 1,
                      abs(min(color.r, color.g, color.b) - 0.38) < 0.002 {
                base = flat.dyes[strand % flat.dyes.count]
            }
        }
        return flatWet(base, wet).mul(0.82, 0.82, 0.82)
    }

    /// The head turns under the rooted guides. At a three-quarter yaw, the
    /// gap between the last temple and nape locks can expose a skin wedge.
    /// Fill only the turned-away portion of the real face silhouette, not
    /// the eyes or any of the free hair that the child can cut or curl.
    static func flatScalp(_ sim: HairSim, silhouette: Path, in ctx: GraphicsContext) {
        let side = sin(sim.yaw), facing = cos(sim.yaw)
        let offset = 175 * facing - 102 * abs(side)
        guard offset < SalonBody.rx + 25, !silhouette.isEmpty else { return }
        let root = sim.strands.filter { $0.kind == .side }.max { a, b in
            let za = a.restZ.last ?? 0, zb = b.restZ.last ?? 0
            return za < zb
        }
        guard let root, !root.color.isEmpty else { return }
        let color = flatWet(root.color[min(2, root.color.count - 1)], root.wet)
        var g = ctx
        g.clip(to: silhouette)
        g.translateBy(x: SalonBody.center.x, y: 0)
        if side > 0 { g.scaleBy(x: -1, y: 1) }
        var bed = Path()
        bed.move(to: CGPoint(x: offset, y: 140))
        bed.addCurve(to: CGPoint(x: offset + 36, y: 445),
                     control1: CGPoint(x: offset + 20, y: 228), control2: CGPoint(x: offset + 12, y: 337))
        bed.addLine(to: CGPoint(x: 200, y: 445))
        bed.addLine(to: CGPoint(x: 200, y: 140))
        bed.closeSubpath()
        g.fill(bed, with: .color(color.mul(0.82, 0.82, 0.82).color))
    }

    static func flatStrands(_ sim: HairSim, front: Bool, in ctx: GraphicsContext) {
        let indices = sim.strands.indices.filter { (sim.strands[$0].depth >= 0) == front }
        // Render the closest strands last, rather than drawing from one ear
        // to the other (which would cover nearer locks on a turned head).
        for i in indices.sorted(by: { sim.strands[$0].order < sim.strands[$1].order }) {
            let s = sim.strands[i]
            let count = min(s.p.count, (sim.drawnEnd(i) ?? (s.p.count - 1)) + 1)
            guard count > 1 else { continue }
            let line = centerline(Array(s.p.prefix(count)), pinned: s.pinned, curl: { s.curlNow($0) },
                                  tangle: s.tangle, jitter: s.jitter, phase: s.phase)
            let width = s.width * volume(s.kind) * (1 - 0.12 * s.wet)
            flatRibbon(line, colors: s.color, width: width, wet: s.wet, gloss: s.gloss,
                       fringe: s.kind == .fringe, accent: i % 5 == 0, strand: i, in: ctx)
        }
    }

    static func flatRibbon(_ line: [HairV], colors: [RGB], width: CGFloat, wet: CGFloat, gloss: CGFloat,
                           fringe: Bool, accent: Bool, strand: Int? = nil, in ctx: GraphicsContext) {
        guard line.count > 1, !colors.isEmpty else { return }
        // Three centerline samples per Verlet segment. Use one continuous
        // cross-section at each color boundary so bends never split apart.
        let last = line.count - 1
        var light: [CGPoint] = [], shadow: [CGPoint] = [], edge: [CGPoint] = []
        for k in line.indices {
            let normal = (line[min(last, k + 2)] - line[max(0, k - 2)]).unit.perp
            let u = CGFloat(k) / CGFloat(last)
            let taper: CGFloat = fringe ? 0.52 : 0.75
            let radius = width * 0.5 * (1 - 0.83 * max(0, (u - taper) / (1 - taper)))
            light.append((line[k] + normal * radius).cg)
            shadow.append((line[k] - normal * (radius * 0.54)).cg)
            edge.append((line[k] - normal * radius).cg)
        }
        func panel(_ a: [CGPoint], _ b: [CGPoint], _ lo: Int, _ hi: Int) -> Path {
            var path = Path()
            path.move(to: a[lo])
            for k in (lo + 1)...hi { path.addLine(to: a[k]) }
            if hi == last {
                let tip = line[last] + (line[last] - line[last - 1]).unit * (width * 0.16)
                path.addQuadCurve(to: b[hi], control: tip.cg)
            }
            for k in stride(from: hi, through: lo, by: -1) { path.addLine(to: b[k]) }
            path.closeSubpath()
            return path
        }
        var lo = 0
        while lo < last {
            let color = colors[min(colors.count - 1, (lo + 1) / 3)]
            var hi = lo + 1
            while hi < last && colors[min(colors.count - 1, (hi + 1) / 3)] == color { hi += 1 }
            let base = flatWet(color, wet)
            ctx.fill(panel(light, edge, lo, hi), with: .color(base.color))
            ctx.fill(panel(shadow, edge, lo, hi), with: .color(flatShade(color, wet: wet, strand: strand).color))
            lo = hi
        }
        guard accent else { return }
        if gloss > 0.72 {
            ctx.stroke(streak(line, width: width * 0.65, from: 0.29, to: 0.43),
                       with: .color(Theme.cream.opacity(0.68)), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        }
        if wet > 0.35 && !fringe {
            let q = line[Int(CGFloat(last) * 0.86)]
            var drop = Path()
            drop.move(to: CGPoint(x: q.x, y: q.y - 8))
            drop.addCurve(to: CGPoint(x: q.x, y: q.y + 6),
                          control1: CGPoint(x: q.x - 2, y: q.y - 4), control2: CGPoint(x: q.x - 10, y: q.y + 6))
            drop.addCurve(to: CGPoint(x: q.x, y: q.y - 8),
                          control1: CGPoint(x: q.x + 10, y: q.y + 6), control2: CGPoint(x: q.x + 2, y: q.y - 4))
            ctx.fill(drop, with: .color(Color(hex: 0x74B3E0)))
        }
    }
}
