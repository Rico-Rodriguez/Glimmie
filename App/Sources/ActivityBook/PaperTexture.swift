import AVFoundation
import SwiftUI

struct BookSoundButton: View {
    @ObservedObject private var sound = Sound.shared

    var body: some View {
        Button { sound.toggleMuted() } label: {
            Image(systemName: sound.muted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                .font(.system(size: 26, weight: .bold)).foregroundStyle(Theme.ink)
                .frame(width: 62, height: 62).background(Circle().fill(Theme.cream))
                .paperLedge(Theme.berryShade)
        }
        .accessibilityLabel(sound.muted ? "Turn sound on" : "Mute")
        .buttonStyle(Squish())
    }
}

/// Quiet friction only during actual travel. A stationary touch, pinch, interruption
/// or a muted page must never leave a looping player running.
final class PaperTexture {
    private var player: AVAudioPlayer?
    private var last: CGPoint?
    private var time = 0.0
    private var wax = false
    private var pause: DispatchWorkItem?
    private var observer: NSObjectProtocol?

    init() {
        observer = NotificationCenter.default.addObserver(forName: Sound.pauseLoopsNotification,
            object: nil, queue: .main) { [weak self] _ in self?.stop() }
    }

    deinit {
        if let observer { NotificationCenter.default.removeObserver(observer) }
        stop()
    }

    func begin(_ point: CGPoint, crayon: Bool) {
        stop()
        guard !Sound.isMuted else { return }
        if player == nil, let url = Bundle.main.url(forResource: "graphite", withExtension: "caf")
            ?? Bundle.main.url(forResource: "graphite", withExtension: "wav") {
            player = try? AVAudioPlayer(contentsOf: url)
            player?.enableRate = true
            player?.numberOfLoops = -1
            player?.prepareToPlay()
        }
        wax = crayon
        last = point
        time = ProcessInfo.processInfo.systemUptime
    }

    func follow(_ point: CGPoint) {
        guard let old = last, let player, !Sound.isMuted else { return }
        let now = ProcessInfo.processInfo.systemUptime
        let speed = min(1, Double(hypot(point.x - old.x, point.y - old.y)) / max(0.008, now - time) / 1650)
        last = point
        time = now
        guard speed > 0.003 else { return }
        player.rate = Float((wax ? 0.56 : 0.85) + speed * 0.58)
        player.volume = Float(0.06 + speed * 0.22)
        if !player.isPlaying { player.play() }
        pause?.cancel()
        let task = DispatchWorkItem { [weak self] in self?.player?.pause() }
        pause = task
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.07, execute: task)
    }

    func stop() {
        pause?.cancel()
        player?.pause()
        last = nil
    }
}
