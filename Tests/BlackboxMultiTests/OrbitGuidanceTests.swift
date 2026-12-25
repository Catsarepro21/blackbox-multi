import XCTest
@testable import BlackboxMulti

final class OrbitGuidanceTests: XCTestCase {
    func testExperimentsAccelerateSymbolsButNeverFinalHighlight() {
        var g = OrbitGuidance()
        for i in 0...8 {
            _ = g.sample([Double(i % 2)], stage: 0, closeness: 0, holding: false, dt: 0.1)
            if i == 3 { XCTAssertEqual(OrbitGuidance.tier(seconds: 8, bonus: g.bonus), 1) }
        }
        XCTAssertEqual(OrbitGuidance.tier(seconds: 24, bonus: g.bonus), 2)
        XCTAssertEqual(OrbitGuidance.tier(seconds: 119, bonus: g.bonus), 2)
        XCTAssertEqual(OrbitGuidance.tier(seconds: 120, bonus: g.bonus), 3)
    }

    func testNoiseAndStageChangesDoNotCount() {
        var g = OrbitGuidance()
        for i in 0...99 {
            XCTAssertFalse(g.sample([0.01 * Double(i % 4)], stage: i / 10, closeness: 0.2, holding: false, dt: 0.07))
        }
        XCTAssertEqual(g.bonus, 0)
    }

    func testNearFeedbackRequiresReentryAndCooldown() {
        var g = OrbitGuidance()
        func sample(_ x: Double, _ dt: Double = 0.1, holding: Bool = false) -> Bool {
            g.sample([x], stage: 0, closeness: x, holding: holding, dt: dt)
        }
        XCTAssertFalse(sample(0))
        XCTAssertTrue(sample(0.81))
        XCTAssertFalse(sample(0.79))
        XCTAssertFalse(sample(0.82))
        XCTAssertFalse(sample(0.4))
        XCTAssertFalse(sample(0.9))
        XCTAssertFalse(sample(0.3, 3))
        XCTAssertTrue(sample(0.85))
        XCTAssertFalse(sample(0.2, 3))
        XCTAssertFalse(sample(1, holding: true))
    }

    func testInterruptedRoundRequiresSamePeerRoundAndDeadline() {
        let id = UUID()
        let saved = InterruptedRound(puzzle: "orbit", round: id, peer: "A", time: 100)
        XCTAssertTrue(saved.matches(id, peer: "A", now: 130))
        XCTAssertFalse(saved.matches(id, peer: "B", now: 101))
        XCTAssertFalse(saved.matches(UUID(), peer: "A", now: 101))
        XCTAssertFalse(saved.matches(nil, peer: "A", now: 101))
        XCTAssertFalse(saved.matches(id, peer: "A", now: 131))
    }

    func testReadinessRoundTrip() throws {
        let id = UUID()
        let data = try JSONEncoder().encode(WireMessage.readiness([.motion, .barometer], id))
        guard case let .readiness(missing, previous) = try JSONDecoder().decode(WireMessage.self, from: data)
        else { return XCTFail("Wrong message") }
        XCTAssertEqual(previous, id)
        XCTAssertEqual(missing, [.motion, .barometer])
    }

    @MainActor func testShortPCMChime() {
        let data = OrbitTone.wave(stage: 0)
        XCTAssertEqual(data.count, 44 + 8820 * 2)
        XCTAssertEqual(String(decoding: data.prefix(4), as: UTF8.self), "RIFF")
        XCTAssertNotEqual(data, OrbitTone.wave(stage: 1))
    }

    @MainActor func testHarmonicCuesProduceDistinctRIFFBuffers() {
        let stage0 = OrbitTone.wave(cue: .stage(0))
        let stage2 = OrbitTone.wave(cue: .stage(2))
        let solve = OrbitTone.wave(cue: .solve(streak: 0, crown: false))
        let crown = OrbitTone.wave(cue: .solve(streak: 2, crown: true))
        let nudge = OrbitTone.wave(cue: .nudge)
        let tap = OrbitTone.wave(cue: .tap)

        for buffer in [stage0, stage2, solve, crown, nudge, tap] {
            XCTAssertGreaterThan(buffer.count, 44)
            XCTAssertEqual(String(decoding: buffer.prefix(4), as: UTF8.self), "RIFF")
        }
        XCTAssertNotEqual(stage0, stage2)
        XCTAssertGreaterThan(crown.count, solve.count)
        XCTAssertGreaterThan(nudge.count, tap.count)
    }

