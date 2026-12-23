import XCTest
import SwiftUI
@testable import BlackboxMulti

final class NovaTests: XCTestCase {
    // Each sample is one pose per player. A slash separates the phones.
    let traces: [String:[String]] = [
        "kite": ["l.9", "l.8r.6", "l-.4"],
        "keyhole": ["r-.5", "r.5", "l1.4"],
        "paper-plane": ["r-.6l.6", "r0", "r.6l-.5"],
        "negative": ["b.2", "b.8", "b.21"],
        "spectrum": ["b.25v.25", "b.75v.25"],
        "afterimage": ["b.8l1.3", "b.2", "b.8"],
        "rudder": ["y0", "y1.5", "y-1.5"],
        "return-path": ["y0", "y2.9", "l.9", "y.1"],
        "sunprint": ["b.7", "y-.8s1"],
        "hourglass": ["l-.8", "l.9"],
        "firefly": ["p1", "p0", "p1", "p0"],
        "exposure": ["r0", "s1"],
        "fold": ["b.2", "f1", "b.8"],
        "lantern": ["c1b.7", "c1b.15", "c0b.2"],
        "umbra": ["b.2p1", "b.8p0", "b.8p1"],
        "breath": ["m-60", "m-30", "m-62"],
        "ventriloquist": ["v0m-56", "v0m-18", "v.25m-53"],
        "thunderhead": ["l1m-55", "l-.4m-20", "m-55"],
        "ratchet": ["v0", "v.125", "v.0625", "v.25"],
        "seesaw-key": ["r-.6v0", "r.6v.3", "r0v.12"],
        "silhouette": ["b.75v.25", "b.35v.35", "b.35v0"],
        "umbilical": ["d1b.2", "d1b.8", "d0b.7"],
        "snowglobe": ["f1", "a.5", "a0"],
        "pinhole": ["c1b.2", "c1s1b.2", "b.7"],
        "drawbridge": ["l1.3/0", "l.7/l.7", "0/l1.3"],
        "scissors": ["r-.6/l.8", "r.6/l-.6", "0/0"],
        "dock": ["r-.6/l1.3", "r.6/l1.3", "f1/f1"],
        "telegraph": ["p1/m-18", "p0/m-55", "m-20/p1"],
        "conductor": ["l1/m-28", "l-.4/m-55", "r.6/m-20"],
        "flashbulb": ["s1/p1", "p1/s1"],
        "transducer": ["v.125/b.14", "v.375/b.39"],
        "parallax": ["b.8/l1b.2", "b.2/l1b.8", "l1b.2/b.8"],
        "darkroom": ["b.2/b.2", "s1/b.8", "b.2/b.2"],
        "capacitor": ["d1/c1", "d0/c1", "d0/b.8"],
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
            XCTAssertEqual(ids.count, duo ? 42 : 60)
            let nova = sky.levels.filter { $0 is NovaPuzzle }.map(\.id)
            XCTAssertEqual(nova.count, duo ? 12 : 24)
            XCTAssertEqual(Array(ids[6..<12]), Array(nova.prefix(6)))
            let won = Set(ids.prefix(3) + nova.prefix(3))
            let path = OrbitProgress(ids: ids, solvedIDs: won)
            XCTAssertEqual(path.count, 6)
            XCTAssertEqual(path.crowns, [0, 2])
            XCTAssertEqual(path.open, 7)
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
