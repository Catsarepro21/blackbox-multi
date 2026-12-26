import XCTest
@testable import BlackboxMulti

final class OrbitProgressTests: XCTestCase {
    let ids = (0..<36).map { "star-\($0)" }

    func testUnlocksAndCrownsFromUniqueSolves() {
        let initial = OrbitProgress(ids: ids, solvedIDs: [])
        XCTAssertEqual(initial.open, 4)
        XCTAssertFalse(initial.allows(ids[12], cluster: 4))
        let first = OrbitProgress(ids: ids, solvedIDs: [ids[0], ids[0], "other-mode"])
        XCTAssertEqual(first.open, 5)
        XCTAssertEqual(first.count, 1)
        XCTAssertEqual(first.next, 12)
        XCTAssertTrue(first.crowns.isEmpty)
        let third = OrbitProgress(ids: ids, solvedIDs: Set(ids.prefix(3)))
        XCTAssertEqual(third.open, 6)
        XCTAssertEqual(third.crowns, [0])
    }

    func testEarlierSaveCanReplayDistantPuzzle() {
        let journey = OrbitProgress(ids: ids, solvedIDs: [ids[35]])
        XCTAssertTrue(journey.allows(ids[35], cluster: 11))
        XCTAssertFalse(journey.allows(ids[34], cluster: 11))
        let reset = OrbitProgress(ids: ids, solvedIDs: [])
        XCTAssertFalse(reset.allows(ids[35], cluster: 11))
    }

    func testUnavailableClustersNeverBlockThePath() {
        let missing = Set(ids.prefix(13))
        let journey = OrbitProgress(ids: ids, solvedIDs: [], unavailable: missing)
        XCTAssertEqual(journey.open, 5)
        XCTAssertEqual(journey.next, 13)
        XCTAssertTrue(journey.crowns.isEmpty)
    }

    func testEachPathCanReachTheEnd() throws {
        for order in [Orbit.soloOrder, Orbit.duoOrder] {
            var won = Set<String>()
            for _ in order {
                let path = OrbitProgress(ids: order, solvedIDs: won)
                let next = try XCTUnwrap(path.next)
                XCTAssertTrue(path.allows(order[next], cluster: next / 3))
                XCTAssertTrue(won.insert(order[next]).inserted)
            }
            let done = OrbitProgress(ids: order, solvedIDs: won)
            XCTAssertNil(done.next)
            XCTAssertEqual(done.crowns.count, done.total)
            XCTAssertEqual(done.open, done.total)
        }
    }
}