    @MainActor func testWarmthDetentBuckets() {
        XCTAssertEqual(PuzzleEngine.warmthBucket(for: 0.0), 0)
        XCTAssertEqual(PuzzleEngine.warmthBucket(for: 0.49), 0)
        XCTAssertEqual(PuzzleEngine.warmthBucket(for: 0.50), 1)
        XCTAssertEqual(PuzzleEngine.warmthBucket(for: 0.74), 1)
        XCTAssertEqual(PuzzleEngine.warmthBucket(for: 0.75), 2)
        XCTAssertEqual(PuzzleEngine.warmthBucket(for: 0.89), 2)
        XCTAssertEqual(PuzzleEngine.warmthBucket(for: 0.90), 3)
        XCTAssertEqual(PuzzleEngine.warmthBucket(for: 1.0), 3)
    }

    @MainActor func testWelcomeFlowBeatsDodgeAndGestures() {
        XCTAssertEqual(OrbitWelcomeBeat.dodgeAndTilt.next, .reverseTilt)
        XCTAssertEqual(OrbitWelcomeBeat.reverseTilt.next, .pinchToSky)
        XCTAssertEqual(OrbitWelcomeBeat.pinchToSky.next, .pinchToSky)

        XCTAssertEqual(OrbitWelcomeFlow.dodgeMessage(forTapCount: 0), "")
        XCTAssertEqual(OrbitWelcomeFlow.dodgeMessage(forTapCount: 1), "Try tilting.")
        XCTAssertEqual(OrbitWelcomeFlow.dodgeMessage(forTapCount: 2), "Tilt or drag sideways.")
        XCTAssertEqual(OrbitWelcomeFlow.dodgeMessage(forTapCount: 4), "Slide the star into a ring.")

        XCTAssertEqual(OrbitWelcomeFlow.directionalProgress(roll: 0, dragX: 0, targetSign: 1), 0, accuracy: 0.001)
        XCTAssertGreaterThanOrEqual(OrbitWelcomeFlow.directionalProgress(roll: 0.55, dragX: 0, targetSign: 1), 0.86)
        XCTAssertEqual(OrbitWelcomeFlow.directionalProgress(roll: 0.55, dragX: 0, targetSign: -1), 0, accuracy: 0.001)
        XCTAssertGreaterThanOrEqual(OrbitWelcomeFlow.directionalProgress(roll: -0.55, dragX: 0, targetSign: -1), 0.86)
        XCTAssertGreaterThanOrEqual(OrbitWelcomeFlow.directionalProgress(roll: 0, dragX: 82, targetSign: 1), 0.86)

        XCTAssertEqual(OrbitWelcomeFlow.pinchProgress(magnification: 1.0), 0, accuracy: 0.001)
        XCTAssertEqual(OrbitWelcomeFlow.pinchProgress(magnification: 0.72), 1.0, accuracy: 0.001)
    }

    @MainActor func testEarlySoloCurveAndHintNudge() {
        XCTAssertEqual(Array(Orbit.soloOrder.prefix(3)), ["keyhole", "pendulum", "firefly"])
        XCTAssertEqual(
            OrbitHintNudge.firstSentence(from: "The firefly flees direct taps. Hold a finger on the empty sky."),
            "The firefly flees direct taps."
        )
        XCTAssertNil(OrbitHintNudge.firstSentence(from: "Single sentence clue."))
        XCTAssertLessThanOrEqual(OutsideRun.swingEdge, 0.70)
        XCTAssertTrue(OutsideRun.flipWindow.contains(2.5))
        XCTAssertTrue(OutsideRun.flipWindow.contains(4.5))
    }

    func testMultiLightProgressBitmaskAndEvents() {
        var progress = MultiLightProgress(totalLights: 3)
        XCTAssertEqual(progress.litCount, 0)
        XCTAssertFalse(progress.isAllSolved)

        let e1 = progress.apply(mask: 0b010, liveCloseness: [0.2, 1.0, 0.0])
        XCTAssertEqual(e1, .partialIgnited(indices: [1], litCount: 1))
        XCTAssertTrue(progress.isLit(1))

        // Monotonic: clearing bit 1 in incoming mask does NOT unlight it
        let e2 = progress.apply(mask: 0b001, liveCloseness: [1.0, 0.0, 0.4])
        XCTAssertEqual(e2, .partialIgnited(indices: [0], litCount: 2))
        XCTAssertTrue(progress.isLit(0))
        XCTAssertTrue(progress.isLit(1))

        let e3 = progress.apply(mask: 0b100, liveCloseness: [1.0, 1.0, 1.0])
        XCTAssertEqual(e3, .allSolved(totalLights: 3))
        XCTAssertTrue(progress.isAllSolved)
    }

