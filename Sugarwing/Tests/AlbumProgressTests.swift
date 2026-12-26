import XCTest
@testable import Sugarwing

final class AlbumProgressTests: XCTestCase {
    private func finish(_ page: Int, in book: inout Scrapbook) throws -> SheetScore {
        XCTAssertTrue(book.openPage(page))
        let slot = CGRect(x: 0, y: 0, width: 40, height: 40)
        for _ in book.sheet.places {
            let id = try XCTUnwrap(book.waiting.first)
            XCTAssertTrue(book.choose(id, center: CGPoint(x: 20, y: 20), slot: slot))
        }
        return try XCTUnwrap(book.score)
    }

    func testEasyPairPaysOnSecondEasyClearWithOrWithoutInvitations() throws {
        for invitationsFirst in [false, true] {
            var book = Scrapbook()
            let title = book.taskTitle
            let star = Sheet.star.rawValue
            if invitationsFirst {
                let result = try finish(Sheet.invitations.rawValue, in: &book)
                XCTAssertEqual(result.reward, 0)
                XCTAssertEqual(book.taskProgress, 0)
                XCTAssertTrue(book.pendingPacks?.isEmpty == true)
            }
            XCTAssertEqual(try finish(Sheet.treats.rawValue, in: &book).reward, 0)
            XCTAssertEqual(book.taskProgress, 1)
            XCTAssertEqual(book.unlockCondition(star), "Complete 1 more task to unlock!")
            XCTAssertEqual(book.unlockCondition(Sheet.berry.rawValue), "Complete 2 more tasks to unlock!")
            let paid = try finish(Sheet.pearl.rawValue, in: &book)
            XCTAssertEqual(paid.task?.title, title)
            XCTAssertEqual(paid.task?.before, 1)
            XCTAssertEqual(paid.task?.after, 2)
            XCTAssertEqual(paid.task?.packs, [star, Scrapbook.shellPage])
            XCTAssertEqual(paid.discovery, 120)
            XCTAssertEqual(paid.reward, 264)
            XCTAssertEqual(paid.total, 1584)
            XCTAssertNil(book.unlockCondition(star))
            XCTAssertEqual(book.unlockCondition(Sheet.berry.rawValue), "Complete 1 more task to unlock!")
            XCTAssertEqual(book.taskProgress, 2)
            XCTAssertEqual(book.taskGoal, 4)
            _ = try finish(star, in: &book)
            let remix = try finish(Scrapbook.shellPage, in: &book)
            XCTAssertTrue(remix.task?.completed == true)
            XCTAssertEqual(remix.task?.packs, [Sheet.berry.rawValue, Sheet.ballroom.rawValue])
            let saved = try JSONDecoder().decode(Scrapbook.self, from: JSONEncoder().encode(book))
            XCTAssertEqual(saved.scores?[Sheet.pearl.rawValue], paid)
            XCTAssertEqual(saved.score, remix)
            book.resetCurrent()
            XCTAssertEqual(try finish(Scrapbook.shellPage, in: &book).reward, 0)
        }
    }

    func testEveryOrderCanFinishAndLockCountsTrackCompletedTasks() {
        var seen = Set<Set<Int>>()
        func visit(_ book: Scrapbook, completedTasks: Int) {
            guard seen.insert(book.ribbons).inserted else { return }
            if book.ribbons.count == Scrapbook.ladder.count {
                XCTAssertEqual(book.taskProgress, book.taskGoal)
                XCTAssertTrue(book.unfinished.isEmpty)
                return
            }
            XCTAssertTrue(book.unfinished.contains(where: book.taskIncludes))
            for page in book.unfinished {
                var next = book
                next.ribbons.insert(page)
                let result = next.taskResult(from: book.ribbons, packs: [])
                let completed = book.taskIncludes(page) && book.taskProgress + 1 == book.taskGoal
                XCTAssertEqual(result.completed, completed)
                let newCount = completedTasks + (completed ? 1 : 0)
                for id in Scrapbook.ladder where !book.available(id) {
                    let count = Scrapbook.required(id) - newCount
                    XCTAssertEqual(next.available(id), count == 0)
                    XCTAssertEqual(next.unlockCondition(id), count == 0 ? nil :
                        "Complete \(count) more task\(count == 1 ? "" : "s") to unlock!")
                }
                visit(next, completedTasks: newCount)
            }
        }
        visit(Scrapbook(), completedTasks: 0)
        XCTAssertTrue(seen.contains(Set(Scrapbook.ladder)))
    }

