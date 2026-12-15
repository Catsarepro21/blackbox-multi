import XCTest
@testable import BlackboxMulti

final class PuzzleEvaluationTests: XCTestCase {
    // MARK: - PuzzleRegistry Tests

    func testPuzzleRegistryResolvesAllCoopAndSoloPuzzlesWithoutDuplicates() {
        let allPuzzles = PuzzleRegistry.all
        let ids = allPuzzles.map(\.id)

        XCTAssertEqual(Set(ids).count, ids.count, "PuzzleRegistry must not contain duplicate puzzle IDs")
        XCTAssertEqual(
            Set(ids),
            Set([
                "tether",
                "equivalent-exchange",
                "blind-and-loud",
                "solo-contrast",
                "solo-stillness",
                "solo-polarity"
            ])
        )

        XCTAssertEqual(PuzzleRegistry.coopPuzzles.map(\.id), ["tether", "equivalent-exchange", "blind-and-loud"])
        XCTAssertEqual(PuzzleRegistry.soloPuzzles.map(\.id), ["solo-contrast", "solo-stillness", "solo-polarity"])

        XCTAssertEqual(PuzzleRegistry.puzzle(for: "tether")?.mode, .coop)
        XCTAssertEqual(PuzzleRegistry.puzzle(for: "equivalent-exchange")?.mode, .coop)
        XCTAssertEqual(PuzzleRegistry.puzzle(for: "blind-and-loud")?.mode, .coop)
        XCTAssertEqual(PuzzleRegistry.puzzle(for: "solo-contrast")?.mode, .solo)
        XCTAssertEqual(PuzzleRegistry.puzzle(for: "solo-stillness")?.mode, .solo)
        XCTAssertEqual(PuzzleRegistry.puzzle(for: "solo-polarity")?.mode, .solo)
        XCTAssertNil(PuzzleRegistry.puzzle(for: "unknown-puzzle"))
    }

    // MARK: - TetherPuzzle Tests

    func testTetherPuzzleMetadata() {
        let puzzle = TetherPuzzle()
        XCTAssertEqual(puzzle.id, "tether")
        XCTAssertEqual(puzzle.holdDuration, 1.5, accuracy: 1e-6)
        XCTAssertEqual(puzzle.requiredCapabilities, [.uwb, .motion])
    }

