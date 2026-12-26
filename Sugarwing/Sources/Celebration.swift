import UIKit

extension Game {
    // Fresh completions arrive after the camera has fitted the whole sheet.
    // A restored or resized sheet goes straight to the same final controls.
    func finish(_ celebrate: Bool) {
        ceremony?.cancel()
        tally?.removeFromSuperview()
        if !celebrate { overview(false) }
        toolsBar.isHidden = true
        rail.isHidden = true
        if celebrate, newlyScored {
            pendingUnlock = book.score?.task?.packs.first { book.pendingPacks?.contains($0) == true }
        }

        let score = book.score ?? SheetScore(stickers: book.placed.count, usedHint: true, unlocked: nil)
        let card = Tally(game: self, score: score)
        view.addSubview(card)
        tally = card
        guard celebrate, newlyScored, !reduced, UIView.areAnimationsEnabled, view.window != nil else {
            card.settle()
            return
        }
        let scene = Celebration(game: self, card: card)
        ceremony = scene
        scene.begin()
    }

    func dismissTally(_ card: Tally) {
        guard tally === card, card.isUserInteractionEnabled, !lock else { return }
        card.isUserInteractionEnabled = false
        guard !reduced, UIView.areAnimationsEnabled, view.window != nil else {
            goHome()
            return
        }
        lock = true
        foley.play(.swish)
        UIView.animate(withDuration: 0.39, delay: 0, options: .curveEaseIn) {
            card.leave()
            self.stage.transform = CGAffineTransform(translationX: 0, y: self.view.bounds.height)
        } completion: { [weak self, weak card] _ in
            guard let self, let card, self.tally === card else { return }
            self.lock = false
            self.goHome()
        }
    }
}

// Only the presentation runs on this clock. Tapping through the sequence
// and rotating during it both terminate the link without changing the book.
@MainActor final class Celebration: NSObject {
    private weak var game: Game?
    private let card: Tally
    private var link: CADisplayLink?
    private var start: CFTimeInterval = 0
    private var lastTick = 0
    private var finalized = false
    private var stamped = false

    init(game: Game, card: Tally) {
        self.game = game
        self.card = card
        super.init()
    }

    func begin() {
        card.pose(slide: 0, task: 0, stamp: 0, controls: 0)
        card.update(base: 0, noHints: 0, taskProgress: 0, taskBonus: 0, links: 0, final: false)
        game?.foley.play(.celebrate, weight: 0.67)
        start = CACurrentMediaTime()
        let timer = CADisplayLink(target: self, selector: #selector(step(_:)))
        timer.add(to: .main, forMode: .common)
        link = timer
    }

    @objc private func step(_ timer: CADisplayLink) {
        guard let game, card.window != nil, !game.reduced else { cancel(); return }
        let time = timer.targetTimestamp - start
        func progress(_ at: Double, _ duration: Double) -> CGFloat {
            let t = CGFloat((time - at) / duration).clamped(0, 1)
            return t*t*(3 - 2*t)
        }

        let count = progress(0.46, 0.95)
        let noHints = progress(1.50, 0.35)
        let task = progress(1.80, 0.31)
        let taskProgress = progress(1.98, 0.43)
        // Show the completed task before applying 20% to the subtotal.
        // A linked group is a flat addition, never part of that subtotal.
        let taskBonus = progress(2.47, 0.43)
        let linksStart = (game.book.score?.reward ?? 0) > 0 ? 3.18 : 2.47
        let links = progress(linksStart, 0.34)
        let finish = linksStart + ((game.book.score?.linkBonus ?? 0) > 0 ? 0.56 : 0)
        let stamp = progress(finish - 0.26, 0.54)
        let controls = progress(finish + 0.32, 0.24)
        card.pose(slide: progress(0.04, 0.32), task: task, stamp: stamp, controls: controls)
        card.update(base: count, noHints: noHints, taskProgress: taskProgress,
                    taskBonus: taskBonus, links: links, final: time >= finish)
        let tick = Int(11 * count)
        if tick > lastTick {
            lastTick = tick
            game.foley.play(.count)
        }
        if time >= finish, !finalized {
            finalized = true
            game.foley.success()
        }
        if stamp == 1, !stamped {
            stamped = true
            game.foley.play(.reveal, weight: 0.45)
            Sparkle.scatter(on: card.reward.layer, around: card.reward.bounds)
        }
        if controls == 1 { cancel() }
    }

    func cancel() {
        link?.invalidate()
        link = nil
        card.settle()
        game?.foley.stopSting()
        game?.ceremony = nil
    }
}