    func testFinalTaskPaysOnceWithoutAnotherUnlockAndLinksStayFlat() throws {
        var book = Scrapbook()
        for page in Scrapbook.ladder.dropLast() {
            _ = try finish(page, in: &book)
        }
        let fair = Sheet.fair.rawValue
        let final = try finish(fair, in: &book)
        XCTAssertEqual(final.task?.after, 11)
        XCTAssertEqual(final.task?.packs, [])
        XCTAssertEqual(final.reward, 1320)
        let example = SheetScore(stickers: 30, usedHint: false, unlocked: nil, joined: 2, task: final.task)
        XCTAssertEqual(example.base + example.discovery, 3300)
        XCTAssertEqual(example.reward, 660)
        XCTAssertEqual(example.total, 3960 + 50)
        book.resetCurrent()
        XCTAssertEqual(try finish(fair, in: &book).reward, 0)
    }

    func testOldAlbumKeepsWrappedPacksAndScoresWithoutGrantingMoreForStars() throws {
        let old = UserDefaults.standard.data(forKey: Scrapbook.key)
        defer { UserDefaults.standard.set(old, forKey: Scrapbook.key) }
        var book = Scrapbook()
        book.ribbons = [Sheet.invitations.rawValue, Sheet.treats.rawValue]
        book.page = Scrapbook.shellPage
        book.scores = [0: SheetScore(stickers: 8, usedHint: false, unlocked: Sheet.star.rawValue)]
        book.bestScores = [0: 1056]
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(book)) as? [String: Any])
        json.removeValue(forKey: "taskEdition")
        UserDefaults.standard.set(try JSONSerialization.data(withJSONObject: json), forKey: Scrapbook.key)
        book = Scrapbook.restore()
        XCTAssertTrue(book.isShell)
        XCTAssertTrue(book.available(Sheet.star.rawValue))
        XCTAssertEqual(book.scores?[0]?.total, 1056)
        XCTAssertEqual(book.albumScore, 1056)
        let result = try finish(Sheet.pearl.rawValue, in: &book)
        XCTAssertEqual(result.reward, 264)
        XCTAssertEqual(result.task?.packs, [])
        book.save()
        let restored = Scrapbook.restore()
        XCTAssertEqual(restored.stars, 3)
        XCTAssertFalse(restored.available(Sheet.berry.rawValue))
        XCTAssertEqual(restored.score, result)
    }

    func testInheritedHardPairCanPayBeforeTheLastEasyPair() throws {
        var book = Scrapbook()
        book.ribbons = [Sheet.treats.rawValue, Sheet.pearl.rawValue, Sheet.star.rawValue,
                        Sheet.berry.rawValue, Sheet.honey.rawValue]
        book.unsealed = [Sheet.party.rawValue]
        let tour = Sheet.tour.rawValue
        XCTAssertEqual(book.unlockCondition(tour), "Complete 2 more tasks to unlock!")
        let pair = try finish(Sheet.party.rawValue, in: &book)
        XCTAssertEqual(pair.task?.title, "Finish 2 Packs of Hard difficulty.")
        XCTAssertEqual(pair.reward, 704)
        XCTAssertEqual(book.taskProgress, 4)
        XCTAssertEqual(book.taskGoal, 6)
        XCTAssertEqual(book.unlockCondition(tour), "Complete 1 more task to unlock!")
        _ = try finish(Scrapbook.shellPage, in: &book)
        let lastEasy = try finish(Sheet.ballroom.rawValue, in: &book)
        XCTAssertEqual(lastEasy.task?.packs, [tour, Sheet.fair.rawValue])
        XCTAssertTrue(book.available(tour))
    }
}
