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
    private let progress:CGFloat
    private var width: CGFloat = 0
    private let compact: Bool
    var open: (() -> Void)?

    init(score: SheetScore, sheet: Sheet, art: Int, summary: String, progress: CGFloat, frame: CGRect) {
        self.score = score
        self.summary = summary
        self.progress=progress
        compact = frame.height < 60
        super.init(frame: frame)
        let h = bounds.height
        let icon = UIImageView(image: Art.stickers[art])
        icon.frame = CGRect(x:5,y:4,width:h-8,height:h-8)
        icon.transform = CGAffineTransform(rotationAngle:-0.12)
        icon.shade(1.6,0.38)
        addSubview(icon)
        setBackgroundImage(PaperSlip.image(bounds.size),for:.normal)
        shade(3,0.4)
        let end = bounds.width - (compact ? 10:14)
        let edge=end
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
        settle()
    }
    required init?(coder:NSCoder){fatalError()}
    @objc private func activate(){open?()}
    func update(count:CGFloat,bar:CGFloat) {
        let value=Int((CGFloat(score.total)*count).rounded())
        points.text="\(value.formatted()) pts"
        detail.text=count<1 ? "\(score.stickers) stickers":summary
        fill.frame.size.width=width*progress*bar
    }
    func settle(){update(count:1,bar:1)}
}
