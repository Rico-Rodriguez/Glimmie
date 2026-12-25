import UIKit

/// The darker strip extends through the home indicator. Keep its touch
/// targets inside the safe area. Wide sheets retain the mirrored side rail.
struct PlayLayout {
    let tray,plank,stage,viewport,field:CGRect
    let paper:CGSize
    let header:CGFloat
    init(screen:CGRect,safe:CGRect,wide:Bool,mirror:Bool,honey:Bool) {
        if wide {
            let d=safe.width*0.19
            let boundary=mirror ? safe.minX+d:safe.maxX-d
            tray=CGRect(x:mirror ? safe.minX:boundary,y:safe.minY,width:d,height:safe.height)
            plank=CGRect(x:mirror ? screen.minX:boundary,y:screen.minY,
                         width:mirror ? boundary-screen.minX:screen.maxX-boundary,height:screen.height)
            stage=CGRect(x:mirror ? boundary:screen.minX,y:screen.minY,
                         width:screen.width-plank.width,height:screen.height)
        } else {
            let top=screen.maxY-screen.height*0.19
            tray=CGRect(x:safe.minX,y:top,width:safe.width,height:safe.maxY-top)
            plank=CGRect(x:screen.minX,y:top,width:screen.width,height:screen.maxY-top)
            stage=CGRect(x:screen.minX,y:screen.minY,width:screen.width,height:top-screen.minY)
        }
        let area=stage.intersection(safe)
        viewport=CGRect(x:area.minX,y:area.minY+49,width:area.width,height:area.height-49)
        // Keep every layout isotropic so characters stay round. Portrait
        // cards are square fields plus the 8% header; wide cards keep 976x640.
        let aspect:CGFloat=wide ? 976.0/640:1
        let w=min(viewport.width*0.96,viewport.height*0.91*aspect)
        paper=CGSize(width:w,height:w/aspect)
        header=paper.height*(0.08/0.92)
        let pad=honey ? 0:w*0.05
        field=CGRect(origin:.zero,size:paper).insetBy(dx:pad,dy:pad)
    }
}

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

    func overview(completed:Bool)->Pose {
        let scale=min(1,field.width*0.96/sheet.width,field.height*0.96/(sheet.height+header))
        // Leave a little space around the finished print before scoring.
        let z=completed ? scale*0.94:scale
        return Pose(scale:z,offset:CGPoint(x:sheet.width*z/2-field.midX,
                                           y:(sheet.height-header)*z/2-field.midY))
    }

    // Kept so older density checks still compile. Play framing now
    // follows the current hand's seat cluster, not a sheet-wide scale.
    static func playScale(for count:Int)->CGFloat {
        count>=50 ? 1.95:(count>20 ? 1.75:1.50)
    }

    // Fit the active seat cluster in the play field, with a margin, and
    // centre it above the tray. Wide hands pull back; a few remaining
    // seats tighten in. When the zoomed sheet can cover the view, keep
    // that cover so an edge hand does not open onto empty desk.
    func frame(_ region: CGRect) -> Pose {
        let margin = min(12, min(field.width, field.height) * 0.04)
        let safe = field.insetBy(dx: margin, dy: margin)
        let width = max(region.width, 1)
        let height = max(region.height, 1)
        let fit = min(safe.width / width, safe.height / height)
        let fill = max(field.width / max(sheet.width, 1), field.height / max(sheet.height, 1))
        var scale = min(3, fit)
        if fill > scale, width * fill <= safe.width, height * fill <= safe.height {
            scale = min(3, fill)
        }
        func axis(_ regionMin: CGFloat, _ regionMax: CGFloat, _ sheetLen: CGFloat,
                  _ fieldMin: CGFloat, _ fieldMax: CGFloat,
                  _ safeMin: CGFloat, _ safeMax: CGFloat, _ extra: CGFloat) -> CGFloat {
            let fieldMid = (fieldMin + fieldMax) / 2
            let centered = (regionMin + regionMax) / 2 * scale - fieldMid
            let keepMin = regionMax * scale - safeMax
            let keepMax = regionMin * scale - safeMin
            let sheetSpan = sheetLen * scale
            let fieldSpan = fieldMax - fieldMin
            if sheetSpan >= fieldSpan - 0.5 {
                let coverLo = -fieldMin
                let coverHi = sheetSpan - fieldMax
                let lo = max(keepMin, coverLo)
                let hi = min(keepMax, coverHi)
                if lo <= hi { return centered.clamped(lo, hi) }
            } else {
                // The sheet cannot cover this axis. Pin it to the field
                // start so the play area stays filled while the cluster
                // remains inside the margin.
                let pinned = -fieldMin - extra
                if pinned >= keepMin && pinned <= keepMax { return pinned }
            }
            return centered.clamped(min(keepMin, keepMax), max(keepMin, keepMax))
        }
        let x = axis(region.minX, region.maxX, sheet.width,
                     field.minX, field.maxX, safe.minX, safe.maxX, 0)
        let y = axis(region.minY, region.maxY, sheet.height,
                     field.minY, field.maxY, safe.minY, safe.maxY, header)
        return Pose(scale: scale, offset: CGPoint(x: x, y: y))
    }

    func focus(on region: CGRect, preferred: CGFloat, keeping previous: Pose? = nil) -> Pose {
        _ = preferred
        _ = previous
        return frame(region)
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
