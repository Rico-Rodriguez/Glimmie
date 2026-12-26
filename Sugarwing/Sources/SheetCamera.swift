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
        field=CGRect(origin:.zero,size:paper).insetBy(dx:pad,dy:pad/aspect)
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
    let screenWidth: CGFloat

    init(field: CGRect, sheet: CGSize, header: CGFloat, screenWidth: CGFloat? = nil) {
        self.field = field
        self.sheet = sheet
        self.header = header
        self.screenWidth = screenWidth ?? field.width
    }

    func overview(completed:Bool)->Pose {
        let scale=min(1,field.width*0.96/sheet.width,field.height*0.96/(sheet.height+header))
        // Leave a little space around the finished print before scoring.
        let z=completed ? scale*0.94:scale
        return Pose(scale:z,offset:CGPoint(x:sheet.width*z/2-field.midX,
                                           y:(sheet.height-header)*z/2-field.midY))
    }

    // Legacy density checks use this estimate. Play uses the actual dies.
    static func playScale(for count:Int)->CGFloat {
        count>=50 ? 1.95:(count>20 ? 1.75:1.50)
    }

    static let playVisibleFraction: CGFloat = 0.65
    static let playDieFraction: CGFloat = 0.415
    static let playMaxScale: CGFloat = 8

    // Aim for 41.5% of screen width, zooming in if needed to limit the
    // visible sheet. Cap that zoom so the whole seat fits on both axes.
    func frame(_ seat: CGRect, edgeClearance: CGFloat = 0) -> Pose {
        frame(hand:seat, deal:[seat], typicalWidth:seat.width, edgeClearance:edgeClearance)
    }

    // The tray and sheet share one magnification for the entire printing.
    // Constrain it by the widest and tallest hands, even if they occur later.
    // A lifted piece can create an extra hand outside the printed deal.
    func frame(hand: CGRect, deal: [CGRect], typicalWidth: CGFloat, edgeClearance: CGFloat = 1) -> Pose {
        let target = screenWidth * Self.playDieFraction / max(typicalWidth, 1)
        let floor = field.width / (Self.playVisibleFraction * max(sheet.width, 1))
        // Reserve clearance only for fit. The visible fraction still uses
        // the full viewport, and smaller seats keep their preferred zoom.
        let available = field.insetBy(dx: edgeClearance, dy: edgeClearance)
        let width = deal.reduce(hand.width) { max($0, $1.width) }
        let height = deal.reduce(hand.height) { max($0, $1.height) }
        let fit = min(available.width / max(width, 1), available.height / max(height, 1))
        let scale = min(Self.playMaxScale, fit, max(target, floor))
        return Pose(scale: scale, offset: CGPoint(x: hand.midX * scale - field.midX,
                                                 y: hand.midY * scale - field.midY))
    }

    func visibleSheetFraction(_ pose: Pose) -> CGFloat {
        field.width / max(sheet.width * pose.scale, 1)
    }

    // Start on the first displayed frame. Loading the next tray or missing a
    // refresh must never spend half the move before the player can see it.
    struct GlideClock {
        private var last: Double?
        private var elapsed: Double = 0

        mutating func advance(to timestamp: Double) -> CGFloat {
            if let last { elapsed += min(1.0/30, max(0, timestamp-last)) }
            last = timestamp
            return CGFloat(elapsed)
        }
    }

    // Seconds from the start of the pan. The empty rail clears first,
    // then the new stickers come in from the outside edge as the pan ends.
    struct TrayReveal {
        let time: CGFloat
        var opacity: CGFloat { max(1-time/0.10, (time-0.80)/0.16).clamped(0,1) }
        func remaining(_ index: Int) -> CGFloat {
            let start = 0.96 + 0.045 * CGFloat(index)
            return pow((1-(time-start)/0.22).clamped(0,1),3)
        }
    }

    struct Move {
        let from: Pose
        let to: Pose
        let field: CGRect
        let duration: Double

        enum Curve { case smooth, easeOut, hand }
        let curve: Curve
        init(from: Pose, to: Pose, field: CGRect, duration:Double?=nil, curve:Curve = .smooth) {
            self.curve = curve
            self.from = from
            self.to = to
            self.field = field
            let distance = from.center(in: field).distance(to.center(in: field)) * min(from.scale, to.scale)
            let travel = distance / max(1, min(field.width, field.height))
            let zoom = abs(log(to.scale / from.scale))
            self.duration = curve == .hand ? 1 : duration ?? Double((0.23 + 0.43 * travel + 0.36 * zoom).clamped(0.25, 0.90))
        }

        func sample(_ progress: CGFloat) -> Pose {
            if progress <= 0 { return from }
            if progress >= 1 { return to }
            let t: CGFloat
            switch curve {
            case .hand:
                // Symmetric cubic, with no initial kick and a matching soft stop.
                let u = min(progress, 1-progress)
                let distance = 4*u*u*u
                t = progress < 0.5 ? distance : 1-distance
            case .easeOut: t = 1-pow(1-progress,3)
            case .smooth: t = progress * progress * progress * (10 + progress * (6 * progress - 15))
            }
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
