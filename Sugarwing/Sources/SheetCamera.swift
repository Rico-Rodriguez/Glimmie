import UIKit

/// Coordinates are in points on the liner before zoom and in screen points
/// after zoom. The tray and toolbar always stay outside the usable field.
struct SheetCamera {
    struct Pose {
        let scale: CGFloat
        let offset: CGPoint

        func center(in field: CGRect) -> CGPoint {
            CGPoint(x: (field.midX + offset.x) / scale, y: (field.midY + offset.y) / scale)
        }
    }

    let field: CGRect
    let sheet: CGSize
    let header: CGFloat

    // Choose a consistent working scale for each sheet density. The
    // current hand alone determines how far we need to pull back.
    static func playScale(for count:Int)->CGFloat {
        count>=50 ? 1.95:(count>20 ? 1.75:1.50)
    }

    func focus(on region: CGRect, preferred: CGFloat, keeping previous: Pose? = nil) -> Pose {
        let margin = min(18, min(field.width, field.height) * 0.045)
        let safe = field.insetBy(dx: margin, dy: margin)
        let fit = min(safe.width / region.width, safe.height / region.height)
        var scale = max(1, min(preferred, fit))
        // A nearby hand that is already easy to reach shouldn't make the
        // camera hunt between slightly different magnifications.
        // A wide deal can force the overview. Don't carry that scale
        // over to a compact hand that has room to zoom back in.
        if let previous, previous.scale <= fit,
           previous.scale >= 1.30 || abs(log(previous.scale / scale)) < 0.075 {
            scale = previous.scale
            let projected = region.applying(CGAffineTransform(scaleX:scale,y:scale))
                .offsetBy(dx:-previous.offset.x,dy:-previous.offset.y)
            if safe.contains(projected) { return previous }
        }
        func axis(_ minEdge: CGFloat, _ maxEdge: CGFloat, _ length: CGFloat,
                  _ start: CGFloat, _ end: CGFloat, _ extra: CGFloat,
                  _ old: CGFloat?) -> CGFloat {
            let span = end - start
            let aim = ((minEdge + maxEdge) * scale - start - end) / 2
            let near = -start - span * 0.18 - extra
            let far = length * scale - end + span * 0.18
            var offset = aim.clamped(near, max(near, far))
            if let old {
                let distance = old - offset
                offset += distance.clamped(-span * 0.14, span * 0.14)
            }
            // The cut takes precedence over decorative desk margins. On a
            // full-width hand use the actual width, including its paper rim.
            let low = maxEdge * scale - end
            let high = minEdge * scale - start
            // Keep the other axis still during a short pan. Move just
            // beyond the newly exposed edge to leave room for the finger.
            if let old, previous?.scale == scale, low <= high {
                if old >= low && old <= high {return old}
                let padding = min(span * 0.055, (high - low) / 2)
                return old < low ? low + padding : high - padding
            }
            return low <= high ? offset.clamped(low, high) : aim
        }
        let center = previous?.center(in: field)
        let x = axis(region.minX, region.maxX, sheet.width, safe.minX, safe.maxX, 0,
                     center.map { $0.x * scale - field.midX })
        let y = axis(region.minY, region.maxY, sheet.height, safe.minY, safe.maxY, header * scale,
                     center.map { $0.y * scale - field.midY })
        return Pose(scale: scale, offset: CGPoint(x: x, y: y))
    }

    struct Move {
        let from: Pose
        let to: Pose
        let field: CGRect
        let duration: Double

        private let easeOut:Bool
        init(from: Pose, to: Pose, field: CGRect, duration:Double?=nil) {
            easeOut=duration != nil
            self.from = from
            self.to = to
            self.field = field
            let distance = from.center(in: field).distance(to.center(in: field)) * min(from.scale, to.scale)
            let travel = distance / max(1, min(field.width, field.height))
            let zoom = abs(log(to.scale / from.scale))
            self.duration = duration ?? Double((0.23 + 0.43 * travel + 0.36 * zoom).clamped(0.25, 0.90))
        }

        func sample(_ progress: CGFloat) -> Pose {
            if progress <= 0 { return from }
            if progress >= 1 { return to }
            // Minimum-jerk easing, with equal ratios of zoom per step.
            let t = easeOut ? 1-pow(1-progress,3) : progress * progress * progress * (10 + progress * (6 * progress - 15))
            let scale = from.scale * exp(log(to.scale / from.scale) * t)
            // Use the same fraction for scale and translation in screen
            // space. A corner shared by both views then stays pinned,
            // and the ink never hooks backwards halfway through a zoom.
            let span = to.scale - from.scale
            let u = abs(span) < 0.000001 ? t : (scale - from.scale) / span
            let x = from.offset.x + (to.offset.x - from.offset.x) * u
            let y = from.offset.y + (to.offset.y - from.offset.y) * u
            return Pose(scale: scale, offset: CGPoint(x: x, y: y))
        }
    }
}
