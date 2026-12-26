import XCTest
@testable import BlackboxMulti

final class KineticPuzzleTests: XCTestCase {
    private typealias Frame = (alpha: TelemetryPacket, beta: TelemetryPacket, uwb: UWBState, dt: TimeInterval, repeats: Int)

    @MainActor
    private func makeIsolatedEngine(supportsUWB: Bool = true) throws -> (PuzzleEngine, String) {
        let suite = "com.blackboxmulti.tests.kinetic.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        let engine = PuzzleEngine(userDefaults: defaults, supportsUWB: supportsUWB, startHardwareLoop: false)
        return (engine, suite)
    }

    @MainActor
    private func verifySolve(id: String, frames: [Frame], file: StaticString = #filePath, line: UInt = #line) throws {
        let (engine, suite) = try makeIsolatedEngine(supportsUWB: true)
        defer { UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite) }

        let puzzle = try XCTUnwrap(PuzzleRegistry.puzzle(for: id), "Missing puzzle \(id)", file: file, line: line)
        // Preserve the old motion traces as unit tests for the original mechanics.
        // Replacement campaign rules have separate positive and negative fixtures.
        if puzzle is OutsidePuzzle {
            let original = try XCTUnwrap(PuzzleRegistry.originals.first { $0.id == id })
            var state = PuzzleSessionState(stageCount:original.stageCount)
            var reached = false
            for frame in frames {
                for _ in 0..<frame.repeats where !reached {
                    reached = original.step(alpha:frame.alpha,beta:frame.beta,uwb:frame.uwb,deltaTime:frame.dt,state:&state).isConditionMet
                }
            }
            XCTAssertTrue(reached,id,file:file,line:line)
            return
        }
        XCTAssertFalse(puzzle.requiredCapabilities.isEmpty, "Empty capabilities for \(id)", file: file, line: line)
        XCTAssertFalse(puzzle.clue.isEmpty, "Empty clue for \(id)", file: file, line: line)
        XCTAssertFalse(puzzle.glyph.isEmpty, "Empty glyph for \(id)", file: file, line: line)

        // Verify idle phone never solves the puzzle
        engine.applySimulatorOverride(enabled: true, alpha: TelemetryPacket(), beta: TelemetryPacket(), uwb: .empty)
        engine.enterPuzzle(id, broadcast: false)
        for _ in 0..<10 {
            engine.tick(deltaTime: 0.1)
        }
        XCTAssertFalse(engine.isSolved, "Idle phone should not solve \(id)", file: file, line: line)
        engine.exitPuzzle(broadcast: false)

