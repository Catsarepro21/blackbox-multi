import XCTest
@testable import BlackboxMulti

final class HoldTimerAndEngineTests: XCTestCase {
    // MARK: - HoldTimer Tests

    func testSustainedHoldAccumulatesToSolvedAtHoldDuration() {
        var timer = HoldTimer(holdDuration: 1.5, occlusionGracePeriod: 1.0, decayRate: 1.5)
        let met = PuzzleEvaluation(isConditionMet: true, closeness: 1.0, isOccluded: false)

        for stepIndex in 1...14 {
            let result = timer.step(evaluation: met, deltaTime: 0.1)
            XCTAssertEqual(result.progress, Double(stepIndex) * 0.1 / 1.5, accuracy: 1e-6)
            XCTAssertFalse(result.isSolved)
            XCTAssertFalse(result.isOcclusionPaused)
            XCTAssertFalse(result.didEnterOcclusion)
        }

        let solvedResult = timer.step(evaluation: met, deltaTime: 0.1)
        XCTAssertEqual(solvedResult.progress, 1.0, accuracy: 1e-6)
        XCTAssertTrue(solvedResult.isSolved)
        XCTAssertFalse(solvedResult.isOcclusionPaused)
        XCTAssertFalse(solvedResult.didEnterOcclusion)

        timer.reset()
        let postReset = timer.step(evaluation: .unmet, deltaTime: 0.1)
        XCTAssertEqual(postReset.progress, 0.0, accuracy: 1e-6)
        XCTAssertFalse(postReset.isSolved)
    }

    func testBriefSingleFrameJitterDecaysProportionallyAndRecovers() {
        var timer = HoldTimer(holdDuration: 1.5, occlusionGracePeriod: 1.0, decayRate: 1.5)
        let met = PuzzleEvaluation(isConditionMet: true, closeness: 1.0, isOccluded: false)
        let unmet = PuzzleEvaluation(isConditionMet: false, closeness: 0.4, isOccluded: false)

        // Accumulate 0.9s (progress == 0.6)
        let beforeJitter = timer.step(evaluation: met, deltaTime: 0.9)
        XCTAssertEqual(beforeJitter.progress, 0.6, accuracy: 1e-6)
        XCTAssertFalse(beforeJitter.isSolved)

        // Single 15 Hz frame drop decays elapsed by (1/15) * 1.5 = 0.1s -> 0.8s elapsed
        let afterJitter = timer.step(evaluation: unmet, deltaTime: 1.0 / 15.0)
        XCTAssertGreaterThan(afterJitter.progress, 0.0, "Single-frame jitter must not hard-reset progress to 0")
        XCTAssertLessThan(afterJitter.progress, beforeJitter.progress)
        XCTAssertEqual(afterJitter.progress, 0.8 / 1.5, accuracy: 1e-6)
        XCTAssertFalse(afterJitter.isSolved)

        // Recovering for the remaining 0.7s reaches solved
        let recovered = timer.step(evaluation: met, deltaTime: 0.7)
        XCTAssertEqual(recovered.progress, 1.0, accuracy: 1e-6)
        XCTAssertTrue(recovered.isSolved)
    }

    func testOcclusionGracePeriodPausesDecayThenDecaysAfterGraceExpires() {
        var timer = HoldTimer(holdDuration: 1.5, occlusionGracePeriod: 1.0, decayRate: 1.5)
        let met = PuzzleEvaluation(isConditionMet: true, closeness: 1.0, isOccluded: false)
        let occluded = PuzzleEvaluation(isConditionMet: false, closeness: 0.5, isOccluded: true)

        // Build progress to 0.8 / 1.5
        let baseline = timer.step(evaluation: met, deltaTime: 0.8)
        XCTAssertEqual(baseline.progress, 0.8 / 1.5, accuracy: 1e-6)

        // Enter occlusion: didEnterOcclusion fires once, decay is paused
        let enterResult = timer.step(evaluation: occluded, deltaTime: 0.25)
        XCTAssertTrue(enterResult.didEnterOcclusion)
        XCTAssertTrue(enterResult.isOcclusionPaused)
        XCTAssertEqual(enterResult.progress, baseline.progress, accuracy: 1e-6)
        XCTAssertFalse(enterResult.isSolved)

        // Continue occlusion up to exact 1.0s grace period: didEnterOcclusion is false, still paused
        for _ in 0..<3 {
            let pausedResult = timer.step(evaluation: occluded, deltaTime: 0.25)
            XCTAssertFalse(pausedResult.didEnterOcclusion)
            XCTAssertTrue(pausedResult.isOcclusionPaused)
            XCTAssertEqual(pausedResult.progress, baseline.progress, accuracy: 1e-6)
            XCTAssertFalse(pausedResult.isSolved)
        }

        // Beyond 1.0s of continuous occlusion: pause ends and decay resumes at decayRate (1.5)
        // 0.2s * 1.5 = 0.3s elapsed decay -> 0.5 / 1.5
        let decayedResult = timer.step(evaluation: occluded, deltaTime: 0.2)
        XCTAssertFalse(decayedResult.didEnterOcclusion)
        XCTAssertFalse(decayedResult.isOcclusionPaused)
        XCTAssertEqual(decayedResult.progress, 0.5 / 1.5, accuracy: 1e-6)
        XCTAssertFalse(decayedResult.isSolved)
    }

