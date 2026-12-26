import UIKit

/// A completed deal is already saved. Read the two ends of the progress
/// animation once so a replay only adds the improvement over its old best.
final class Tally: UIView {
    private weak var game: Game?
    private let score: SheetScore
    private let initialPoints: Int
    private let earnedPoints: Int
    private let task: Scrapbook.TaskResult
    private let noHintsLabel: String
    private let rewardLabel: String
    private let linksLabel: String

    let paper = UIButton(type: .custom)
    let reward = UIButton(type: .custom)
    let done = UIButton(type: .custom)
    let share = UIButton(type: .custom)
    private let heading = UILabel()
    private let lifetime = UILabel()
    private let points = UILabel()
    private let breakdown = UILabel()
    private let unlocks = UILabel()
    private let rank = UILabel()
    private let ring = CAShapeLayer()
    private let collectionBar = Meter()
    private let taskBar = Meter()
    private let taskPaper = UIView()
    private let skip = UIButton(type: .custom)

    init(game: Game, score: SheetScore) {
        let book = game.book
        self.game = game
        self.score = score
        earnedPoints = min(book.albumScore, max(0, score.total - (score.priorBest ?? 0)))
        initialPoints = book.albumScore - earnedPoints

        task = score.task ?? book.taskResult(from: book.ribbons, packs: [])
        noHintsLabel = score.usedHint ? "Hint used" : "No hints +10% (+\(score.discovery.formatted()))"
        let reason = score.task == nil ? "Milestone" : "Task complete"
        rewardLabel = score.reward == 0 ? "" : "\(reason) +20% (+\(score.reward.formatted()))"
        linksLabel = score.linkBonus == 0 ? "" : "Linked +\(score.linkBonus.formatted())"

        super.init(frame: game.view.bounds)
        accessibilityViewIsModal = true
        let area = game.area
        let width = min(560, area.width * 0.965, area.height * 1.18)
        let height = min(width * 0.49, area.height * (game.landscape ? 0.30 : 0.25))
        paper.frame = CGRect(x: area.midX - width/2, y: area.minY, width: width, height: height)
        taskPaper.frame = CGRect(x: paper.frame.minX + 3, y: paper.frame.maxY - 7,
                                 width: width - 6, height: height * 0.55 + 7)
        addSubview(taskPaper)
        addSubview(paper)
        buildScore(book)
        buildTask()
        buildReward(area, width: width)

        skip.frame = bounds
        skip.accessibilityLabel = "Skip to final score"
        skip.addAction(UIAction { [weak game] _ in game?.ceremony?.cancel() }, for: .touchUpInside)
        addSubview(skip)

        let sticker = book.foilPrize ?? book.coverArt
        let browse = UIAction { [weak game] _ in
            guard let game else { return }
            game.browsingCollection = true
            game.previewSticker(sticker)
        }
        paper.addAction(browse, for: .touchUpInside)
        reward.addAction(browse, for: .touchUpInside)
        reward.accessibilityLabel = book.foilPrize == nil ? "Browse collected stickers" : "View new foil sticker"
        done.addAction(UIAction { [weak game, weak self] _ in
            guard let self, let game else { return }
            game.dismissTally(self)
        }, for: .touchUpInside)
        share.addAction(UIAction { [weak game, weak self] _ in
            guard let self, let game, game.presentedViewController == nil else { return }
            let message = "I finished \(book.title) in Sugarwing with \(score.total.formatted()) points!"
            let sheet = UIActivityViewController(activityItems: [message, Art.stickers[book.coverArt]],
                                                 applicationActivities: nil)
            sheet.popoverPresentationController?.sourceView = self.share
            sheet.popoverPresentationController?.sourceRect = self.share.bounds
            game.present(sheet, animated: !game.reduced)
        }, for: .touchUpInside)
    }
    required init?(coder: NSCoder) { fatalError() }

