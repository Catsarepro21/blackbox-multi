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
        engine.metaPhase(.background,now:20)
        engine.metaPhase(.background,now:21)
        engine.metaPhase(.active,now:22)
        engine.metaPhase(.active,now:23)
        XCTAssertEqual(engine.metaRun.result,.early)
        XCTAssertEqual(engine.metaRun.growth,0.4,accuracy:0.001)
        engine.tick(deltaTime:0.2)
        XCTAssertFalse(engine.isSolved)
        engine.metaPhase(.background,now:30)
        engine.metaPhase(.active,now:33)
        XCTAssertEqual(engine.metaRun.result,.complete)
        engine.tick(deltaTime:0.2)
        XCTAssertTrue(engine.solvedIDs.contains("dormancy"))
        engine.exitPuzzle()
        engine.enterPuzzle("dormancy")
        XCTAssertEqual(engine.metaRun.result,.waiting)
    }

    func testLongAbsenceStillBlooms() {
        var plant = MetaRun(round:UUID())
        plant.phase(.background,at:0)
        plant.phase(.active,at:125)
        XCTAssertEqual(plant.result,.complete)
        XCTAssertEqual(plant.growth,1)
    }

    func testOldUnlockFrontierSurvives() {
        let path = OrbitProgress(ids:Orbit.soloOrder,solvedIDs:[],minimumOpen:9)
        XCTAssertEqual(path.open,10)
        XCTAssertTrue(Set(MetaPuzzle.allCases.map(\.id)).isSubset(of: Set(Orbit.soloOrder)))
    }
}
