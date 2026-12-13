import XCTest
@testable import Glimmie

final class PlayFocusTests: XCTestCase {
    func testEveryChoiceRemainsReachableAndWraps() {
        for count in 0...100 {
            for limit in 1...3 {
                let pages = ChoicePage.pages(count, limit: limit)
                let groups = (0..<pages).map { ChoicePage.indices(count, page: $0, limit: limit) }
                XCTAssertEqual(groups.flatMap { $0 }, Array(0..<count))
                XCTAssertTrue(groups.allSatisfy { $0.count <= limit })
                XCTAssertEqual(ChoicePage.indices(count, page: pages, limit: limit), groups[0])
            }
        }
    }

    @MainActor
    func testTreatmentStaysFirstWhileBrowsingAllTools() {
        for step in VetAilment.allCases.flatMap({ $0.steps }) {
            var seen = Set<VetTool>()
            for page in 0..<10 {
                let tools = VetExamView.trayTools(needed: step.tool, page: page)
                XCTAssertEqual(tools.first, step.tool)
                XCTAssertLessThanOrEqual(tools.count, 3)
                XCTAssertEqual(Set(tools).count, tools.count)
                seen.formUnion(tools)
            }
            XCTAssertEqual(seen, Set(VetTool.allCases))
        }
    }
}
