import XCTest
import SwiftUI
@testable import BlackboxMulti

final class MetaTests: XCTestCase {
    func testCometIsRoundSpecific() {
        var run = MetaRun(round: UUID())
        run.receive(MetaRun(round:UUID()).token)
        XCTAssertEqual(run.result,.wrong)
        run.receive(run.token)
        XCTAssertEqual(run.result,.complete)
    }
    func testReflectionOrder() {
        var run = MetaRun(round: UUID())
        let digits = run.code
        XCTAssertEqual(Set(digits),Set(MetaRun.keys))
        run.press(digits[0])
        run.press(digits[2])
        XCTAssertEqual(run.entered,0)
        for digit in digits { run.press(digit) }
        XCTAssertEqual(run.result,.complete)
    }
    @MainActor
    func testDormancyRequiresRealBackgroundAndResets() throws {
        let name = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName:name))
        defer { defaults.removePersistentDomain(forName:name) }
        let engine = PuzzleEngine(userDefaults:defaults,startHardwareLoop:false)
        engine.enterPuzzle("dormancy")
        engine.metaPhase(.inactive,now:0)
        engine.metaPhase(.active,now:6)
        XCTAssertEqual(engine.metaRun.result,.waiting)
        for elapsed in [2.0,11,6] {
            engine.metaPhase(.background,now:20)
            engine.metaPhase(.active,now:20+elapsed)
            XCTAssertEqual(engine.metaRun.result,elapsed == 2 ? .early : (elapsed == 11 ? .late : .complete))
            for _ in 0..<4 { engine.tick(deltaTime:0.06) }
            XCTAssertEqual(engine.isSolved,elapsed == 6)
        }
        XCTAssertTrue(engine.solvedIDs.contains("dormancy"))
        engine.exitPuzzle()
        engine.enterPuzzle("dormancy")
        XCTAssertEqual(engine.metaRun.result,.waiting)
    }

    func testOldUnlockFrontierSurvives() {
        let path = OrbitProgress(ids:Orbit.soloOrder,solvedIDs:[],minimumOpen:9)
        XCTAssertEqual(path.open,10)
        XCTAssertEqual(Array(Orbit.soloOrder[3..<6]),MetaPuzzle.allCases.map(\.id))
    }
}
