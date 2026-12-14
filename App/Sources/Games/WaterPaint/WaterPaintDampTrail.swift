import Foundation

/// Ephemeral paper moisture; never part of the saved reveal.
struct WaterPaintDampTrail {
    struct Deposit {
        let point: CGPoint
        let time: TimeInterval
    }
    static let lifetime: TimeInterval = 0.86
    private(set) var deposits: [Deposit] = []

    mutating func add(_ point: CGPoint, at time: TimeInterval) {
        deposits.removeAll { time - $0.time >= Self.lifetime }
        if let last = deposits.last, hypot(last.point.x - point.x, last.point.y - point.y) < 10 { return }
        if deposits.count == 9 { deposits.removeFirst() }
        deposits.append(Deposit(point: point, time: time))
    }

    static func pose(age: TimeInterval) -> (spread: CGFloat, moisture: Double)? {
        guard age >= 0, age < lifetime else { return nil }
        return (CGFloat(0.65 + 0.53 * min(1, age / 0.22)),
                0.24 * (1 - max(0, (age - 0.22) / (lifetime - 0.22))))
    }
}