    // Keep exposed stickers available to the sheet's existing inspect and
    // lift gestures once the animated sequence has settled.
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let hit = super.hitTest(point, with: event)
        if skip.isHidden, hit === self, !taskPaper.frame.contains(point) { return nil }
        return hit
    }

    override func willMove(toSuperview newSuperview: UIView?) {
        super.willMove(toSuperview: newSuperview)
        if newSuperview == nil, let game, game.tally === self {
            game.rail.isHidden = false
            game.toolsBar.isHidden = false
        }
    }

    private func buildScore(_ book: Scrapbook) {
        let w = paper.bounds.width, h = paper.bounds.height
        paper.setBackgroundImage(PaperSlip.image(paper.bounds.size), for: .normal)
        paper.shade(3, 0.4)
        let details = [noHintsLabel, rewardLabel, linksLabel].filter { !$0.isEmpty }
        breakdown.text = details.joined(separator: "  ·  ")
        paper.accessibilityLabel = "\(score.total.formatted()) points. Base \(score.base.formatted()). \(details.joined(separator: ". ")). \(book.collection.count) stickers collected. \(book.rankTitle). \(book.albumScore.formatted()) album points."
        paper.accessibilityHint = "Browse your collection"
        for title in [heading, lifetime, points, breakdown, rank] {
            title.textColor = Shelf.ink
            title.textAlignment = .center
            title.adjustsFontSizeToFitWidth = true
            title.minimumScaleFactor = 0.55
            paper.addSubview(title)
        }
        heading.frame = CGRect(x: w*0.045, y: h*0.055, width: w*0.91, height: h*0.29)
        lifetime.frame = heading.frame
        lifetime.textAlignment = .right
        lifetime.font = Shelf.font(h*0.16)
        lifetime.text = book.collection.count.formatted()
        let rule = UIView(frame: CGRect(x: w*0.07, y: h*0.345, width: w*0.86, height: 2))
        rule.backgroundColor = Shelf.ink.withAlphaComponent(0.30)
        rule.isUserInteractionEnabled = false
        paper.addSubview(rule)

        breakdown.frame = CGRect(x: w*0.05, y: h*0.21, width: w*0.90, height: h*0.125)
        breakdown.font = Shelf.font(h*0.10, weight: .bold)
        points.frame = CGRect(x: w*0.21, y: h*0.35, width: w*0.58, height: h*0.35)
        points.font = Shelf.font(h*0.295)
        collectionBar.install(in: paper, frame: CGRect(x: w*0.245, y: h*0.70,
                                                       width: w*0.51, height: h*0.147),
                              color: UIColor(hex: 0x52ddc7))

        let d = min(w*0.16, h*0.37)
        let avatar = UIImageView(image: Art.stickers[68])
        avatar.frame = CGRect(x: w*0.13 - d/2, y: h*0.645 - d/2, width: d, height: d)
        avatar.backgroundColor = Shelf.paper
        avatar.layer.cornerRadius = d/2
        avatar.layer.borderWidth = d*0.065
        avatar.layer.borderColor = UIColor(hex: 0xd4e5d9).cgColor
        ring.path = UIBezierPath(arcCenter: CGPoint(x: d/2, y: d/2), radius: d*0.465,
                                 startAngle: -.pi/2, endAngle: 1.5 * .pi, clockwise: true).cgPath
        ring.lineWidth = d*0.07
        ring.lineCap = .round
        ring.strokeColor = UIColor(hex: 0x2bcc7b).cgColor
        ring.fillColor = nil
        ring.actions = ["strokeEnd": NSNull()]
        avatar.layer.addSublayer(ring)
        paper.insertSubview(avatar, belowSubview: rank)
        rank.frame = CGRect(x: w*0.035, y: h*0.79, width: w*0.19, height: h*0.14)
        rank.font = Shelf.font(h*0.103)
        rank.layer.cornerRadius = rank.bounds.height/2
        rank.backgroundColor = .white
        rank.clipsToBounds = true

        for (y, angle) in [(CGFloat(0.50), CGFloat(-0.07)), (0.735, 0.11)] {
            let card = mystery(width: h*0.185)
            card.center = CGPoint(x: w*0.873, y: h*y)
            card.transform = CGAffineTransform(rotationAngle: angle)
            paper.addSubview(card)
        }
    }

    private func buildTask() {
        let w = taskPaper.bounds.width, h = taskPaper.bounds.height
        taskPaper.isUserInteractionEnabled = false
        taskPaper.isAccessibilityElement = true
        let names = task.packs.map { PackDesign($0).title }.joined(separator: " & ")
        let message = names.isEmpty ? "" : "Unlocked \(names)"
        taskPaper.accessibilityLabel = "\(task.title) \(task.after) of \(task.goal). \(message)"
        let slip = Shelf.slip(in: taskPaper, taskPaper.bounds)
        let barY = h * (names.isEmpty ? 0.53 : 0.44)
        let title = Shelf.text(task.title, h*0.175, in: slip,
                               CGRect(x: w*0.06, y: barY - h*0.30, width: w*0.79, height: h*0.30))
        title.font = Shelf.font(h*0.175, weight: .bold)
        Shelf.check(in: slip, CGRect(x: w*0.115, y: barY, width: h*0.23, height: h*0.27),
                    filled: task.after == task.goal)
        taskBar.install(in: slip, frame: CGRect(x: w*0.225, y: barY, width: w*0.56, height: h*0.26),
                        color: Shelf.mint)
        unlocks.frame = CGRect(x: w*0.04, y: h*0.705, width: w*0.79, height: h*0.22)
        unlocks.text = message
        unlocks.textAlignment = .center
        unlocks.adjustsFontSizeToFitWidth = true
        unlocks.font = Shelf.font(h*0.15)
        unlocks.textColor = Shelf.ink
        slip.addSubview(unlocks)
        let icon = mystery(width: h*0.34)
        icon.center = CGPoint(x: w*0.89, y: h*0.60)
        icon.transform = CGAffineTransform(rotationAngle: 0.11)
        slip.addSubview(icon)
    }

    private func buildReward(_ area: CGRect, width: CGFloat) {
        let height = max(44, min(66, width*0.14, area.height*0.13))
        let buttonWidth = min(width*0.40, height*2.65)
        done.frame = CGRect(x: area.midX - buttonWidth/2, y: area.maxY - height,
                            width: buttonWidth, height: height)
        done.setBackgroundImage(PaperSlip.image(done.bounds.size), for: .normal)
        done.layer.cornerRadius = height*0.32
        done.clipsToBounds = true
        done.setTitle("DONE!", for: .normal)
        done.titleLabel?.font = Shelf.font(height*0.56)
        done.setTitleColor(Shelf.ink, for: .normal)
        done.setTitleColor(.systemTeal, for: .highlighted)
        done.accessibilityLabel = "Done. Return to the pack grid"
        addSubview(done)
        share.frame = CGRect(x: area.maxX - height - 6, y: done.frame.minY, width: height, height: height)
        Shelf.sticker(share)
        let config = UIImage.SymbolConfiguration(pointSize: height*0.52, weight: .bold)
        share.setImage(UIImage(systemName: "square.and.arrow.up", withConfiguration: config), for: .normal)
        share.accessibilityLabel = "Share score"
        addSubview(share)

        let space = max(1, done.frame.minY - taskPaper.frame.maxY - 14)
        let card = mystery(width: min(width*0.21, space/1.31))
        reward.bounds = card.bounds
        reward.center = CGPoint(x: area.midX, y: done.frame.minY - card.bounds.height/2 - 9)
        reward.addSubview(card)
        reward.shade(6, 0.47)
        addSubview(reward)
    }

    private func mystery(width w: CGFloat) -> UIView {
        let card = UIView(frame: CGRect(x: 0, y: 0, width: w, height: w*1.30))
        card.isUserInteractionEnabled = false
        card.backgroundColor = UIColor(hex: 0x1eaa78)
        card.layer.cornerRadius = w*0.105
        card.layer.borderColor = UIColor.white.cgColor
        card.layer.borderWidth = max(1, w*0.052)
        card.shade(1.5, 0.4)
        let inset = card.bounds.insetBy(dx: w*0.10, dy: w*0.11)
        let mark = Shelf.text("?", w*0.94, in: card, inset)
        mark.textColor = UIColor(hex: 0xffef81)
        mark.backgroundColor = UIColor(hex: 0x58cb83)
        mark.layer.cornerRadius = w*0.06
        mark.clipsToBounds = true
        mark.shadowColor = Shelf.ink
        mark.shadowOffset = CGSize(width: 0, height: w*0.027)
        return card
    }

    func update(base: CGFloat, noHints: CGFloat, taskProgress: CGFloat,
                taskBonus: CGFloat, links: CGFloat, final: Bool) {
        let title: String
        if final { title = "Final Score:" }
        else if links > 0 && score.linkBonus > 0 { title = linksLabel }
        else if taskBonus > 0 && score.reward > 0 { title = rewardLabel }
        else if noHints > 0 { title = noHintsLabel }
        else { title = "Stickers collected:" }
        if heading.text != title {
            lifetime.isHidden = base == 1
            heading.text = title
            heading.frame.size.height = paper.bounds.height * (final ? 0.16 : 0.29)
            heading.font = Shelf.font(paper.bounds.height * (final ? 0.14 : 0.125))
            heading.textAlignment = lifetime.isHidden ? .center : .left
        }
        breakdown.isHidden = !final
        unlocks.isHidden = taskProgress < 1
        let total = CGFloat(score.base)*base + CGFloat(score.discovery)*noHints
            + CGFloat(score.reward)*taskBonus + CGFloat(score.linkBonus)*links
        points.text = Int(total.rounded()).formatted()
        let fraction = total / CGFloat(max(1, score.total))
        let rankValue = Scrapbook.Rank(points: initialPoints + Int((CGFloat(earnedPoints)*fraction).rounded()))
        collectionBar.show(CGFloat(rankValue.points), of: rankValue.goal)
        ring.strokeEnd = rankValue.fraction
        rank.text = rankValue.title
        taskBar.show(CGFloat(task.before) + CGFloat(task.after - task.before)*taskProgress, of: task.goal)
    }

    func pose(slide: CGFloat, task: CGFloat, stamp: CGFloat, controls: CGFloat) {
        let travel = paper.center.y + paper.bounds.height/2 + 6
        paper.transform = CGAffineTransform(translationX: 0, y: -travel*(1-slide))
        taskPaper.alpha = task
        taskPaper.transform = CGAffineTransform(translationX: 0, y: -taskPaper.bounds.height*(1-task))
        reward.alpha = min(1, stamp*4)
        let scale = 0.75 + 0.25*stamp + 0.15*sin(.pi*stamp)
        reward.transform = CGAffineTransform(translationX: 0, y: (bounds.maxY - reward.center.y + reward.bounds.height)*(1-stamp))
            .rotated(by: 0.085 + (1-stamp)*0.20).scaledBy(x: scale, y: scale)
        done.alpha = controls
        share.alpha = controls
    }

    func settle() {
        pose(slide: 1, task: 1, stamp: 1, controls: 1)
        update(base: 1, noHints: 1, taskProgress: 1, taskBonus: 1, links: 1, final: true)
        skip.isHidden = true
    }

    func leave() {
        let rise = CGAffineTransform(translationX: 0, y: -taskPaper.frame.maxY - 10)
        taskPaper.transform = rise
        paper.transform = rise
        reward.transform = CGAffineTransform(translationX: 0, y: bounds.height - reward.center.y + reward.bounds.height)
            .rotated(by: -0.12)
        done.alpha = 0
        share.alpha = 0
    }

    private final class Meter: UIView {
        private let fill = UIView()
        private let caption = UILabel()

        func install(in parent: UIView, frame: CGRect, color: UIColor) {
            self.frame = frame
            isUserInteractionEnabled = false
            backgroundColor = .white
            layer.cornerRadius = frame.height/2
            clipsToBounds = true
            fill.backgroundColor = color
            addSubview(fill)
            caption.frame = bounds.insetBy(dx: 3, dy: 0)
            caption.font = Shelf.font(frame.height*0.67)
            caption.textColor = Shelf.ink
            caption.textAlignment = .center
            caption.adjustsFontSizeToFitWidth = true
            addSubview(caption)
            parent.addSubview(self)
        }

        func show(_ value: CGFloat, of goal: Int) {
            fill.frame = CGRect(x: 0, y: 0, width: bounds.width * (value / CGFloat(goal)).clamped(0, 1),
                                height: bounds.height)
            caption.text = "\(Int(value.rounded()).formatted())/\(goal.formatted())"
        }
    }
}