    func testTetherPuzzleTableDrivenCases() {
        struct Case {
            let name: String
            let alpha: TelemetryPacket
            let beta: TelemetryPacket
            let uwb: UWBState
            let expectedMet: Bool
            let expectedOccluded: Bool
        }

        let alignedDirection = Vector3D(x: 0.0, y: 0.0, z: -1.0)
        let validUWB = UWBState(distanceMeters: 1.50, direction: alignedDirection, isOccluded: false)
        let levelPacket = TelemetryPacket(pitch: 0.0, roll: 0.0)

        let cases: [Case] = [
            Case(
                name: "Ideal center distance and alignment",
                alpha: levelPacket,
                beta: levelPacket,
                uwb: validUWB,
                expectedMet: true,
                expectedOccluded: false
            ),
            Case(
                name: "Exact lower distance boundary (1.30m)",
                alpha: levelPacket,
                beta: levelPacket,
                uwb: UWBState(distanceMeters: 1.30, direction: alignedDirection, isOccluded: false),
                expectedMet: true,
                expectedOccluded: false
            ),
            Case(
                name: "Exact upper distance boundary (1.70m)",
                alpha: levelPacket,
                beta: levelPacket,
                uwb: UWBState(distanceMeters: 1.70, direction: alignedDirection, isOccluded: false),
                expectedMet: true,
                expectedOccluded: false
            ),
            Case(
                name: "Just below lower distance boundary (1.29m)",
                alpha: levelPacket,
                beta: levelPacket,
                uwb: UWBState(distanceMeters: 1.29, direction: alignedDirection, isOccluded: false),
                expectedMet: false,
                expectedOccluded: false
            ),
            Case(
                name: "Just above upper distance boundary (1.71m)",
                alpha: levelPacket,
                beta: levelPacket,
                uwb: UWBState(distanceMeters: 1.71, direction: alignedDirection, isOccluded: false),
                expectedMet: false,
                expectedOccluded: false
            ),
            Case(
                name: "Missing UWB distance",
                alpha: levelPacket,
                beta: levelPacket,
                uwb: UWBState(distanceMeters: nil, direction: alignedDirection, isOccluded: false),
                expectedMet: false,
                expectedOccluded: false
            ),
            Case(
                name: "Occluded UWB state fails even with valid geometry",
                alpha: levelPacket,
                beta: levelPacket,
                uwb: UWBState(distanceMeters: 1.50, direction: alignedDirection, isOccluded: true),
                expectedMet: false,
                expectedOccluded: true
            ),
            Case(
                name: "Nil UWB direction flags occlusion and fails",
                alpha: levelPacket,
                beta: levelPacket,
                uwb: UWBState(distanceMeters: 1.50, direction: nil, isOccluded: false),
                expectedMet: false,
                expectedOccluded: true
            ),
            Case(
                name: "Direction X just inside positive limit (0.21)",
                alpha: levelPacket,
                beta: levelPacket,
                uwb: UWBState(distanceMeters: 1.50, direction: Vector3D(x: 0.21, y: 0.0, z: -1.0), isOccluded: false),
                expectedMet: true,
                expectedOccluded: false
            ),
            Case(
                name: "Direction X just inside negative limit (-0.21)",
                alpha: levelPacket,
                beta: levelPacket,
                uwb: UWBState(distanceMeters: 1.50, direction: Vector3D(x: -0.21, y: 0.0, z: -1.0), isOccluded: false),
                expectedMet: true,
                expectedOccluded: false
            ),
            Case(
                name: "Direction X beyond positive limit (0.221)",
                alpha: levelPacket,
                beta: levelPacket,
                uwb: UWBState(distanceMeters: 1.50, direction: Vector3D(x: 0.221, y: 0.0, z: -1.0), isOccluded: false),
                expectedMet: false,
                expectedOccluded: false
            ),
            Case(
                name: "Direction X beyond negative limit (-0.221)",
                alpha: levelPacket,
                beta: levelPacket,
                uwb: UWBState(distanceMeters: 1.50, direction: Vector3D(x: -0.221, y: 0.0, z: -1.0), isOccluded: false),
                expectedMet: false,
                expectedOccluded: false
            ),
            Case(
                name: "Alpha roll just inside limit (0.54)",
                alpha: TelemetryPacket(pitch: 0.0, roll: 0.54),
                beta: levelPacket,
                uwb: validUWB,
                expectedMet: true,
                expectedOccluded: false
            ),
            Case(
                name: "Alpha roll at exclusive limit (0.55)",
                alpha: TelemetryPacket(pitch: 0.0, roll: 0.55),
                beta: levelPacket,
                uwb: validUWB,
                expectedMet: false,
                expectedOccluded: false
            ),
            Case(
                name: "Beta roll at exclusive negative limit (-0.55)",
                alpha: levelPacket,
                beta: TelemetryPacket(pitch: 0.0, roll: -0.55),
                uwb: validUWB,
                expectedMet: false,
                expectedOccluded: false
            ),
            Case(
                name: "Pitch delta just inside limit (0.54)",
                alpha: TelemetryPacket(pitch: 0.54, roll: 0.0),
                beta: TelemetryPacket(pitch: 0.0, roll: 0.0),
                uwb: validUWB,
                expectedMet: true,
                expectedOccluded: false
            ),
            Case(
                name: "Pitch delta at exclusive limit (0.55)",
                alpha: TelemetryPacket(pitch: 0.55, roll: 0.0),
                beta: TelemetryPacket(pitch: 0.0, roll: 0.0),
                uwb: validUWB,
                expectedMet: false,
                expectedOccluded: false
            )
        ]

        let puzzle = TetherPuzzle()
        for testCase in cases {
            let evaluation = puzzle.evaluate(alpha: testCase.alpha, beta: testCase.beta, uwb: testCase.uwb)
            XCTAssertEqual(evaluation.isConditionMet, testCase.expectedMet, "Failed case: \(testCase.name)")
            XCTAssertEqual(evaluation.isOccluded, testCase.expectedOccluded, "Unexpected occlusion for case: \(testCase.name)")
            XCTAssertGreaterThanOrEqual(evaluation.closeness, 0.0, "Closeness below 0 for case: \(testCase.name)")
            XCTAssertLessThanOrEqual(evaluation.closeness, 1.0, "Closeness above 1 for case: \(testCase.name)")
        }
    }

