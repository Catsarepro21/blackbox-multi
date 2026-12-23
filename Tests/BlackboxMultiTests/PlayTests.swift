import XCTest
@testable import BlackboxMulti

final class PlayTests: XCTestCase {
    func testZoomFollowsMovingMidpoint() {
        let size = CGSize(width: 400, height: 800)
        let camera = SkyGeometry.camera(CGPoint(x: 100, y: -40), viewport: size,
                                        from: CGPoint(x: 250, y: 380), to: CGPoint(x: 290, y: 430),
                                        oldZoom: 0.5, newZoom: 1.5)
        XCTAssertEqual(camera.x, 140, accuracy: 0.001)
        XCTAssertEqual(camera.y, -100, accuracy: 0.001)
    }

    func testNearestStarAndEmptySpace() {
        let stars = [CGPoint.zero, CGPoint(x: 20, y: 0)]
        XCTAssertEqual(SkyGeometry.nearest(CGPoint(x: 16, y: 0), stars: stars), 1)
        XCTAssertEqual(SkyGeometry.nearest(CGPoint(x: 6, y: 0), stars: stars), 0)
        XCTAssertNil(SkyGeometry.nearest(CGPoint(x: 55, y: 0), stars: stars))
    }

    private func play(_ id: String, _ samples: [TelemetryPacket]) throws -> [Bool] {
        let puzzle = try XCTUnwrap(FieldPuzzle.levels.first { $0.id == id })
        var state = PuzzleSessionState()
        return samples.map { a in
            puzzle.step(alpha: a, beta: a, uwb: .empty, deltaTime: 0.1, state: &state).isConditionMet
        }
    }

    func testCometRequiresPullReleaseAndFlight() throws {
        let right = TelemetryPacket(roll: 0.6)
        let path = [right, TelemetryPacket(roll: -0.6), right] + Array(repeating: TelemetryPacket(), count: 6)
        let results = try play("port", path)
        XCTAssertFalse(results.prefix(7).contains(true))
        XCTAssertEqual(results.last, true)
    }

    func testKeystoneNeedsDistinctStarsInEitherOrder() throws {
        let a = TelemetryPacket(pitch: 0.5, roll: -0.5)
        let b = TelemetryPacket(pitch: 0.5, roll: 0.5)
        let c = TelemetryPacket(pitch: -0.26)
        for path in [[a,a,b,c],[c,c,b,a],[b,b,a,c]] {
            XCTAssertEqual(try play("keystone", path), [false,false,false,true])
        }
    }

    func testEclipseNeedsReveal() throws {
        let covered = TelemetryPacket(pitch: 1.35, isProximityCovered: true)
        XCTAssertEqual(try play("eclipse", [.init(),covered,covered,covered,.init()]), [false,false,false,false,true])
    }

    func testBlackoutRequiresSilentDawn() throws {
        let dark = TelemetryPacket(screenBrightness: 0.05, outputVolume: 0)
        let dawn = TelemetryPacket(screenBrightness: 0.5, outputVolume: 0)
        let noisy = TelemetryPacket(screenBrightness: 0.6, outputVolume: 0.3)
        XCTAssertEqual(try play("blackout", [dawn,dark,dark,noisy,dawn]), [false,false,false,false,true])
    }
}
