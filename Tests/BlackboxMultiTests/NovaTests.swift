import XCTest
import SwiftUI
@testable import BlackboxMulti

final class NovaTests: XCTestCase {
    // Each sample is one pose per player. A slash separates the phones.
    let traces: [String:[String]] = [
        "kite": ["l.9", "l.8r.6", "l-.4"],
        "keyhole": ["x1", "x1"],
        "paper-plane": ["x1", "x1", "x1"],
        "negative": ["x1", "s1"],
        "spectrum": ["x1"],
        "afterimage": ["x1"],
        "rudder": ["y0", "y1.5", "y-1.5"],
        "return-path": ["y0", "y2.9", "l.9", "y.1"],
        "sunprint": ["0", "y-.8s1"],
        "hourglass": ["l-.8", "l.9"],
        "firefly": ["p1", "p0", "p1", "p0"],
        "exposure": ["r0", "s1"],
        "fold": ["x1", "x1", "x1"],
        "lantern": ["m-24", "p1m-55", "p0m-55"],
        "umbra": ["p1", "p0", "p1", "p0"],
        "breath": ["m-60", "m-30", "m-62"],
        "ventriloquist": ["v0m-56", "v0m-18", "v.25m-53"],
        "thunderhead": ["a.4m-60", "a0m-20", "a0m-60"],
        "ratchet": ["v0", "v.125", "v.0625", "v.25"],
        "seesaw-key": ["x1", "x1"],
        "silhouette": ["x1", "x1"],
        "umbilical": ["d1", "d0", "d1"],
        "snowglobe": ["f1", "a.5", "a0"],
        "pinhole": ["c1", "c1s1", "c0"],
        "drawbridge": ["l1.3/0", "l.7/l.7", "0/l1.3"],
        "scissors": ["r-.6/l.8", "r.6/l-.6", "0/0"],
        "dock": ["r-.6/l1.3", "r.6/l1.3", "f1/f1"],
        "telegraph": ["p1/m-18", "p0/m-55", "m-20/p1"],
        "conductor": ["l1/m-28", "l-.4/m-55", "r.6/m-20"],
        "flashbulb": ["s1/p1", "p1/s1"],
        "transducer": ["v.125/b.14", "v.375/b.39"],
        "parallax": ["p1/p0", "p0/p1", "a.4/a.4"],
        "darkroom": ["m-60/p1", "s1/p0", "m-23/p1"],
        "capacitor": ["d1/c1", "d0/c1", "d0/c0a.5"],
        "earthquake": ["a.4/a0", "a0/a0", "a0/a.4", "a0/a0"],
        "umbrellas": ["0/0", "p1/f1", "f1/p1", "0/0"]
    ]

    private func sample(_ code: Substring) -> TelemetryPacket {
        var t = TelemetryPacket()
        var rest = code
        while let key = rest.first {
            rest = rest.dropFirst()
            let digits = rest.prefix { !$0.isLetter }
            rest = rest.dropFirst(digits.count)
            let n = Double(digits) ?? 0
            switch key {
            case "x": t.localGesture = true
            case "l": t.pitch = n
            case "r": t.roll = n
            case "y": t.yaw = n
            case "a": t.userAccelerationMagnitude = n
            case "f": t.gravityZ = n
            case "m": t.micDecibels = Float(n)
            case "p": t.isProximityCovered = n == 1
            case "c": t.isLowPowerMode = n == 1
            case "d": t.isCharging = n == 1
            case "s": t.didTakeScreenshot = n == 1
            case "b": t.screenBrightness = Float(n)
            case "v": t.outputVolume = Float(n)
            case "0": break
            default: XCTFail("Unknown signal")
            }
        }
        return t
    }

    func testDistinctArtworkAndRules() throws {
        var shapes = Set<Int>()
        var rules = Set<String>()
        for puzzle in NovaPuzzle.all {
            let path = try XCTUnwrap(NovaMark.path(puzzle.id, center: .zero, radius: 12))
            XCTAssertFalse(path.isEmpty)
            XCTAssertTrue(shapes.insert(puzzle.shape).inserted)
            let signature = puzzle.beats.map { beat in
                beat.gates.map { gate in
                    "\(gate.partner)-\(gate.signal.rawValue)"
                }.joined(separator: "+")
            }.joined(separator: "/")
            XCTAssertTrue(rules.insert(signature).inserted, puzzle.id)
        }
    }

