import XCTest
@testable import BlackboxMulti

final class DiscoverySceneTests: XCTestCase {
    @MainActor func testWelcomeEndsAtMapAndAwardsOnce() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName:suite))
        defer { defaults.removePersistentDomain(forName:suite) }
        let engine = PuzzleEngine(userDefaults:defaults,startHardwareLoop:false)
        engine.leaveWelcome(.reverseTilt,skipped:true)
        XCTAssertTrue(engine.solvedIDs.isEmpty)
        XCTAssertNil(engine.activePuzzleID)
        for _ in 0..<2 {
            engine.resetOnboarding()
            engine.leaveWelcome(.pinchToSky)
            XCTAssertTrue(engine.welcomeStar)
            XCTAssertNil(engine.activePuzzleID)
            XCTAssertEqual(engine.solveStreak,1)
        }
        let player = PuzzleEngine(userDefaults:defaults,startHardwareLoop:false)
        XCTAssertTrue(player.isOnboarded)
        XCTAssertEqual(player.solvedIDs,["keyhole"])
    }

    func testHiddenInputs() {
        XCTAssertFalse(SkyRules.room("   a"))
        XCTAssertFalse(SkyRules.room("  "))
        XCTAssertTrue(SkyRules.room("   "))
        XCTAssertFalse(SkyRules.match(2,shape:2,seen:false))
        XCTAssertFalse(SkyRules.match(1,shape:2,seen:true))
        XCTAssertTrue(SkyRules.match(2,shape:2,seen:true))
        for i in 0...3 { XCTAssertTrue((0...2).contains(SkyRules.reverseIndex(i))) }
        XCTAssertFalse(SkyRules.aligned(-1.65))
        XCTAssertTrue(SkyRules.aligned(2 * .pi - 0.09))
    }

    func testOnlyDistinctEdgesCountInBothDirections() {
        var trail = ThreadTrail()
        for i in [0,1,0,1] { trail.visit(i) }
        XCTAssertEqual(trail.drawn.count,1)
        let route = [0,1,2,3,4,0,2,4,1]
        for path in [route,Array(route.reversed())] {
            trail = ThreadTrail()
            for i in path.dropLast() { trail.visit(i) }
            XCTAssertFalse(trail.complete)
            trail.visit(path.last!)
            XCTAssertTrue(trail.complete)
        }
    }

    func testHuntRequiresReleaseInRange() {
        var h = Hunt(target:CGPoint(x:70,y:-60))
        h.sweep(h.target)
        XCTAssertTrue(h.found)
        h.sweep(.zero)
        XCTAssertEqual(h.best,5)
        XCTAssertFalse(h.lift())
        XCTAssertEqual(h.best,0)
        h.sweep(h.target)
        XCTAssertTrue(h.lift())
    }

    @MainActor func testAllDiscoveriesUseStandardSaveAndExit() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName:suite))
        defer { defaults.removePersistentDomain(forName:suite) }
        let engine = PuzzleEngine(userDefaults:defaults,startHardwareLoop:false)
        for puzzle in OutsidePuzzle.discoveries {
            engine.enterPuzzle(puzzle.id)
            engine.tick(deltaTime:0.1)
            XCTAssertFalse(engine.isSolved)
            engine.outside.done = true
            engine.tick(deltaTime:0.1)
            XCTAssertTrue(engine.isSolved)
            engine.exitPuzzle()
        }
        XCTAssertEqual(engine.solvedIDs.count,6)
    }
}
