import SwiftUI
import UIKit

/// One stable surface across the sheet and spread. The sticker can change
/// layers without losing UIKit's touch, and all points are in book space.
struct PuffyTouchSurface: UIViewRepresentable {
    let begin: (CGPoint) -> UUID?
    let update: (UUID, CGSize, CGSize?, CGSize?, Bool) -> Void
    let cancel: () -> Void

    func makeUIView(context: Context) -> Surface {
        let view = Surface()
        view.isMultipleTouchEnabled = true
        view.isAccessibilityElement = false
        view.backgroundColor = .clear
        view.owner = self
        return view
    }

    func updateUIView(_ view: Surface, context: Context) { view.owner = self }

    final class Surface: UIView {
        var owner: PuffyTouchSurface?
        private var token: UUID?
        private var first: UITouch?
        private var second: UITouch?
        private var start = CGPoint.zero
        private var previous: CGSize?

        private var vector: CGSize? {
            guard let first, let second else { return nil }
            let a = first.location(in: self), b = second.location(in: self)
            return CGSize(width: b.x - a.x, height: b.y - a.y)
        }

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
            for touch in touches {
                if first == nil {
                    start = touch.location(in: self)
                    guard let key = owner?.begin(start) else { continue }
                    token = key
                    first = touch
                } else if second == nil {
                    second = touch
                    previous = vector
                }
            }
        }

        private func send(ended: Bool) {
            guard let token, let first else { return }
            let p = first.location(in: self)
            let delta = CGSize(width: p.x - start.x, height: p.y - start.y)
            let current = vector
            owner?.update(token, delta, previous, current, ended)
            previous = current
        }

        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
            send(ended: false)
        }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
            guard let first else { return }
            if let second, touches.contains(second) {
                send(ended: touches.contains(first))
                self.second = nil
                previous = nil
                if touches.contains(first) { reset() }
            } else if touches.contains(first) {
                send(ended: second == nil)
                if let next = second {
                    // Either finger may finish first. Rebase the survivor.
                    let a = first.location(in: self), b = next.location(in: self)
                    start = CGPoint(x: start.x + b.x - a.x, y: start.y + b.y - a.y)
                    self.first = next
                    second = nil
                    previous = nil
                } else { reset() }
            }
        }

        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
            owner?.cancel()
            reset()
        }

        private func reset() {
            first = nil
            second = nil
            previous = nil
            token = nil
        }
    }
}