    func testSandPausesAndReverses() throws {
        let sand = try XCTUnwrap(NovaPuzzle.all.first { $0.id == "hourglass" })
        var state = PuzzleSessionState()
        state.stage = 1
        for pitch in [0.9, 0.9, 0.0] {
            _ = sand.step(alpha: .init(pitch: pitch), beta: .init(), uwb: .empty, deltaTime: 0.1, state: &state)
        }
        XCTAssertEqual(state.stageElapsed, 0.2, accuracy: 0.001)
        _ = sand.step(alpha: .init(pitch: -0.8), beta: .init(), uwb: .empty, deltaTime: 0.1, state: &state)
        XCTAssertEqual(state.stageElapsed, 0.06, accuracy: 0.001)
    }

    func testFireflyNeedsAFreshCatch() throws {
        let fly = try XCTUnwrap(NovaPuzzle.all.first { $0.id == "firefly" })
        var state = PuzzleSessionState()
        state.stage = 2
        for _ in 0..<16 {
            _ = fly.step(alpha: .init(isProximityCovered: true), beta: .init(), uwb: .empty, deltaTime: 0.1, state: &state)
        }
        XCTAssertEqual(state.stage, 2)
        _ = fly.step(alpha: .init(), beta: .init(), uwb: .empty, deltaTime: 0.1, state: &state)
        _ = fly.step(alpha: .init(isProximityCovered: true), beta: .init(), uwb: .empty, deltaTime: 0.1, state: &state)
        XCTAssertEqual(state.stage, 3)
    }

    func testEarlyScreenshotDoesNotCarryOver() throws {
        let exposure = try XCTUnwrap(NovaPuzzle.all.first { $0.id == "exposure" })
        var state = PuzzleSessionState()
        for i in 0..<16 {
            _ = exposure.step(alpha: TelemetryPacket(didTakeScreenshot: i >= 5), beta: .init(), uwb: .empty, deltaTime: 0.1, state: &state)
        }
        XCTAssertFalse(state.flagB)
        _ = exposure.step(alpha: .init(), beta: .init(), uwb: .empty, deltaTime: 0.1, state: &state)
        _ = exposure.step(alpha: TelemetryPacket(didTakeScreenshot: true), beta: .init(), uwb: .empty, deltaTime: 0.1, state: &state)
        XCTAssertTrue(state.flagB)
    }

    func testAllNovaPathsAtDeviceCadence() throws {
        XCTAssertEqual(Set(NovaPuzzle.all.map(\.id)), Set(traces.keys))
        for puzzle in NovaPuzzle.all {
            let steps = try XCTUnwrap(traces[puzzle.id])
            var state = PuzzleSessionState()
            XCTAssertEqual(steps.count, puzzle.stageCount)
            for (index, step) in steps.enumerated() {
                let pair = step.split(separator: "/")
                let a = sample(pair[0])
                let b = pair.count == 2 ? sample(pair[1]) : a
                if puzzle.id == "firefly" && index == 2 {
                    while state.totalElapsed < 1.55 {
                        _ = puzzle.step(alpha: .init(), beta: .init(), uwb: .empty, deltaTime: 1.0/15, state: &state)
                    }
                }
                if puzzle.id == "exposure" && index == 1 {
                    while state.totalElapsed < 1.1 {
                        _ = puzzle.step(alpha: .init(), beta: .init(), uwb: .empty, deltaTime: 1.0/15, state: &state)
                    }
                }
                if puzzle.id == "umbra" && index == 2 {
                    while state.totalElapsed < 1.8 {
                        _ = puzzle.step(alpha: .init(), beta: .init(), uwb: .empty, deltaTime: 1.0/15, state: &state)
                    }
                }
                for _ in 0..<90 {
                    _ = puzzle.step(alpha: a, beta: b, uwb: .empty, deltaTime: 1.0/15, state: &state)
                    if state.stage > index || state.flagB { break }
                }
                XCTAssertTrue(state.stage > index || state.flagB, "\(puzzle.id) stage \(index)")
            }
            XCTAssertTrue(state.flagB, puzzle.id)
        }
    }

    func testNoIdleWinsAndNoSoloSolutionsForSharedLevels() {
        for puzzle in NovaPuzzle.all {
            var state = PuzzleSessionState()
            for _ in 0..<120 {
                let evaluation = puzzle.step(alpha: .init(), beta: .init(), uwb: .empty, deltaTime: 0.1, state: &state)
                XCTAssertFalse(evaluation.isConditionMet, puzzle.id)
            }
            if puzzle.mode == .coop {
                XCTAssertFalse(puzzle.requiredCapabilities(for: .alpha).isEmpty)
                XCTAssertFalse(puzzle.requiredCapabilities(for: .beta).isEmpty)
            }
        }
    }

