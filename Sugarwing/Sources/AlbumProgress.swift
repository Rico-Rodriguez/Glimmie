import UIKit

// Only first clears count. The shelf, locks and score use the same ordered
// tasks, including credit for packs already finished in an older album.
extension Scrapbook {
    static func taskDifficulty(_ id: Int) -> String {
        switch (Sheet(rawValue: id) ?? .pearl).places.count {
        case ...8: return "Very Easy"
        case ...13: return "Easy"
        default: return "Hard"
        }
    }

    struct PackTask {
        let title: String
        let pages: Set<Int>
        let goal: Int

        func progress(_ earned: Set<Int>) -> Int {
            min(goal, pages.intersection(earned).count)
        }
    }

    private static let tasks: [PackTask] = {
        func finish(_ count: Int, _ difficulty: String) -> PackTask {
            PackTask(title: "Finish \(count) Packs of \(difficulty) difficulty.",
                     pages: Set(ladder.filter { taskDifficulty($0) == difficulty }), goal: count)
        }
        // Each pair opens the next two packs. Remix has its own ribbon
        // and counts toward Easy, even though it shares Pearl's dies.
        return [
            finish(2, "Easy"), finish(4, "Easy"), finish(6, "Easy"),
            finish(2, "Hard"),
            PackTask(title: "Finish every Sugarwing pack.", pages: Set(ladder), goal: ladder.count)
        ]
    }()

    static func required(_ id: Int) -> Int {
        guard let index = ladder.firstIndex(of: id) else { return .max }
        let starters = 3
        return index < starters ? 0 : 1 + (index - starters) / 2
    }

    func remainingTasks(_ id: Int) -> Int {
        Self.tasks.prefix(Self.required(id)).filter { $0.progress(ribbons) < $0.goal }.count
    }

    func unlockCondition(_ id: Int) -> String? {
        guard Self.ladder.contains(id), !available(id) else { return nil }
        let count = remainingTasks(id)
        return "Complete \(count) more task\(count == 1 ? "" : "s") to unlock!"
    }

    func task(for earned: Set<Int>) -> PackTask {
        Self.tasks.first { $0.progress(earned) < $0.goal } ?? Self.tasks.last!
    }

    // Keep the task as it appeared on this deal. A later clear, rotation
    // or relaunch must not relabel the score with the next shelf task.
    struct TaskResult: Codable, Equatable {
        let title: String
        let goal: Int
        let before: Int
        let after: Int
        let packs: [Int]
        var completed: Bool { before < goal && after == goal }
    }

    func taskResult(from earlier: Set<Int>, packs: [Int]) -> TaskResult {
        // An imported album may already have both Hard packs open. If it
        // clears that pair early, name and pay the task the lock counted.
        let task = Self.tasks.first {
            $0.progress(earlier) < $0.goal && $0.progress(ribbons) == $0.goal
        } ?? task(for: earlier)
        return TaskResult(title: task.title, goal: task.goal, before: task.progress(earlier),
                          after: task.progress(ribbons), packs: packs)
    }

    var taskTitle: String { task(for: ribbons).title }
    var taskProgress: Int { task(for: ribbons).progress(ribbons) }
    var taskGoal: Int { task(for: ribbons).goal }
    func taskIncludes(_ id: Int) -> Bool { task(for: ribbons).pages.contains(id) }

    struct Rank {
        let points: Int
        private static let step = 15_000
        private var level: Int { points / Self.step }
        var title: String { level == 0 ? "Beginner" : (level == 1 ? "Collector" : "Master") }
        var goal: Int { (level + 1) * Self.step }
        var fraction: CGFloat { CGFloat(points % Self.step) / CGFloat(Self.step) }
    }

    var rankTitle: String { Rank(points: albumScore).title }
    var rankFraction: CGFloat { Rank(points: albumScore).fraction }
}
