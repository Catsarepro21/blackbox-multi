import XCTest
import SwiftUI
import UIKit
@testable import BlackboxMulti

final class OrbitTests: XCTestCase {
    func testEveryPreferenceSequence() {
        let base = PreferenceSample(dark: false, type: .large, power: false, light: 0.5, volume: 0.5)
        let dark = PreferenceSample(dark: true, type: .large, power: false, light: 0.5, volume: 0.5)
        let larger = PreferenceSample(dark: false, type: .xLarge, power: false, light: 0.5, volume: 0.5)
        let power = PreferenceSample(dark: false, type: .large, power: true, light: 0.5, volume: 0.5)
        let dim = PreferenceSample(dark: true, type: .large, power: false, light: 0.1, volume: 0.5)
        let bright = PreferenceSample(dark: false, type: .large, power: false, light: 0.9, volume: 0.5)
        let mute = PreferenceSample(dark: false, type: .large, power: false, light: 0.5, volume: 0)
        let low = PreferenceSample(dark: false, type: .large, power: false, light: 0.5, volume: 0.065)
        let solutions: [SettingsPuzzle: [PreferenceSample]] = [
            .phase: [dark, base], .scale: [larger, base], .reserve: [power, base],
            .horizon: [dim, bright, base], .hush: [mute, low, mute], .twilight: [dark, dim, bright]
        ]
        for puzzle in SettingsPuzzle.allCases {
            var run = PreferenceRun(origin: base)
            var packet = TelemetryPacket()
            for _ in 0..<10 { run.sample(base, for: puzzle, dt: 0.1) }
            XCTAssertEqual(run.step, 0)
            for (index, sample) in (solutions[puzzle] ?? []).enumerated() {
                run.sample(sample, for: puzzle, dt: 0.1)
                XCTAssertEqual(run.step, index)
                run.sample(sample, for: puzzle, dt: 0.1)
                XCTAssertEqual(run.step, index + 1)
                packet.settingsStep = run.step
                XCTAssertEqual(puzzle.evaluate(alpha: packet, beta: packet, uwb: .empty).isConditionMet,
                               run.step == puzzle.symbols.count)
            }
            XCTAssertEqual(run.step, puzzle.symbols.count)
        }
    }

    @MainActor
    func testMapCoverageAndTapSpacing() {
        for duo in [false, true] {
            let items = Orbit.levels(duo)
            XCTAssertEqual(Set(items.map(\.id)), Set(PuzzleRegistry.all.filter { ($0.mode == .coop) == duo }.map(\.id)))
            let points = items.indices.map { GridView.point($0, width: 320, height: 192) }
            for (i, p) in points.enumerated() {
                XCTAssertTrue((28...292).contains(p.x))
                XCTAssertGreaterThanOrEqual(p.y, 28)
                for q in points.prefix(i) {
                    XCTAssertGreaterThan(hypot(p.x - q.x, p.y - q.y), 56)
                }
            }
        }
    }

    @MainActor
    func testMapAndSettingsScreensRenderAtPhoneSize() throws {
        let engine = PuzzleEngine(supportsUWB: false, startHardwareLoop: false)
        let views = [AnyView(GridView(engine: engine)),
                     AnyView(LevelScreen(engine: engine, puzzle: SettingsPuzzle.horizon))]
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 390, height: 790)
        defer {
            window.isHidden = true
            window.rootViewController = nil
        }
        for view in views {
            let host = UIHostingController(rootView: view.background(Orbit.void))
            window.rootViewController = host
            window.isHidden = false
            window.layoutIfNeeded()
            let surface = try XCTUnwrap(host.view)
            surface.layoutIfNeeded()
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            format.preferredRange = .standard
            let output = UIGraphicsImageRenderer(bounds: surface.bounds, format: format).image { _ in
                surface.drawHierarchy(in: surface.bounds, afterScreenUpdates: true)
            }
            let bitmap = try XCTUnwrap(output.cgImage)
            let bytes = try XCTUnwrap(bitmap.dataProvider?.data)
            let pixels = try XCTUnwrap(CFDataGetBytePtr(bytes))
            // SwiftUI can draw directly into its host. Inspect visible pixels instead of private subviews.
            let stride = bitmap.bitsPerPixel / 8
            var colors = Set<UInt32>()
            for y in 0..<bitmap.height {
                for x in 0..<bitmap.width {
                    let i = y * bitmap.bytesPerRow + x * stride
                    let color = UInt32(pixels[i]) << 16 | UInt32(pixels[i + 1]) << 8 | UInt32(pixels[i + 2])
                    colors.insert(color)
                    if colors.count > 32 { break }
                }
                if colors.count > 32 { break }
            }
            XCTAssertGreaterThan(colors.count, 32, "Expected a rendered puzzle or constellation")
        }
    }

    func testAutomaticLinkRequiresOneDistinctCandidate() {
        XCTAssertNil(HostElection.match(localID: "A", remoteID: "B", candidates: []))
        XCTAssertNil(HostElection.match(localID: "A", remoteID: "B", candidates: ["B", "C"]))
        XCTAssertNil(HostElection.match(localID: "A", remoteID: "B", candidates: ["C"]))
        XCTAssertNil(HostElection.match(localID: "A", remoteID: "A", candidates: ["A"]))
        XCTAssertEqual(HostElection.match(localID: "A", remoteID: "B", candidates: ["B"]), .alpha)
        XCTAssertEqual(HostElection.match(localID: "B", remoteID: "A", candidates: ["A"]), .beta)
    }

    @MainActor
    func testLeavingTogetherStopsDiscoveryAndClearsRound() {
        let engine = PuzzleEngine(supportsUWB: false, startHardwareLoop: false)
        XCTAssertFalse(engine.exploringTogether)
        engine.exploreTogether()
        XCTAssertTrue(engine.exploringTogether)
        engine.chooseStar("mirror")
        XCTAssertNil(engine.activePuzzleID)
        engine.connectionState = .connected
        engine.chooseStar("mirror")
        XCTAssertEqual(engine.activePuzzleID, "mirror")
        engine.stopPairing()
        XCTAssertNil(engine.activePuzzleID)
        XCTAssertEqual(engine.connectionState, .idle)
        XCTAssertFalse(engine.exploringTogether)
    }
}