    // MARK: - EquivalentExchangePuzzle Tests

    func testEquivalentExchangePuzzleMetadata() {
        let puzzle = EquivalentExchangePuzzle()
        XCTAssertEqual(puzzle.id, "equivalent-exchange")
        XCTAssertEqual(puzzle.holdDuration, 1.2, accuracy: 1e-6)
        XCTAssertEqual(puzzle.requiredCapabilities, [.batteryAndPower, .screenAndVolume])
    }

    func testEquivalentExchangePuzzleTableDrivenCases() {
        struct Case {
            let name: String
            let alpha: TelemetryPacket
            let beta: TelemetryPacket
            let expectedMet: Bool
        }

        let validAlpha = TelemetryPacket(isCharging: true, screenBrightness: 0.95)
        let validBeta = TelemetryPacket(isLowPowerMode: true, screenBrightness: 0.10)

        let cases: [Case] = [
            Case(
                name: "Ideal radiant alpha and dim low-power beta",
                alpha: validAlpha,
                beta: validBeta,
                expectedMet: true
            ),
            Case(
                name: "Exact brightness boundaries (alpha 0.85, beta 0.15)",
                alpha: TelemetryPacket(isCharging: true, screenBrightness: 0.85),
                beta: TelemetryPacket(isLowPowerMode: true, screenBrightness: 0.15),
                expectedMet: true
            ),
            Case(
                name: "Alpha brightness just below threshold (0.84)",
                alpha: TelemetryPacket(isCharging: true, screenBrightness: 0.84),
                beta: validBeta,
                expectedMet: false
            ),
            Case(
                name: "Alpha not charging",
                alpha: TelemetryPacket(isCharging: false, screenBrightness: 1.0),
                beta: validBeta,
                expectedMet: false
            ),
            Case(
                name: "Beta brightness just above threshold (0.16)",
                alpha: validAlpha,
                beta: TelemetryPacket(isLowPowerMode: true, screenBrightness: 0.16),
                expectedMet: false
            ),
            Case(
                name: "Beta not in Low Power Mode",
                alpha: validAlpha,
                beta: TelemetryPacket(isLowPowerMode: false, screenBrightness: 0.05),
                expectedMet: false
            ),
            Case(
                name: "Role-swap asymmetry (alpha and beta swapped) fails",
                alpha: validBeta,
                beta: validAlpha,
                expectedMet: false
            )
        ]

        let puzzle = EquivalentExchangePuzzle()
        for testCase in cases {
            let evaluation = puzzle.evaluate(alpha: testCase.alpha, beta: testCase.beta, uwb: .empty)
            XCTAssertEqual(evaluation.isConditionMet, testCase.expectedMet, "Failed case: \(testCase.name)")
            XCTAssertFalse(evaluation.isOccluded, "EquivalentExchangePuzzle should not report occlusion")
            XCTAssertGreaterThanOrEqual(evaluation.closeness, 0.0, "Closeness below 0 for case: \(testCase.name)")
            XCTAssertLessThanOrEqual(evaluation.closeness, 1.0, "Closeness above 1 for case: \(testCase.name)")
        }
    }

    // MARK: - BlindAndLoudPuzzle Tests

    func testBlindAndLoudPuzzleMetadata() {
        let puzzle = BlindAndLoudPuzzle()
        XCTAssertEqual(puzzle.id, "blind-and-loud")
        XCTAssertEqual(puzzle.holdDuration, 2.0, accuracy: 1e-6)
        XCTAssertEqual(puzzle.requiredCapabilities, [.proximity, .microphone, .motion])
    }

