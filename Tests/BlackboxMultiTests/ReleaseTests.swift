import XCTest
@testable import BlackboxMulti

final class ReleaseTests: XCTestCase {
    func testSharedPacketsOmitLocalAndStaleReadings() {
        var input = TelemetryPacket(senderID: "A", timestamp: 101, pitch: 0.7, relativeAltitudeMeters: 4,
                                    micDecibels: -17, isProximityCovered: true, batteryLevel: 0.21,
                                    isCharging: true, screenBrightness: 0.7, outputVolume: 0.31,
                                    didTakeScreenshot: true, isScreenCaptured: true, isLockedOrBackgrounded: true)
        input.roundID = UUID()
        input.settingsStep = 2
        let m = input.shared(for: .motion)
        XCTAssertEqual(m.roundID, input.roundID)
        XCTAssertEqual(m.timestamp, 101)
        XCTAssertEqual(m.pitch, input.pitch)
        XCTAssertEqual(m.micDecibels, -120)
        XCTAssertEqual(m.screenBrightness, 0.5)
        XCTAssertEqual(m.relativeAltitudeMeters, 0)
        XCTAssertFalse(m.isProximityCovered)
        XCTAssertFalse(m.isCharging)
        let full = input.shared(for: .all)
        XCTAssertEqual(full.batteryLevel, 1)
        XCTAssertFalse(full.isScreenCaptured)
        XCTAssertFalse(full.isLockedOrBackgrounded)
        XCTAssertEqual(full.settingsStep, 0)
        XCTAssertTrue(full.didTakeScreenshot)
        XCTAssertEqual(full.micDecibels, -17)
        input.inputReady = false
        XCTAssertEqual(input.shared(for: .microphone).micDecibels, -120)
    }

    func testFieldSensorRoles() throws {
        let night = try XCTUnwrap(PuzzleRegistry.puzzle(for: "night-watch"))
        XCTAssertEqual(night.requiredCapabilities(for: .alpha), .proximity)
        XCTAssertEqual(night.requiredCapabilities(for: .beta), [.screenAndVolume,.batteryAndPower])
        for puzzle in PuzzleRegistry.coopPuzzles {
            let a = puzzle.requiredCapabilities(for: .alpha)
            let b = puzzle.requiredCapabilities(for: .beta)
            XCTAssertEqual(a.union(b), puzzle.requiredCapabilities, puzzle.id)
        }
    }

    func testEveryLiveMapMatchesItsRegistryAndHasReachableStars() {
        var seen = Set<String>()
        for duo in [false,true] {
            for nova in [false,true] {
                let sky = Orbit.layout(duo, nova: nova)
                XCTAssertEqual(sky.levels.map(\.id), sky.graph.nodes.map(\.id))
                for node in sky.graph.nodes {
                    XCTAssertTrue(seen.insert(node.id).inserted)
                    XCTAssertTrue(sky.graph.worldBounds.contains(node.position))
                    XCTAssertNotNil(sky.byID[node.id])
                    XCTAssertEqual(sky.tints[node.id], node.accent)
                }
            }
        }
        XCTAssertEqual(seen, Set(PuzzleRegistry.all.map(\.id)))
    }
}
