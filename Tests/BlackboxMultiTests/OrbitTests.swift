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
        let views = [AnyView(GridView(engine: engine, pair: {})),
                     AnyView(LevelScreen(engine: engine, puzzle: SettingsPuzzle.horizon))]
        for view in views {
            let host = UIHostingController(rootView: view)
            let surface = try XCTUnwrap(host.view)
            surface.frame = CGRect(x: 0, y: 0, width: 390, height: 790)
            surface.setNeedsLayout()
            surface.layoutIfNeeded()
            let output = UIGraphicsImageRenderer(bounds: surface.bounds).image { context in
                surface.layer.render(in: context.cgContext)
            }
            XCTAssertEqual(output.size, surface.bounds.size)
            XCTAssertFalse(surface.subviews.isEmpty && surface.layer.sublayers == nil)
        }
    }
}
