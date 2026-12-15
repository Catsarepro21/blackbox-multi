import XCTest
@testable import BlackboxMulti

final class EMAFilterTests: XCTestCase {
    func testFirstSampleReturnsExactInputWithNoColdStartBias() {
        var filter = EMAFilter(alpha: 0.25)
        XCTAssertNil(filter.value)

        let first = filter.update(with: 1.75)
        XCTAssertEqual(first, 1.75, accuracy: 1e-6)
        XCTAssertEqual(filter.value ?? .nan, 1.75, accuracy: 1e-6)

        var negativeFilter = EMAFilter(alpha: 0.25)
        let negativeFirst = negativeFilter.update(with: -18.5)
        XCTAssertEqual(negativeFirst, -18.5, accuracy: 1e-6)
        XCTAssertEqual(negativeFilter.value ?? .nan, -18.5, accuracy: 1e-6)
    }

    func testStepResponseMathWithAlpha025() {
        var filter = EMAFilter(alpha: 0.25)

        let s0 = filter.update(with: 1.0)
        XCTAssertEqual(s0, 1.0, accuracy: 1e-6)

        let s1 = filter.update(with: 2.0)
        XCTAssertEqual(s1, 1.25, accuracy: 1e-6)

        let s2 = filter.update(with: 2.0)
        XCTAssertEqual(s2, 1.4375, accuracy: 1e-6)

        let s3 = filter.update(with: 2.0)
        XCTAssertEqual(s3, 1.578125, accuracy: 1e-6)
        XCTAssertEqual(filter.value ?? .nan, 1.578125, accuracy: 1e-6)
    }

    func testJitterSpikeDamping() {
        var filter = EMAFilter(alpha: 0.25)
        _ = filter.update(with: 1.5)

        // Single +4.0 outlier spike should only move the filtered value by 0.25 * 4.0 = 1.0
        let spiked = filter.update(with: 5.5)
        XCTAssertEqual(spiked, 2.5, accuracy: 1e-6)

        // Returning to baseline immediately pulls the estimate back down
        let recovered = filter.update(with: 1.5)
        XCTAssertEqual(recovered, 2.25, accuracy: 1e-6)
    }

    func testResetClearsValueAndInitializesFresh() {
        var filter = EMAFilter(alpha: 0.25)
        _ = filter.update(with: 10.0)
        _ = filter.update(with: 20.0)
        XCTAssertNotNil(filter.value)

        filter.reset()
        XCTAssertNil(filter.value)

        let fresh = filter.update(with: 3.25)
        XCTAssertEqual(fresh, 3.25, accuracy: 1e-6)
        XCTAssertEqual(filter.value ?? .nan, 3.25, accuracy: 1e-6)
    }

    func testEMAVector3DFilterSmoothsAxesIndependently() {
        var filter = EMAVector3DFilter(alpha: 0.25)
        XCTAssertNil(filter.value)

        let first = filter.update(with: Vector3D(x: 1.0, y: -2.0, z: 4.0))
        XCTAssertEqual(first.x, 1.0, accuracy: 1e-6)
        XCTAssertEqual(first.y, -2.0, accuracy: 1e-6)
        XCTAssertEqual(first.z, 4.0, accuracy: 1e-6)

        // x: 1.0 + 0.25 * (5.0 - 1.0) = 2.0
        // y: -2.0 + 0.25 * (2.0 - (-2.0)) = -1.0
        // z: 4.0 + 0.25 * (0.0 - 4.0) = 3.0
        let second = filter.update(with: Vector3D(x: 5.0, y: 2.0, z: 0.0))
        XCTAssertEqual(second.x, 2.0, accuracy: 1e-6)
        XCTAssertEqual(second.y, -1.0, accuracy: 1e-6)
        XCTAssertEqual(second.z, 3.0, accuracy: 1e-6)

        // Step only X while holding Y and Z constant at their current values
        let third = filter.update(with: Vector3D(x: 6.0, y: -1.0, z: 3.0))
        XCTAssertEqual(third.x, 3.0, accuracy: 1e-6)
        XCTAssertEqual(third.y, -1.0, accuracy: 1e-6)
        XCTAssertEqual(third.z, 3.0, accuracy: 1e-6)

        filter.reset()
        XCTAssertNil(filter.value)

        let fresh = filter.update(with: Vector3D(x: -0.5, y: 0.25, z: -1.0))
        XCTAssertEqual(fresh.x, -0.5, accuracy: 1e-6)
        XCTAssertEqual(fresh.y, 0.25, accuracy: 1e-6)
        XCTAssertEqual(fresh.z, -1.0, accuracy: 1e-6)
    }
}