    // MARK: - PuzzleEngine Integration Tests

    @MainActor
    func testNonUWBGracefulDegradationBlocksTetherAndAllowsNonUWBPuzzles() {
        let suiteName = "com.blackboxmulti.tests.nonuwb.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let nonUWBEngine = PuzzleEngine(
            userDefaults: defaults,
            supportsUWB: false,
            startHardwareLoop: false
        )
        nonUWBEngine.connectionState = .connected

        XCTAssertFalse(nonUWBEngine.canPlay(TetherPuzzle()))
        XCTAssertTrue(nonUWBEngine.canPlay(EquivalentExchangePuzzle()))
        XCTAssertTrue(nonUWBEngine.canPlay(BlindAndLoudPuzzle()))

        let uwbEngine = PuzzleEngine(
            userDefaults: defaults,
            supportsUWB: true,
            startHardwareLoop: false
        )
        uwbEngine.connectionState = .connected

        XCTAssertTrue(uwbEngine.canPlay(TetherPuzzle()))
        XCTAssertTrue(uwbEngine.canPlay(EquivalentExchangePuzzle()))
        XCTAssertTrue(uwbEngine.canPlay(BlindAndLoudPuzzle()))
    }

    @MainActor
    func testEquivalentExchangeSolvePersistsAcrossEngineInstances() {
        let suiteName = "com.blackboxmulti.tests.persistence.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let engine = PuzzleEngine(
            userDefaults: defaults,
            supportsUWB: false,
            startHardwareLoop: false
        )

        let alpha = TelemetryPacket(isCharging: true, screenBrightness: 0.95)
        let beta = TelemetryPacket(isLowPowerMode: true, screenBrightness: 0.10)
        engine.applySimulatorOverride(enabled: true, alpha: alpha, beta: beta, uwb: .empty)

        engine.enterPuzzle("equivalent-exchange", broadcast: false)
        XCTAssertEqual(engine.activePuzzleID, "equivalent-exchange")
        XCTAssertFalse(engine.isSolved)
        XCTAssertFalse(engine.isOccluded)

        // EquivalentExchangePuzzle holdDuration is 1.2s; 20 ticks at 15 Hz = 1.333s
        let dt = 1.0 / 15.0
        for _ in 0..<20 {
            engine.tick(deltaTime: dt)
        }

        XCTAssertTrue(engine.isSolved)
        XCTAssertEqual(engine.progress, 1.0, accuracy: 1e-6)
        XCTAssertTrue(engine.solvedIDs.contains("equivalent-exchange"))

        engine.exitPuzzle(broadcast: false)
        XCTAssertNil(engine.activePuzzleID)

        // Fresh engine with the same UserDefaults must restore solvedIDs
        let reloadedEngine = PuzzleEngine(
            userDefaults: defaults,
            supportsUWB: false,
            startHardwareLoop: false
        )
        XCTAssertTrue(reloadedEngine.solvedIDs.contains("equivalent-exchange"))
    }

    @MainActor
    func testApplySyncPropagatesAndClearsPartnerHover() {
        let suiteName = "com.blackboxmulti.tests.hover.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let engine = PuzzleEngine(
            userDefaults: defaults,
            supportsUWB: true,
            startHardwareLoop: false
        )

        engine.applySync(SyncPacket(hostHoveredPuzzleID: "tether"))
        XCTAssertEqual(engine.partnerHoveredPuzzleID, "tether")

        engine.applySync(SyncPacket(hostHoveredPuzzleID: nil))
        XCTAssertNil(engine.partnerHoveredPuzzleID)
    }

    @MainActor
    func testCanPlayAllowsSoloWhileDisconnectedAndBlocksCoopWhileDisconnected() {
        let suiteName = "com.blackboxmulti.tests.solo-gating.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let engine = PuzzleEngine(
            userDefaults: defaults,
            supportsUWB: true,
            startHardwareLoop: false
        )
        engine.connectionState = .searching

        // Solo puzzles are always unlocked offline
        XCTAssertTrue(engine.canPlay(ContrastSoloPuzzle()))
        XCTAssertTrue(engine.canPlay(StillnessSoloPuzzle()))
        XCTAssertTrue(engine.canPlay(PolaritySoloPuzzle()))

        // Co-op puzzles are locked until connected (or simulator override enabled)
        XCTAssertFalse(engine.canPlay(TetherPuzzle()))
        XCTAssertFalse(engine.canPlay(EquivalentExchangePuzzle()))
        XCTAssertFalse(engine.canPlay(BlindAndLoudPuzzle()))

        // Connecting unlocks co-op puzzles
        engine.connectionState = .connected
        XCTAssertTrue(engine.canPlay(TetherPuzzle()))
        XCTAssertTrue(engine.canPlay(EquivalentExchangePuzzle()))
        XCTAssertTrue(engine.canPlay(BlindAndLoudPuzzle()))
    }

    @MainActor
    func testSoloPuzzleSolvesWhileDisconnectedAndPersistsID() {
        let suiteName = "com.blackboxmulti.tests.solo-solve.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let engine = PuzzleEngine(
            userDefaults: defaults,
            supportsUWB: false,
            startHardwareLoop: false
        )
        engine.connectionState = .searching
        engine.localRole = .beta // Verify solo solves even when localRole is not Host

        engine.enterPuzzle("solo-contrast", broadcast: false)
        XCTAssertEqual(engine.activePuzzleID, "solo-contrast")
        XCTAssertFalse(engine.isSolved)

        let soloPacket = TelemetryPacket(screenBrightness: 0.05, outputVolume: 0.95)
        engine.applySimulatorOverride(enabled: true, alpha: soloPacket)

        // ContrastSoloPuzzle holdDuration is 1.2s; 20 ticks at 15 Hz = 1.333s
        let dt = 1.0 / 15.0
        for _ in 0..<20 {
            engine.tick(deltaTime: dt)
        }

        XCTAssertTrue(engine.isSolved)
        XCTAssertEqual(engine.progress, 1.0, accuracy: 1e-6)
        XCTAssertTrue(engine.solvedIDs.contains("solo-contrast"))

        let reloaded = PuzzleEngine(
            userDefaults: defaults,
            supportsUWB: false,
            startHardwareLoop: false
        )
        XCTAssertTrue(reloaded.solvedIDs.contains("solo-contrast"))
    }

    @MainActor
    func testOnboardingAndExitHintPersistence() {
        let suiteName = "com.blackboxmulti.tests.onboarding.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let engine = PuzzleEngine(
            userDefaults: defaults,
            supportsUWB: false,
            startHardwareLoop: false
        )
        XCTAssertFalse(engine.isOnboarded)
        XCTAssertFalse(engine.hasShownExitHint)

        engine.completeOnboarding()
        engine.markExitHintShown()
        XCTAssertTrue(engine.isOnboarded)
        XCTAssertTrue(engine.hasShownExitHint)
        XCTAssertTrue(defaults.bool(forKey: PuzzleEngine.onboardedKey))
        XCTAssertTrue(defaults.bool(forKey: PuzzleEngine.exitHintShownKey))

        let reloaded = PuzzleEngine(
            userDefaults: defaults,
            supportsUWB: false,
            startHardwareLoop: false
        )
        XCTAssertTrue(reloaded.isOnboarded)
        XCTAssertTrue(reloaded.hasShownExitHint)

        reloaded.resetOnboarding()
        XCTAssertFalse(reloaded.isOnboarded)
        XCTAssertFalse(reloaded.hasShownExitHint)
        XCTAssertFalse(defaults.bool(forKey: PuzzleEngine.onboardedKey))
        XCTAssertFalse(defaults.bool(forKey: PuzzleEngine.exitHintShownKey))
    }
}
