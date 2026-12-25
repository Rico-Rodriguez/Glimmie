import UIKit

// The album already records first clears and personal bests. Deriving tasks
// from those records gives imported albums credit without a second save key.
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
        func pair(_ difficulty: String) -> PackTask {
            PackTask(title: "Finish 2 Packs of \(difficulty) difficulty.",
                     pages: Set(ladder.filter { taskDifficulty($0) == difficulty }), goal: 2)
        }
        // Offer the Hard pair once both packs are unlocked, including
        // for albums that already have an inherited Hard pack.
        let hard = pair("Hard")
        let threshold = ladder.filter { hard.pages.contains($0) }.prefix(hard.goal)
            .map { required($0) }.max() ?? 0
        return [
            pair("Easy"),
            PackTask(title: "Earn \(threshold) stars.", pages: Set(Sheet.allCases.indices), goal: threshold),
            hard,
            PackTask(title: "Finish every Sugarwing pack.", pages: Set(ladder), goal: ladder.count)
        ]
    }()

    func task(for earned: Set<Int>) -> PackTask {
        Self.tasks.first { $0.progress(earned) < $0.goal } ?? Self.tasks.last!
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