    func testBlindAndLoudPuzzleTableDrivenCases() {
        struct Case {
            let name: String
            let alpha: TelemetryPacket
            let beta: TelemetryPacket
            let expectedMet: Bool
        }

        let validAlpha = TelemetryPacket(gravityZ: 1.0, isProximityCovered: true)
        let validBeta = TelemetryPacket(micDecibels: -10.0)

        let cases: [Case] = [
            Case(
                name: "Ideal face-down covered alpha and loud beta",
                alpha: validAlpha,
                beta: validBeta,
                expectedMet: true
            ),
            Case(
                name: "Exact microphone threshold (-18.0 dBFS)",
                alpha: validAlpha,
                beta: TelemetryPacket(micDecibels: -18.0),
                expectedMet: true
            ),
            Case(
                name: "Microphone just below threshold (-18.1 dBFS)",
                alpha: validAlpha,
                beta: TelemetryPacket(micDecibels: -18.1),
                expectedMet: false
            ),
            Case(
                name: "Alpha face-up (gravityZ -1.0) with proximity covered fails",
                alpha: TelemetryPacket(roll: 0.0, gravityZ: -1.0, isProximityCovered: true),
                beta: validBeta,
                expectedMet: false
            ),
            Case(
                name: "Alpha face-down at exact gravityZ boundary (0.65)",
                alpha: TelemetryPacket(roll: 0.0, gravityZ: 0.65, isProximityCovered: true),
                beta: validBeta,
                expectedMet: true
            ),
            Case(
                name: "Alpha face-down via roll boundary (2.3 rad)",
                alpha: TelemetryPacket(roll: 2.3, gravityZ: 0.0, isProximityCovered: true),
                beta: validBeta,
                expectedMet: true
            ),
            Case(
                name: "Alpha face-down but proximity uncovered fails",
                alpha: TelemetryPacket(gravityZ: 1.0, isProximityCovered: false),
                beta: validBeta,
                expectedMet: false
            ),
            Case(
                name: "Role-swap asymmetry (beta face-down, alpha loud) fails",
                alpha: validBeta,
                beta: validAlpha,
                expectedMet: false
            )
        ]

        let puzzle = BlindAndLoudPuzzle()
        for testCase in cases {
            let evaluation = puzzle.evaluate(alpha: testCase.alpha, beta: testCase.beta, uwb: .empty)
            XCTAssertEqual(evaluation.isConditionMet, testCase.expectedMet, "Failed case: \(testCase.name)")
            XCTAssertFalse(evaluation.isOccluded, "BlindAndLoudPuzzle should not report occlusion")
            XCTAssertGreaterThanOrEqual(evaluation.closeness, 0.0, "Closeness below 0 for case: \(testCase.name)")
            XCTAssertLessThanOrEqual(evaluation.closeness, 1.0, "Closeness above 1 for case: \(testCase.name)")
        }
    }

    // MARK: - ContrastSoloPuzzle Tests

    func testContrastSoloPuzzleMetadataAndBoundaries() {
        let puzzle = ContrastSoloPuzzle()
        XCTAssertEqual(puzzle.id, "solo-contrast")
        XCTAssertEqual(puzzle.mode, .solo)
        XCTAssertEqual(puzzle.holdDuration, 1.0, accuracy: 1e-6)
        XCTAssertEqual(puzzle.requiredCapabilities, [.screenAndVolume])

        struct Case {
            let name: String
            let brightness: Float
            let volume: Float
            let expectedMet: Bool
        }

        let cases: [Case] = [
            Case(name: "Exact boundaries (brightness 0.15, volume 0.85)", brightness: 0.15, volume: 0.85, expectedMet: true),
            Case(name: "Zero brightness and full volume", brightness: 0.0, volume: 1.0, expectedMet: true),
            Case(name: "Brightness just above threshold (0.16)", brightness: 0.16, volume: 0.95, expectedMet: false),
            Case(name: "Volume just below threshold (0.84)", brightness: 0.05, volume: 0.84, expectedMet: false),
            Case(name: "Inverted bright screen and silent volume fails", brightness: 1.0, volume: 0.0, expectedMet: false)
        ]

        for testCase in cases {
            let packet = TelemetryPacket(screenBrightness: testCase.brightness, outputVolume: testCase.volume)
            let evaluation = puzzle.evaluate(alpha: packet, beta: packet, uwb: .empty)
            XCTAssertEqual(evaluation.isConditionMet, testCase.expectedMet, "Failed case: \(testCase.name)")
            XCTAssertFalse(evaluation.isOccluded)
            XCTAssertGreaterThanOrEqual(evaluation.closeness, 0.0)
            XCTAssertLessThanOrEqual(evaluation.closeness, 1.0)
        }
    }

