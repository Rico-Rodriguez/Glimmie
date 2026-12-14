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
        private var translation = PuffyTranslation()
        private var pinch = PuffyPinch()

        private var vector: CGSize? {
            guard let first, let second else { return nil }
            let a = first.location(in: self), b = second.location(in: self)
            return CGSize(width: b.x - a.x, height: b.y - a.y)
        }

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
            for touch in touches {
                if first == nil {
                    let start = touch.location(in: self)
                    guard let key = owner?.begin(start) else { continue }
                    translation.rebase(start)
                    token = key
                    first = touch
                } else if let first, second == nil {
                    translation.rebase(first.location(in: self), touch.location(in: self))
                    second = touch
                    pinch.begin(vector)
                }
            }
        }

        private func send(ended: Bool) {
            guard let token, let first else { return }
            translation.move(first.location(in: self), second?.location(in: self))
            let current = vector
            let previous = pinch.advance(current)
            owner?.update(token, translation.delta, previous, current, ended)
        }

        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
            send(ended: false)
        }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
            guard let first else { return }
            if let second, touches.contains(second) {
                send(ended: touches.contains(first))
                self.second = nil
                translation.rebase(first.location(in: self))
                pinch.begin(nil)
                if touches.contains(first) { reset() }
            } else if touches.contains(first) {
                send(ended: second == nil)
                if let next = second {
                    // Either finger may finish first. Rebase the survivor.
                    translation.rebase(next.location(in: self))
                    self.first = next
                    second = nil
                    pinch.begin(nil)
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
            pinch.begin(nil)
            translation = PuffyTranslation()
            token = nil
        }
    }
}