    func testHintSparkleLedgerEconomyAndZeroPaywallFallback() {
        var ledger = HintSparkleLedger()
        XCTAssertEqual(ledger.sparkles, 3)

        // Progressive lock: cannot jump straight to solution
        XCTAssertEqual(ledger.unlock(.solution, for: "plumb-triad"), .lockedByPrerequisite(.nudge))

        // Unlock whisper (1), nudge (1), solution (2 -> only 1 left so free fallback!)
        XCTAssertEqual(ledger.unlock(.whisper, for: "plumb-triad"), .spentSparkles(1))
        XCTAssertEqual(ledger.sparkles, 2)
        XCTAssertEqual(ledger.unlock(.nudge, for: "plumb-triad"), .spentSparkles(1))
        XCTAssertEqual(ledger.sparkles, 1)
        XCTAssertEqual(ledger.unlock(.solution, for: "plumb-triad"), .freeFallbackHold)
        XCTAssertEqual(ledger.sparkles, 1)
        XCTAssertTrue(ledger.isUnlocked(.solution, for: "plumb-triad"))

        // Idempotent star & crown rewards
        XCTAssertEqual(ledger.awardStarSolve("plumb-triad"), 1)
        XCTAssertEqual(ledger.awardStarSolve("plumb-triad"), 0)
        XCTAssertEqual(ledger.awardConstellationCrown("solo-1"), 2)
        XCTAssertEqual(ledger.awardConstellationCrown("solo-1"), 0)
        XCTAssertEqual(ledger.sparkles, 4)
    }

    @MainActor
    func testExpandedOrbitToneCuesAreValidWAV() {
        let cues: [OrbitTone.Cue] = [
            .tapRecoil, .lightLock(index: 0), .lightLock(index: 3),
            .puzzleEnter, .puzzleExit, .constellationCrown
        ]
        for cue in cues {
            let wav = OrbitTone.wave(cue: cue)
            XCTAssertGreaterThan(wav.count, 44)
            XCTAssertEqual(String(data: wav.prefix(4), encoding: .ascii), "RIFF")
        }
        // Preserve legacy stage wave exact byte size
        XCTAssertEqual(OrbitTone.wave(stage: 0).count, 17_684)
    }

    func testBlackboxSoloMultiLightPuzzlesSolveCleanly() {
        // 1. Plumb Triad (flat, sideways, inverted)
        var s = PuzzleSessionState(stageCount: 3)
        for p in [TelemetryPacket(roll: 0, gravityZ: -0.95),
                  TelemetryPacket(roll: 1.3, gravityZ: 0.0),
                  TelemetryPacket(roll: 0, gravityZ: 0.90)] {
            for _ in 0..<5 { _ = BlackboxPuzzle.plumbTriad.step(alpha: p, beta: p, uwb: .empty, deltaTime: 0.12, state: &s) }
        }
        XCTAssertEqual(s.stage, 3)

        // 2. Four Winds (4 cardinal yaw headings)
        var s2 = PuzzleSessionState(stageCount: 4)
        for yaw in [0.0, Double.pi * 0.5, Double.pi, Double.pi * 1.5] {
            let p = TelemetryPacket(yaw: yaw)
            for _ in 0..<5 { _ = BlackboxPuzzle.fourWinds.step(alpha: p, beta: p, uwb: .empty, deltaTime: 0.12, state: &s2) }
        }
        XCTAssertEqual(s2.stage, 4)

        // 3. Three Voices (mute, max, mid)
        var s3 = PuzzleSessionState(stageCount: 3)
        for vol in [Float(0.0), Float(1.0), Float(0.5)] {
            let p = TelemetryPacket(outputVolume: vol)
            for _ in 0..<4 { _ = BlackboxPuzzle.threeVoices.step(alpha: p, beta: p, uwb: .empty, deltaTime: 0.12, state: &s3) }
        }
        XCTAssertEqual(s3.stage, 3)

        // 4. Solstice (dark, bright, mid)
        var s4 = PuzzleSessionState(stageCount: 3)
        for br in [Float(0.02), Float(0.98), Float(0.5)] {
            let p = TelemetryPacket(screenBrightness: br)
            for _ in 0..<4 { _ = BlackboxPuzzle.solstice.step(alpha: p, beta: p, uwb: .empty, deltaTime: 0.12, state: &s4) }
        }
        XCTAssertEqual(s4.stage, 3)

        // 5. Hush & Roar (whisper, roar, silence)
        var s5 = PuzzleSessionState(stageCount: 3)
        for _ in 0..<6 { _ = BlackboxPuzzle.hushAndRoar.step(alpha: TelemetryPacket(micDecibels: -32), beta: TelemetryPacket(), uwb: .empty, deltaTime: 0.12, state: &s5) }
        _ = BlackboxPuzzle.hushAndRoar.step(alpha: TelemetryPacket(micDecibels: -10), beta: TelemetryPacket(), uwb: .empty, deltaTime: 0.12, state: &s5)
        for _ in 0..<15 { _ = BlackboxPuzzle.hushAndRoar.step(alpha: TelemetryPacket(micDecibels: -55), beta: TelemetryPacket(), uwb: .empty, deltaTime: 0.12, state: &s5) }
        XCTAssertEqual(s5.stage, 3)

        // 6. Thermal Lift (stillness, shake, skyward)
        var s6 = PuzzleSessionState(stageCount: 3)
        for _ in 0..<10 { _ = BlackboxPuzzle.thermalLift.step(alpha: TelemetryPacket(userAccelerationMagnitude: 0.01), beta: TelemetryPacket(), uwb: .empty, deltaTime: 0.12, state: &s6) }
        _ = BlackboxPuzzle.thermalLift.step(alpha: TelemetryPacket(userAccelerationMagnitude: 1.4), beta: TelemetryPacket(), uwb: .empty, deltaTime: 0.12, state: &s6)
        for _ in 0..<5 { _ = BlackboxPuzzle.thermalLift.step(alpha: TelemetryPacket(pitch: 1.2), beta: TelemetryPacket(), uwb: .empty, deltaTime: 0.12, state: &s6) }
        XCTAssertEqual(s6.stage, 3)
    }

