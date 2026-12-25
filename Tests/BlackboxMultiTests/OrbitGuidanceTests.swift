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
}