    // MARK: - StillnessSoloPuzzle Tests

    func testStillnessSoloPuzzleMetadataAndBoundaries() {
        let puzzle = StillnessSoloPuzzle()
        XCTAssertEqual(puzzle.id, "solo-stillness")
        XCTAssertEqual(puzzle.mode, .solo)
        XCTAssertEqual(puzzle.holdDuration, 1.8, accuracy: 1e-6)
        XCTAssertEqual(puzzle.requiredCapabilities, [.proximity, .motion])

        struct Case {
            let name: String
            let covered: Bool
            let gravityZ: Double
            let accel: Double
            let expectedMet: Bool
        }

        let cases: [Case] = [
            Case(name: "Face-down, covered, dead still", covered: true, gravityZ: 1.0, accel: 0.01, expectedMet: true),
            Case(name: "Just below acceleration threshold (0.059)", covered: true, gravityZ: 0.65, accel: 0.059, expectedMet: true),
            Case(name: "At exclusive acceleration limit (0.06)", covered: true, gravityZ: 1.0, accel: 0.06, expectedMet: false),
            Case(name: "Moving while face-down fails", covered: true, gravityZ: 1.0, accel: 0.25, expectedMet: false),
            Case(name: "Face-up while covered and still fails", covered: true, gravityZ: -1.0, accel: 0.01, expectedMet: false),
            Case(name: "Face-down and still but uncovered fails", covered: false, gravityZ: 1.0, accel: 0.01, expectedMet: false)
        ]

        for testCase in cases {
            let packet = TelemetryPacket(
                userAccelerationMagnitude: testCase.accel,
                gravityZ: testCase.gravityZ,
                isProximityCovered: testCase.covered
            )
            let evaluation = puzzle.evaluate(alpha: packet, beta: packet, uwb: .empty)
            XCTAssertEqual(evaluation.isConditionMet, testCase.expectedMet, "Failed case: \(testCase.name)")
            XCTAssertFalse(evaluation.isOccluded)
            XCTAssertGreaterThanOrEqual(evaluation.closeness, 0.0)
            XCTAssertLessThanOrEqual(evaluation.closeness, 1.0)
        }
    }

    // MARK: - PolaritySoloPuzzle Tests

    func testPolaritySoloPuzzleMetadataAndBoundaries() {
        let puzzle = PolaritySoloPuzzle()
        XCTAssertEqual(puzzle.id, "solo-polarity")
        XCTAssertEqual(puzzle.mode, .solo)
        XCTAssertEqual(puzzle.holdDuration, 1.2, accuracy: 1e-6)
        XCTAssertEqual(puzzle.requiredCapabilities, [.magnetometer])

        struct Case {
            let name: String
            let microTesla: Double
            let expectedMet: Bool
        }

        let cases: [Case] = [
            Case(name: "Earth baseline (~50 uT) fails", microTesla: 50.0, expectedMet: false),
            Case(name: "Just below threshold (119.9 uT) fails", microTesla: 119.9, expectedMet: false),
            Case(name: "Exact threshold (120.0 uT) passes", microTesla: 120.0, expectedMet: true),
            Case(name: "Strong MagSafe magnet (220 uT) passes", microTesla: 220.0, expectedMet: true)
        ]

        for testCase in cases {
            let packet = TelemetryPacket(magneticFieldMicroTesla: testCase.microTesla)
            let evaluation = puzzle.evaluate(alpha: packet, beta: packet, uwb: .empty)
            XCTAssertEqual(evaluation.isConditionMet, testCase.expectedMet, "Failed case: \(testCase.name)")
            XCTAssertFalse(evaluation.isOccluded)
            XCTAssertGreaterThanOrEqual(evaluation.closeness, 0.0)
            XCTAssertLessThanOrEqual(evaluation.closeness, 1.0)
        }
    }
}