    func testBlackboxCoopMultiLightPuzzlesSolveCleanly() {
        // 7. Pass the Light (A -> B, B -> A, 50/50 flat)
        var s = PuzzleSessionState(stageCount: 3)
        for _ in 0..<20 {
            _ = BlackboxPuzzle.passTheLight.step(alpha: TelemetryPacket(roll: 0.8), beta: TelemetryPacket(roll: -0.5), uwb: .empty, deltaTime: 0.12, state: &s)
        }
        XCTAssertEqual(s.stage, 1)
        for _ in 0..<20 {
            _ = BlackboxPuzzle.passTheLight.step(alpha: TelemetryPacket(roll: 0.5), beta: TelemetryPacket(roll: -0.8), uwb: .empty, deltaTime: 0.12, state: &s)
        }
        XCTAssertEqual(s.stage, 2)
        // Pour half way to ~0.50, then hold flat
        for _ in 0..<8 {
            _ = BlackboxPuzzle.passTheLight.step(alpha: TelemetryPacket(roll: 0.8), beta: TelemetryPacket(roll: -0.5), uwb: .empty, deltaTime: 0.12, state: &s)
        }
        var res = PuzzleEvaluation.unmet
        for _ in 0..<10 {
            res = BlackboxPuzzle.passTheLight.step(alpha: TelemetryPacket(roll: 0.0), beta: TelemetryPacket(roll: 0.0), uwb: .empty, deltaTime: 0.12, state: &s)
        }
        XCTAssertTrue(res.isConditionMet)

        // 8. Opposite Worlds (cross-wired volume across 3 rounds)
        var s2 = PuzzleSessionState(stageCount: 3)
        for (volA, volB) in [(Float(0.75), Float(0.25)), (Float(0.31), Float(0.81)), (Float(0.81), Float(0.44))] {
            for _ in 0..<8 {
                res = BlackboxPuzzle.oppositeWorlds.step(alpha: TelemetryPacket(outputVolume: volA), beta: TelemetryPacket(outputVolume: volB), uwb: .empty, deltaTime: 0.12, state: &s2)
            }
        }
        XCTAssertTrue(res.isConditionMet)

        // 9. Ghost Flip (knock -> blind face-down -> sync reveal)
        var s3 = PuzzleSessionState(stageCount: 3)
        _ = BlackboxPuzzle.ghostFlip.step(alpha: TelemetryPacket(userAccelerationMagnitude: 0.5, gravityZ: -0.9),
                                          beta: TelemetryPacket(userAccelerationMagnitude: 0.5, gravityZ: -0.9),
                                          uwb: .empty, deltaTime: 0.12, state: &s3)
        XCTAssertEqual(s3.stage, 1)
        for _ in 0..<12 {
            _ = BlackboxPuzzle.ghostFlip.step(alpha: TelemetryPacket(gravityZ: 0.9), beta: TelemetryPacket(gravityZ: 0.9), uwb: .empty, deltaTime: 0.12, state: &s3)
        }
        XCTAssertEqual(s3.stage, 2)
        for _ in 0..<3 {
            res = BlackboxPuzzle.ghostFlip.step(alpha: TelemetryPacket(gravityZ: -0.9), beta: TelemetryPacket(gravityZ: -0.9), uwb: .empty, deltaTime: 0.12, state: &s3)
        }
        XCTAssertTrue(res.isConditionMet)
    }
}
