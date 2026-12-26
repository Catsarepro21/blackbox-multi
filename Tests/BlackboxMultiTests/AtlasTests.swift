import XCTest
@testable import BlackboxMulti

final class AtlasTests: XCTestCase {
    func testEveryNewPuzzleHasAReachableSolutionAndRejectsIdlePhones() {
        typealias Sample = TelemetryPacket
        let idle = Sample()
        let fixtures: [String: (Sample, Sample)] = [
            "incline": (Sample(pitch: 0.8), idle),
            "port": (Sample(roll: -0.7), idle),
            "blackout": (Sample(screenBrightness: 0.05, outputVolume: 0), idle),
            "sundial": (Sample(screenBrightness: 0.9), idle),
            "eclipse": (Sample(pitch: 1.4, isProximityCovered: true), idle),
            "reserve": (Sample(batteryLevel: 0.25, isLowPowerMode: true, screenBrightness: 0.25), idle),
            "anchor": (Sample(pitch: 1.3, isCharging: true), idle),
            "keystone": (Sample(pitch: 0.5, roll: 0.5), idle),
            "north-star": (Sample(magneticFieldMicroTesla: 140), idle),
            "twins": (Sample(screenBrightness: 0.75), Sample(screenBrightness: 0.77)),
            "see-saw": (Sample(screenBrightness: 0.75), Sample(screenBrightness: 0.25)),
            "mirror": (Sample(roll: 0.7), Sample(roll: -0.7)),
            "bookends": (Sample(pitch: 0.8), Sample(pitch: 0.82)),
            "right-angle": (idle, Sample(pitch: 1.5)),
            "night-watch": (Sample(isProximityCovered: true), Sample(isLowPowerMode: true, screenBrightness: 0.1)),
            "crossfade": (Sample(screenBrightness: 0.1, outputVolume: 0.5), Sample(screenBrightness: 0.9, outputVolume: 0)),
            "relay": (Sample(pitch: 1.4, isCharging: true), Sample(gravityZ: -0.99)),
            "equilibrium": (Sample(pitch: 0.5, roll: -0.5), Sample(pitch: 0.5, roll: 0.5))
        ]
        XCTAssertEqual(Set(fixtures.keys), Set(FieldPuzzle.levels.map(\.id)))
        for level in FieldPuzzle.levels {
            guard let (a, b) = fixtures[level.id] else { continue }
            XCTAssertFalse(level.evaluate(alpha: idle, beta: idle, uwb: .empty).isConditionMet, level.id)
            let result = level.evaluate(alpha: a, beta: b, uwb: .empty)
            XCTAssertTrue(result.isConditionMet, level.id)
            XCTAssertEqual(result.closeness, 1, level.id)
            XCTAssertFalse(level.requiredCapabilities.isEmpty)
            XCTAssertFalse(level.clue.isEmpty)
        }
    }

    @MainActor
    func testReplayStartsFreshAndSoloIgnoresHost() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let engine = PuzzleEngine(userDefaults: defaults, supportsUWB: false, startHardwareLoop: false)
        engine.applySimulatorOverride(enabled: true, alpha: TelemetryPacket(pitch: 0.8))
        engine.enterPuzzle("incline")
        engine.outside.latched = true
        engine.outside.mark = 0.276
        engine.tick(deltaTime: 1.3)
        XCTAssertTrue(engine.isSolved)
        engine.exitPuzzle()
        engine.enterPuzzle("incline")
        engine.applySync(SyncPacket(progress: 1, isSolved: true, solvedIDs: ["mirror"]))
        XCTAssertEqual(engine.activePuzzleID, "incline")
        XCTAssertEqual(engine.progress, 0)
        XCTAssertFalse(engine.isSolved)
        XCTAssertEqual(engine.solvedIDs, ["incline"])
    }

    @MainActor
    func testRoundIsolationAndGuestCredit() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let engine = PuzzleEngine(userDefaults: defaults, supportsUWB: true, startHardwareLoop: false)
        engine.connectionState = .connected
        engine.peerUWB = false
        XCTAssertFalse(engine.canPlay(TetherPuzzle()))
        engine.peerUWB = true
        XCTAssertTrue(engine.canPlay(TetherPuzzle()))
        engine.localRole = .beta
        engine.enterPuzzle("mirror", broadcast: false)
        var packet = SyncPacket(activePuzzleID: "mirror", progress: 0.5, solvedIDs: ["incline"], timestamp: 2)
        packet.roundID = UUID()
        engine.applySync(packet)
        XCTAssertEqual(engine.progress, 0)
        packet.roundID = engine.roundID
        packet.closeness = 0.83
        engine.applySync(packet)
        XCTAssertEqual(engine.closeness, 0.83)
        packet.timestamp = 1
        packet.isSolved = true
        engine.applySync(packet)
        XCTAssertFalse(engine.isSolved)
        packet.timestamp = 3
        packet.progress = 1
        engine.applySync(packet)
        XCTAssertTrue(engine.isSolved)
        XCTAssertEqual(engine.solvedIDs, ["mirror"])
        engine.exitPuzzle(broadcast: false)
        engine.applySync(packet)
        XCTAssertNil(engine.activePuzzleID)
    }

    @MainActor
    func testNoProgressWithoutFreshPartnerData() {
        let engine = PuzzleEngine(supportsUWB: false, startHardwareLoop: false)
        engine.connectionState = .connected
        engine.enterPuzzle("mirror", broadcast: false)
        engine.remoteTelemetry = TelemetryPacket(roll: -0.7)
        engine.progress = 0.8
        engine.tick(deltaTime: 2)
        XCTAssertTrue(engine.waitingForPeer)
        XCTAssertEqual(engine.progress, 0)
        XCTAssertFalse(engine.isSolved)
        engine.exitPuzzle(broadcast: false)
    }
}