        // Drive scripted multi-stage sequence
        engine.applySimulatorOverride(enabled: true, alpha: TelemetryPacket(), beta: TelemetryPacket(), uwb: .empty)
        engine.enterPuzzle(id, broadcast: false)
        for frame in frames {
            engine.applySimulatorOverride(enabled: true, alpha: frame.alpha, beta: frame.beta, uwb: frame.uwb)
            for _ in 0..<frame.repeats {
                if engine.isSolved { break }
                engine.tick(deltaTime: frame.dt)
            }
        }
        XCTAssertTrue(engine.isSolved, "Expected \(id) to solve (stage=\(engine.sessionState.stage)/\(puzzle.stageCount), progress=\(engine.progress))", file: file, line: line)
        XCTAssertTrue(engine.solvedIDs.contains(id), "Solved ID not persisted for \(id)", file: file, line: line)
        engine.exitPuzzle(broadcast: false)
    }

    // MARK: - All 18 Kinetic Solo Puzzles

    @MainActor
    func testAll18KineticSoloTraces() throws {
        let idle = TelemetryPacket()
        let sequences: [String: [Frame]] = [
            "pendulum": [
                (TelemetryPacket(roll: -0.9), idle, .empty, 0.1, 2),
                (TelemetryPacket(roll: 0.9), idle, .empty, 0.1, 2),
                (TelemetryPacket(roll: -0.9), idle, .empty, 0.1, 2),
                (TelemetryPacket(roll: 0.9), idle, .empty, 0.1, 6)
            ],
            "compass-rose": [
                (TelemetryPacket(yaw: 0.0), idle, .empty, 0.1, 1),
                (TelemetryPacket(yaw: .pi * 0.5), idle, .empty, 0.1, 2),
                (TelemetryPacket(yaw: .pi), idle, .empty, 0.1, 2),
                (TelemetryPacket(yaw: -.pi * 0.5), idle, .empty, 0.1, 2),
                (TelemetryPacket(yaw: 0.0), idle, .empty, 0.1, 6)
            ],
            "heartbeat": [
                (TelemetryPacket(isProximityCovered: true), idle, .empty, 0.1, 1),
                (idle, idle, .empty, 0.1, 4),
                (TelemetryPacket(isProximityCovered: true), idle, .empty, 0.1, 1),
                (idle, idle, .empty, 0.1, 4),
                (TelemetryPacket(isProximityCovered: true), idle, .empty, 0.1, 6)
            ],
            "staircase": [
                (TelemetryPacket(relativeAltitudeMeters: 0.0), idle, .empty, 0.1, 1),
                (TelemetryPacket(relativeAltitudeMeters: 0.40), idle, .empty, 0.1, 2),
                (TelemetryPacket(relativeAltitudeMeters: 0.75), idle, .empty, 0.1, 2),
                (TelemetryPacket(relativeAltitudeMeters: 1.15), idle, .empty, 0.1, 6)
            ],
            "whisper-shout": [
                (TelemetryPacket(micDecibels: -55), idle, .empty, 0.1, 9),
                (TelemetryPacket(micDecibels: -10), idle, .empty, 0.1, 5)
            ],
            "morse-dash": [
                (TelemetryPacket(isProximityCovered: true), idle, .empty, 0.1, 2),  // 0.2s dot
                (idle, idle, .empty, 0.1, 2),
                (TelemetryPacket(isProximityCovered: true), idle, .empty, 0.1, 7),  // 0.7s dash
                (idle, idle, .empty, 0.1, 2),
                (TelemetryPacket(isProximityCovered: true), idle, .empty, 0.1, 2),  // 0.2s dot
                (idle, idle, .empty, 0.1, 6)
            ],
            "coin-flip": [
                (TelemetryPacket(gravityZ: -1.0), idle, .empty, 0.1, 1),
                (TelemetryPacket(gravityZ: 1.0), idle, .empty, 0.1, 5),
                (TelemetryPacket(gravityZ: -1.0), idle, .empty, 0.1, 6)
            ],
            "shutter": [
                (TelemetryPacket(pitch: 1.3), idle, .empty, 0.1, 2),
                (TelemetryPacket(pitch: 1.3, didTakeScreenshot: true), idle, .empty, 0.1, 6)
            ],
            "dimmer-sweep": [
                (TelemetryPacket(screenBrightness: 0.08), idle, .empty, 0.1, 2),
                (TelemetryPacket(screenBrightness: 0.92), idle, .empty, 0.1, 2),
                (TelemetryPacket(screenBrightness: 0.50), idle, .empty, 0.1, 6)
            ],
            "volume-ladder": [
                (TelemetryPacket(outputVolume: 0.05), idle, .empty, 0.1, 2),
                (TelemetryPacket(outputVolume: 0.50), idle, .empty, 0.1, 2),
                (TelemetryPacket(outputVolume: 0.92), idle, .empty, 0.1, 6)
            ],
            "kinetic-jolt": [
                (TelemetryPacket(userAccelerationMagnitude: 1.4), idle, .empty, 0.1, 2),
                (TelemetryPacket(userAccelerationMagnitude: 0.01), idle, .empty, 0.1, 12)
            ],
            "metronome": [
                (TelemetryPacket(roll: -0.7), idle, .empty, 0.3, 4), // beat 0 (0..1.2s) left
                (TelemetryPacket(roll: 0.7), idle, .empty, 0.3, 4),  // beat 1 (1.2..2.4s) right
                (TelemetryPacket(roll: -0.7), idle, .empty, 0.3, 4), // beat 2 (2.4..3.6s) left
                (TelemetryPacket(roll: 0.7), idle, .empty, 0.3, 5)   // beat 3 (3.6..4.8s) right
            ],
            "power-cycle": [
                (TelemetryPacket(isLowPowerMode: true), idle, .empty, 0.1, 5),
                (TelemetryPacket(isLowPowerMode: false, screenBrightness: 0.4), idle, .empty, 0.1, 2),
                (TelemetryPacket(isLowPowerMode: false, screenBrightness: 0.9), idle, .empty, 0.1, 8)
            ],
            "flux-sweep": [
                (TelemetryPacket(magneticFieldMicroTesla: 150), idle, .empty, 0.1, 6),
                (TelemetryPacket(magneticFieldMicroTesla: 50), idle, .empty, 0.1, 6)
            ],
            "horizon-spin": [
                (TelemetryPacket(roll: .pi * 0.5), idle, .empty, 0.1, 2),
                (TelemetryPacket(roll: .pi), idle, .empty, 0.1, 2),
                (TelemetryPacket(roll: -.pi * 0.5), idle, .empty, 0.1, 2),
                (TelemetryPacket(roll: 0.0), idle, .empty, 0.1, 6)
            ],
            "echo-clap": [
                (TelemetryPacket(micDecibels: -12), idle, .empty, 0.1, 1),
                (TelemetryPacket(micDecibels: -55), idle, .empty, 0.1, 3),
                (TelemetryPacket(micDecibels: -12), idle, .empty, 0.1, 6)
            ],
            "covert-ops": [
                (TelemetryPacket(isProximityCovered: true), idle, .empty, 0.1, 6),
                (TelemetryPacket(userAccelerationMagnitude: 0.02, isProximityCovered: false, screenBrightness: 0.08), idle, .empty, 0.1, 9)
            ],
            "gravity-well": [
                (TelemetryPacket(pitch: 0, roll: 0, userAccelerationMagnitude: 0.01, gravityZ: -1.0), idle, .empty, 0.1, 4),
                (TelemetryPacket(pitch: 1.35, gravityZ: 0.0), idle, .empty, 0.1, 2),
                (TelemetryPacket(gravityZ: 0.95), idle, .empty, 0.1, 6)
            ]
        ]

        XCTAssertEqual(Set(sequences.keys), Set(KineticSoloPuzzle.all.map(\.id)))
        for puzzle in KineticSoloPuzzle.all {
            let frames = try XCTUnwrap(sequences[puzzle.id])
            try verifySolve(id: puzzle.id, frames: frames)
        }
    }

    // MARK: - All 18 Kinetic Co-Op Puzzles

    @MainActor
    func testAll18KineticCoopTraces() throws {
        let idle = TelemetryPacket()
        let sequences: [String: [Frame]] = [
            "sync-pulse": [
                (TelemetryPacket(userAccelerationMagnitude: 1.1), TelemetryPacket(userAccelerationMagnitude: 1.1), .empty, 0.1, 1),
                (idle, idle, .empty, 0.1, 4),
                (TelemetryPacket(userAccelerationMagnitude: 1.1), TelemetryPacket(userAccelerationMagnitude: 1.1), .empty, 0.1, 1),
                (idle, idle, .empty, 0.1, 4),
                (TelemetryPacket(userAccelerationMagnitude: 1.1), TelemetryPacket(userAccelerationMagnitude: 1.1), .empty, 0.1, 6)
            ],
            "passing-baton": [
                (TelemetryPacket(isProximityCovered: true), idle, .empty, 0.1, 2),
                (idle, TelemetryPacket(isProximityCovered: true), .empty, 0.1, 2),
                (TelemetryPacket(isProximityCovered: true), idle, .empty, 0.1, 2),
                (idle, TelemetryPacket(isProximityCovered: true), .empty, 0.1, 6)
            ],
            "duet-echo": [
                (TelemetryPacket(micDecibels: -12), TelemetryPacket(micDecibels: -50), .empty, 0.1, 2),
                (TelemetryPacket(micDecibels: -50), TelemetryPacket(micDecibels: -12), .empty, 0.1, 2),
                (TelemetryPacket(micDecibels: -12), TelemetryPacket(micDecibels: -12), .empty, 0.1, 6)
            ],
            "waltz": [
                (TelemetryPacket(roll: -0.75), TelemetryPacket(roll: -0.72), .empty, 0.1, 2),
                (TelemetryPacket(roll: 0.0), TelemetryPacket(roll: 0.02), .empty, 0.1, 2),
                (TelemetryPacket(roll: 0.75), TelemetryPacket(roll: 0.72), .empty, 0.1, 6)
            ],
            "counter-spin": [
                (TelemetryPacket(yaw: 0.0), TelemetryPacket(yaw: 0.0), .empty, 0.1, 1),
                (TelemetryPacket(yaw: 1.5), TelemetryPacket(yaw: -1.5), .empty, 0.1, 12)
            ],
            "light-wave": [
                (TelemetryPacket(screenBrightness: 0.90), TelemetryPacket(screenBrightness: 0.10), .empty, 0.1, 2),
                (TelemetryPacket(screenBrightness: 0.50), TelemetryPacket(screenBrightness: 0.50), .empty, 0.1, 2),
                (TelemetryPacket(screenBrightness: 0.10), TelemetryPacket(screenBrightness: 0.90), .empty, 0.1, 6)
            ],
            "accord": [
                (idle, idle, UWBState(distanceMeters: 2.0, direction: Vector3D(x: 0, y: 0, z: -1), isOccluded: false), 0.1, 2),
                (idle, idle, UWBState(distanceMeters: 0.6, direction: Vector3D(x: 0, y: 0, z: -1), isOccluded: false), 0.1, 2),
                (idle, idle, UWBState(distanceMeters: 1.4, direction: Vector3D(x: 0, y: 0, z: -1), isOccluded: false), 0.1, 12)
            ],
            "orbit": [
                (idle, idle, UWBState(distanceMeters: 1.2, direction: Vector3D(x: -0.45, y: 0, z: -1), isOccluded: false), 0.1, 2),
                (idle, idle, UWBState(distanceMeters: 1.2, direction: Vector3D(x: 0.0, y: 0, z: -1), isOccluded: false), 0.1, 2),
                (idle, idle, UWBState(distanceMeters: 1.2, direction: Vector3D(x: 0.45, y: 0, z: -1), isOccluded: false), 0.1, 6)
            ],
            "domino": [
                (TelemetryPacket(pitch: 1.3), TelemetryPacket(pitch: 1.3), .empty, 0.1, 2),
                (TelemetryPacket(pitch: 0.05), TelemetryPacket(pitch: 1.3), .empty, 0.1, 2),
                (TelemetryPacket(pitch: 0.05), TelemetryPacket(pitch: 0.05), .empty, 0.1, 6)
            ],
            "volume-chorus": [
                (TelemetryPacket(outputVolume: 0.05), TelemetryPacket(outputVolume: 0.05), .empty, 0.1, 2),
                (TelemetryPacket(outputVolume: 0.90), TelemetryPacket(outputVolume: 0.05), .empty, 0.1, 2),
                (TelemetryPacket(outputVolume: 0.90), TelemetryPacket(outputVolume: 0.90), .empty, 0.1, 6)
            ],
            "flip-flop": [
                (TelemetryPacket(gravityZ: 1.0), TelemetryPacket(gravityZ: -1.0), .empty, 0.1, 2),
                (TelemetryPacket(gravityZ: -1.0), TelemetryPacket(gravityZ: 1.0), .empty, 0.1, 2),
                (TelemetryPacket(userAccelerationMagnitude: 0.01, gravityZ: -1.0), TelemetryPacket(userAccelerationMagnitude: 0.01, gravityZ: -1.0), .empty, 0.1, 6)
            ],
            "power-handoff": [
                (TelemetryPacket(isLowPowerMode: true), TelemetryPacket(isLowPowerMode: false), .empty, 0.1, 2),
                (TelemetryPacket(isLowPowerMode: true), TelemetryPacket(isLowPowerMode: true), .empty, 0.1, 2),
                (TelemetryPacket(isLowPowerMode: false), TelemetryPacket(isLowPowerMode: true), .empty, 0.1, 6)
            ],
            "elevator": [
                (TelemetryPacket(relativeAltitudeMeters: 0.0), TelemetryPacket(relativeAltitudeMeters: 0.0), .empty, 0.1, 1),
                (TelemetryPacket(relativeAltitudeMeters: 0.70), TelemetryPacket(relativeAltitudeMeters: 0.65), .empty, 0.1, 10)
            ],
            "magnetic-bridge": [
                (TelemetryPacket(magneticFieldMicroTesla: 140), TelemetryPacket(magneticFieldMicroTesla: 45), .empty, 0.1, 2),
                (TelemetryPacket(magneticFieldMicroTesla: 45), TelemetryPacket(magneticFieldMicroTesla: 140), .empty, 0.1, 6)
            ],
            "shutter-duo": [
                (TelemetryPacket(didTakeScreenshot: true), idle, .empty, 0.1, 1),
                (idle, TelemetryPacket(didTakeScreenshot: true), .empty, 0.1, 6)
            ],
            "silent-march": [
                (TelemetryPacket(userAccelerationMagnitude: 0.45, micDecibels: -50), TelemetryPacket(userAccelerationMagnitude: 0.45, micDecibels: -50), .empty, 0.1, 18)
            ],
            "prism-lock": [
                (TelemetryPacket(pitch: 0.80, screenBrightness: 0.4), TelemetryPacket(pitch: 0.82, screenBrightness: 0.4), .empty, 0.1, 2),
                (TelemetryPacket(pitch: 0.80, userAccelerationMagnitude: 0.2, screenBrightness: 0.85), TelemetryPacket(pitch: 0.82, userAccelerationMagnitude: 0.2, screenBrightness: 0.85), .empty, 0.1, 2),
                (TelemetryPacket(pitch: 0.80, userAccelerationMagnitude: 0.02, screenBrightness: 0.85), TelemetryPacket(pitch: 0.82, userAccelerationMagnitude: 0.02, screenBrightness: 0.85), .empty, 0.1, 12)
            ],
            "crescendo": [
                (TelemetryPacket(micDecibels: -50), TelemetryPacket(micDecibels: -50), .empty, 0.1, 5),
                (TelemetryPacket(micDecibels: -25), TelemetryPacket(micDecibels: -24), .empty, 0.1, 6),
                (TelemetryPacket(micDecibels: -10), TelemetryPacket(micDecibels: -10), .empty, 0.1, 10)
            ]
        ]

        XCTAssertEqual(Set(sequences.keys), Set(KineticCoopPuzzle.all.map(\.id)))
        for puzzle in KineticCoopPuzzle.all {
            let frames = try XCTUnwrap(sequences[puzzle.id])
            try verifySolve(id: puzzle.id, frames: frames)
        }
    }

    // MARK: - Timing Reset, UWB Gating & Multi-Stage Sync Tests

    func testPendulumResetsWhenTimingWindowExpires() {
        let puzzle = KineticSoloPuzzle(mechanic: .pendulum)
        var state = PuzzleSessionState(stageCount: puzzle.stageCount)
        _ = puzzle.step(alpha: TelemetryPacket(roll: -0.9), beta: TelemetryPacket(), uwb: .empty, deltaTime: 0.1, state: &state)
        XCTAssertEqual(state.stage, 1)
        // Stall beyond 2.6s window
        _ = puzzle.step(alpha: TelemetryPacket(roll: 0.0), beta: TelemetryPacket(), uwb: .empty, deltaTime: 3.0, state: &state)
        XCTAssertEqual(state.stage, 0)
    }

    @MainActor
    func testGuestSyncsMultiStageStateWithRoundIsolation() throws {
        let (engine, suite) = try makeIsolatedEngine(supportsUWB: true)
        defer { UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite) }

        engine.connectionState = .connected
        engine.peerUWB = false
        XCTAssertFalse(engine.canPlay(KineticCoopPuzzle(mechanic: .accord)))
        XCTAssertFalse(engine.canPlay(KineticCoopPuzzle(mechanic: .orbit)))
        XCTAssertTrue(engine.canPlay(KineticCoopPuzzle(mechanic: .waltz)))

        engine.localRole = .beta
        engine.enterPuzzle("waltz", broadcast: false)

        // Mismatched roundID must be ignored
        var wrongRound = SyncPacket(activePuzzleID: "waltz", progress: 0.5, timestamp: 1, stage: 2, stageCount: 3, phase: 0.7)
        wrongRound.roundID = UUID()
        engine.applySync(wrongRound)
        XCTAssertEqual(engine.sessionState.stage, 0)

        // Matching roundID updates stage and phase cleanly
        var validSync = SyncPacket(activePuzzleID: "waltz", progress: 0.4, timestamp: 2, stage: 2, stageCount: 3, phase: 0.75, counter: 2)
        validSync.roundID = engine.roundID
        engine.applySync(validSync)
        XCTAssertEqual(engine.sessionState.stage, 2)
        XCTAssertEqual(engine.sessionState.stageCount, 3)
        XCTAssertEqual(engine.sessionState.phase, 0.75, accuracy: 1e-6)
        XCTAssertEqual(engine.sessionState.counter, 2)
    }
}
