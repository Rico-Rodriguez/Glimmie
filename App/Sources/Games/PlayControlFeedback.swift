/// Shared by the standalone play rooms. Navigation has a paper turn, while
/// history controls acknowledge only edits that reached storage.
enum PlayControlFeedback {
    static func turn() {
        Sound.shared.play(.flip, volume: 0.28)
        Sound.shared.tap()
    }

    static func history(saved: Bool) {
        guard saved else { return }
        Sound.shared.play(.tap, volume: 0.35)
        Sound.shared.tap()
    }
}