    func testCombinedProgressKeepsBothSetsOfTrios() {
        for duo in [false, true] {
            let sky = Orbit.layout(duo)
            let ids = sky.levels.map(\.id)
            XCTAssertEqual(ids.count, duo ? 42 : 69)
            let nova = sky.levels.filter { p in NovaPuzzle.all.contains { $0.id == p.id } }.map(\.id)
            XCTAssertEqual(nova.count, duo ? 12 : 24)
            XCTAssertEqual(Array(ids[duo ? 6..<9 : 0..<3]), Array(nova.prefix(3)))
            XCTAssertEqual(Array(ids[duo ? 9..<12 : 12..<15]), Array(nova[3..<6]))
            let won = Set(ids.prefix(3) + ids[duo ? 6..<9 : 9..<12])
            let path = OrbitProgress(ids: ids, solvedIDs: won)
            XCTAssertEqual(path.count, 6)
            XCTAssertEqual(path.crowns, duo ? [0, 2] : [0, 3])
            XCTAssertEqual(path.open, duo ? 7 : 8)
        }
    }

    @MainActor
    func testUpgradePreservesOpenGroupsAcrossRestartsAndReset() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let saved = ["kite", "keyhole", "paper-plane", "twins"]
        defaults.set(saved, forKey: PuzzleEngine.solvedIDsKey)
        for _ in 0..<2 {
            let game = PuzzleEngine(userDefaults: defaults, startHardwareLoop: false)
            XCTAssertEqual(game.solvedIDs, Set(saved))
            XCTAssertEqual(game.unlockedFloor(duo: false), 9)
            XCTAssertEqual(game.unlockedFloor(duo: true), 5)
        }
        PuzzleEngine(userDefaults: defaults, startHardwareLoop: false).resetSolvedProgress()
        let reset = PuzzleEngine(userDefaults: defaults, startHardwareLoop: false)
        XCTAssertEqual(reset.unlockedFloor(duo: false), 4)
        XCTAssertEqual(reset.unlockedFloor(duo: true), 4)
        XCTAssertTrue(reset.solvedIDs.isEmpty)
    }
}

extension NovaTests {
    func testHandRules() {
        var game = HandGame(code:[0,3,1])
        func stroke(_ id: String, _ stage: Int, _ x: Double, _ y: Double, _ u: Double, _ v: Double) -> Bool {
            game.finish(id,stage:stage,from:CGPoint(x:x,y:y),to:CGPoint(x:u,y:v))
        }
        XCTAssertEqual(NovaPuzzle.all.filter(\.handsOn).count, 8)
        XCTAssertFalse(stroke("keyhole",1,0,-80,80,0))
        game.move("keyhole",CGPoint(x:57,y:-57))
        XCTAssertTrue(stroke("keyhole",1,0,-80,80,0))
        XCTAssertFalse(stroke("paper-plane",0,-95,0,100,64))
        XCTAssertTrue(stroke("paper-plane",0,-95,0,100,-64))
        XCTAssertFalse(stroke("negative",0,0,0,0,0))
        for i in 0..<48 { game.move("negative",HandGame.tile(i)) }
        XCTAssertTrue(stroke("negative",0,0,0,0,0))
        XCTAssertTrue(stroke("spectrum",0,0,-104,0,-104))
        XCTAssertFalse(stroke("afterimage",0,56,56,56,56))
        XCTAssertEqual(game.replay,1)
        for i in [0,3,1] {
            let p = HandGame.window(i)
            XCTAssertEqual(game.finish("afterimage",stage:0,from:p,to:p),i==1)
        }
        XCTAssertTrue(stroke("fold",0,90,0,-90,0))
        XCTAssertTrue(stroke("fold",1,0,90,0,-90))
        XCTAssertTrue(stroke("fold",2,0,0,0,0))
        XCTAssertFalse(stroke("seesaw-key",1,114,13,80,0))
        XCTAssertTrue(stroke("seesaw-key",1,114,13,40,0))
        XCTAssertTrue(stroke("silhouette",0,0,74,0,74))
        XCTAssertTrue(stroke("silhouette",1,-97,74,-97,74))
    }

    @MainActor
    func testTouchOnlyAdvancesCurrentStageOnce() {
        let game = PuzzleEngine(startHardwareLoop:false)
        game.enterPuzzle("negative")
        game.submitTouch(id:"negative",stage:0)
        game.tick(deltaTime:1.0/15)
        XCTAssertEqual(game.sessionState.stage,1)
        game.submitTouch(id:"negative",stage:0)
        game.tick(deltaTime:1.0/15)
        XCTAssertEqual(game.sessionState.stage,1)
        game.submitTouch(id:"negative",stage:1)
        game.exitPuzzle()
        game.enterPuzzle("negative")
        game.tick(deltaTime:1.0/15)
        XCTAssertEqual(game.sessionState.stage,0)
    }
}
