import XCTest
@testable import BlackboxMulti

final class OrbitUpdateTests: XCTestCase {
    private func feed(bundle: String = OrbitRelease.bundle, url: String = OrbitRelease.base + String(repeating: "a", count: 40) + "/Orbit.ipa") -> Data {
        Data("""
        {"apps":[{"bundleIdentifier":"\(bundle)","versions":[{"version":"1.1.42","buildVersion":"42","downloadURL":"\(url)"}]}]}
        """.utf8)
    }

    func testOnlyAdvertiseNewerBuilds() {
        XCTAssertEqual(OrbitRelease.newer(in: feed(), installed: 41)?.version, "1.1.42")
        for n in [0, 42, 43] { XCTAssertNil(OrbitRelease.newer(in: feed(), installed: n)) }
    }

    func testRejectUnknownSources() {
        XCTAssertNil(OrbitRelease.newer(in: feed(bundle: "other"), installed: 1))
        XCTAssertNil(OrbitRelease.newer(in: feed(url: "https://example.com/Orbit.ipa"), installed: 1))
        XCTAssertNil(OrbitRelease.newer(in: feed(url: OrbitRelease.base + "main/Orbit.ipa"), installed: 1))
        XCTAssertNil(OrbitRelease.newer(in: Data(), installed: 1))
    }
}
