import UIKit

/// Stays above the finished sheet. Awarding and persistence happen at
/// placement time, so the player can leave at any frame of the tally.
final class Tally: UIButton {
    private let points = UILabel()
    private let detail = UILabel()
    private let track = UIView()
    private let fill = UIView()
    private let score: SheetScore
    private let summary: String
    private var link: CADisplayLink?
    private var started: CFTimeInterval = 0
    private var stage = -1
    private var width: CGFloat = 0
    private let compact: Bool
    var open: (() -> Void)?
    var chime: (() -> Void)?

    init(score: SheetScore, sheet: Sheet, summary: String, frame: CGRect) {
        self.score = score
        self.summary = summary
        compact = frame.height < 60
        super.init(frame: frame)
        let h = bounds.height
        let icon = UIImageView(image: Art.stickers[sheet.mascot])
        icon.frame = CGRect(x:5,y:4,width:h-8,height:h-8)
        icon.transform = CGAffineTransform(rotationAngle:-0.12)
        icon.shade(1.6,0.38)
        addSubview(icon)
        backgroundColor = UIColor(hex:0xfff7e3)
        layer.cornerRadius = compact ? 12:17
        layer.cornerCurve = .continuous
        layer.borderColor = UIColor(hex:0xffda90).cgColor
        layer.borderWidth = 2
        shade(3,0.4)
        let end = bounds.width - (compact ? 10:14)
        var edge = end
        if let id = score.unlocked {
            let prize = UIImageView(image:Art.packets[id])
            let height = h*0.85
            edge -= height * 0.67
            prize.frame = CGRect(x:edge,y:(h-height)/2,width:height*0.67,height:height)
            prize.transform = CGAffineTransform(rotationAngle:0.09)
            prize.shade(2,0.46)
            addSubview(prize)
            edge -= 6
        }
        width = max(1, edge-h-3)
        points.font = .monospacedDigitSystemFont(ofSize:compact ? 17:26,weight:.heavy)
        points.textColor = UIColor(hex:0x42284e)
        detail.font = .systemFont(ofSize:compact ? 11:14,weight:.bold)
        detail.textColor = sheet.color
        for text in [points,detail] {
            text.adjustsFontSizeToFitWidth = true
            text.minimumScaleFactor = 0.55
            text.textAlignment = .center
            addSubview(text)
        }
        points.frame = CGRect(x:h,y:h*0.045,width:width,height:h*0.41)
        detail.frame = CGRect(x:h,y:h*0.43,width:width,height:h*0.29)
        track.frame = CGRect(x:h,y:h*0.77,width:width,height:h*0.085)
        track.layer.cornerRadius = track.bounds.height/2
        track.backgroundColor = UIColor(hex:0xe8dacc)
        track.isUserInteractionEnabled = false
        fill.frame = track.bounds
        fill.backgroundColor = UIColor(hex:0x16a688)
        fill.layer.cornerRadius = track.layer.cornerRadius
        addSubview(track)
        track.addSubview(fill)
        accessibilityLabel = "\(score.total) points. " + summary
        addTarget(self, action:#selector(activate), for:.touchUpInside)
        display(score.total,summary)
    }
    required init?(coder:NSCoder) { fatalError() }

    func play() {
        guard window != nil, UIView.areAnimationsEnabled, !UIAccessibility.isReduceMotionEnabled else {return}
        display(0,"\(score.stickers) stickers")
        started = CACurrentMediaTime() + 0.40
        let link = CADisplayLink(target:self,selector:#selector(step(_:)))
        link.preferredFramesPerSecond = 30
        link.add(to:.main,forMode:.common)
        self.link = link
    }
    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil { stop() }
    }
    @objc private func activate() {
        if link != nil { stop() } else { open?() }
    }
    private func stop() {
        link?.invalidate()
        link = nil
        display(score.total,summary)
    }
    private func display(_ amount: Int, _ caption: String) {
        points.text = "\(amount.formatted()) pts"
        detail.text = caption
        fill.frame.size.width = width * CGFloat(amount) / CGFloat(max(1,score.total))
    }
    @objc private func step(_ sender: CADisplayLink) {
        var time = sender.targetTimestamp - started
        guard time >= 0 else {return}
        let steps: [(Int,String,Double)] = [
            (score.base, "\(score.stickers) stickers", 0.95),
            (score.linkBonus, "\(score.joined ?? 0) linked  +\(score.linkBonus)", 0.52),
            (score.discovery, "No hints  +10%", 0.54),
            (score.reward, "Star milestone  +20%", 0.57)
        ]
        var subtotal = 0
        for (index,item) in steps.enumerated() where item.0 > 0 {
            let (value,title,duration) = item
            if time < duration+0.20 {
                if stage != index { stage = index; chime?() }
                let u = min(1,time/duration)
                let credited = Int((Double(value)*u*u*(3-2*u)).rounded())
                display(subtotal+credited,title)
                return
            }
            time -= duration + 0.20
            subtotal += value
        }
        stop()
    }
}
