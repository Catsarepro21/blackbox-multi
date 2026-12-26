import XCTest
import SwiftUI
@testable import BlackboxMulti

final class FlightTests: XCTestCase {
    func testOnlyDeliberateExits() {
        func pull(_ x: CGFloat, _ y: CGFloat, edge: CGFloat = 120) -> CGFloat {
            OrbitExit.pull(startX: edge, translation: CGSize(width: x, height: y))
        }
        XCTAssertEqual(pull(140, 10), 0)
        XCTAssertEqual(pull(80, 110), 0)
        XCTAssertEqual(pull(-100, 0, edge: 15), 0)
        XCTAssertEqual(pull(0, -140), 0)
        XCTAssertEqual(pull(0, 105), 1)
        XCTAssertGreaterThan(pull(0, 106), 1)
        XCTAssertGreaterThan(pull(66, 0, edge: 14), 1)
        XCTAssertEqual(OrbitExit.pinch(1.4), 0)
        XCTAssertGreaterThan(OrbitExit.pinch(0.70), 1)
        XCTAssertLessThan(OrbitExit.pinch(0.75), 1)
    }

    func testReversiblePull() {
        XCTAssertEqual(OrbitExit.preview(0), 0)
        XCTAssertLessThan(OrbitExit.preview(0.5), OrbitExit.preview(1))
        XCTAssertLessThan(OrbitExit.preview(100), 0.56)
    }
}
