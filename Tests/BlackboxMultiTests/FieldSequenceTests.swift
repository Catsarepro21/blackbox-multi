import XCTest
@testable import BlackboxMulti

final class FieldSequenceTests: XCTestCase {
    typealias T = TelemetryPacket

    private func run(_ id: String, _ steps: [(T,T,Int)]) throws -> PuzzleEvaluation {
        let level = try XCTUnwrap(FieldPuzzle.levels.first { $0.id == id })
        var s = PuzzleSessionState()
        var result = PuzzleEvaluation.unmet
        for (a,b,n) in steps {
            for _ in 0..<n {
                result = level.step(alpha: a, beta: b, uwb: .empty, deltaTime: 0.1, state: &s)
            }
        }
        return result
    }

    func testDialWrapAndPause() throws {
        func dial(_ angle: Double, _ light: Float = 0.7) -> (T,T,Int) {
            (T(yaw: angle, screenBrightness: light), T(), 1)
        }
        let start = [dial(3),dial(-3),dial(-2.6)]
        XCTAssertFalse(try run("sundial", start).isConditionMet)
        XCTAssertTrue(try run("sundial", start + [dial(-2),dial(-1.5)]).isConditionMet)
        XCTAssertFalse(try run("sundial", start + [dial(-2,0.2),dial(-1.5)]).isConditionMet)
        XCTAssertTrue(try run("sundial", [dial(0), dial(-0.65), dial(-1.25), dial(-1.7)]).isConditionMet)
    }

    func testBatteryIsTheTarget() throws {
        let a = T(batteryLevel: 0.71, isLowPowerMode: true, screenBrightness: 0.7)
        var b = a
        b.screenBrightness = 0.25
        XCTAssertTrue(try run("reserve", [(a,T(),1)]).isConditionMet)
        XCTAssertFalse(try run("reserve", [(b,T(),1)]).isConditionMet)
    }

    func testAnchorRequiresPowerThenReleaseAndRest() throws {
        let power = T(isCharging: true)
        let moving = T(userAccelerationMagnitude: 0.5)
        XCTAssertFalse(try run("anchor", [(T(),T(),20)]).isConditionMet)
        XCTAssertFalse(try run("anchor", [(power,T(),9),(moving,T(),6)]).isConditionMet)
        XCTAssertTrue(try run("anchor", [(power,T(),9),(T(),T(),6)]).isConditionMet)
    }

    func testMirrorNeedsBothPlayersAndReversal() throws {
        let left = T(roll: -0.6), right = T(roll: 0.6)
        XCTAssertFalse(try run("mirror", [(right,left,20)]).isConditionMet)
        XCTAssertFalse(try run("mirror", [(right,left,3),(left,left,3),(right,left,3)]).isConditionMet)
        XCTAssertTrue(try run("mirror", [(right,left,3),(left,right,3),(right,left,3)]).isConditionMet)
    }

    func testTwinsNeedsTwoDistinctMatchesInEitherDirection() throws {
        let lo = T(screenBrightness: 0.22), hi = T(screenBrightness: 0.79)
        XCTAssertFalse(try run("twins", [(lo,lo,15)]).isConditionMet)
        XCTAssertFalse(try run("twins", [(hi,hi,8),(hi,lo,6)]).isConditionMet)
        XCTAssertTrue(try run("twins", [(hi,hi,8),(lo,lo,6)]).isConditionMet)
        XCTAssertTrue(try run("twins", [(lo,lo,8),(hi,hi,6)]).isConditionMet)
    }

    func testBookendsAndRightAngle() throws {
        let cover = T(pitch: 0.8, gravityZ: -0.7), shut = T(gravityZ: 1)
        let up = T(pitch: 1.5, gravityZ: 0)
        XCTAssertFalse(try run("bookends", [(cover,cover,5),(shut,cover,5)]).isConditionMet)
        XCTAssertTrue(try run("bookends", [(cover,cover,5),(shut,shut,5)]).isConditionMet)
        XCTAssertFalse(try run("right-angle", [(T(),up,9)]).isConditionMet)
        XCTAssertTrue(try run("right-angle", [(T(),up,5),(up,T(),5)]).isConditionMet)
    }

    @MainActor func testStaleConnectionClearsPartialDwell() {
        let engine = PuzzleEngine(startHardwareLoop: false)
        engine.connectionState = .connected
        engine.enterPuzzle("twins", broadcast: false)
        engine.sessionState.stageElapsed = 0.4
        engine.tick(deltaTime: 0.1)
        XCTAssertTrue(engine.waitingForPeer)
        XCTAssertEqual(engine.sessionState.stageElapsed, 0)
    }
}
