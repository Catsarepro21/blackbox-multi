import XCTest
import SwiftUI
@testable import BlackboxMulti

final class DiscoveryTests: XCTestCase {
    func testCoverageAcrossRolesAndStages() {
        XCTAssertEqual(PuzzleRegistry.all.count, 141)
        XCTAssertEqual(Orbit.soloOrder.count, 90)
        XCTAssertEqual(Orbit.duoOrder.count, 51)
        for duo in [true,false] {
            let ordered = duo ? Orbit.duoOrder : Orbit.soloOrder
            XCTAssertEqual(Orbit.levels(duo).map(\.id), ordered)
            XCTAssertEqual(Set(ordered).count, ordered.count)
            for p in Orbit.levels(duo) {
                XCTAssertEqual(p.mode, duo ? .coop : .solo)
                for role in (duo ? [PlayerRole.alpha, .beta] : [.alpha]) {
                    let count = (p as? SettingsPuzzle)?.symbols.count ?? p.stageCount
                    for stage in 0..<count {
                        var a = TelemetryPacket()
                        a.settingsStep = stage
                        let input = DiscoveryInput(a: a, b: TelemetryPacket(), role: role,
                                                   state: PuzzleSessionState(stage: stage), uwb: .empty)
                        let cues = input.cues(for: p)
                        XCTAssertFalse(cues.isEmpty, p.id)
                        XCTAssertLessThanOrEqual(cues.count, 4, p.id)
                        for cue in cues {
                            XCTAssertTrue((0...1).contains(cue.value))
                            XCTAssertTrue((0...1).contains(cue.midpoint))
                            XCTAssertNotNil(UIImage(systemName: cue.icon), cue.icon)
                            XCTAssertNotNil(UIImage(systemName: cue.action), cue.action)
                        }
                    }
                }
            }
        }
    }

    func testGuidanceThresholds() {
        XCTAssertEqual([0.0, 19.9, 20, 59, 60, 119, 120].map(DiscoveryCue.tier), [0,0,1,1,2,2,3])
    }

    func testRolesReceiveOppositeGoalsAndSwap() {
        let p = KineticCoopPuzzle(mechanic: .lightWave)
        for role in [PlayerRole.alpha, .beta] {
            let input = DiscoveryInput(a: TelemetryPacket(screenBrightness: 0.9),
                                       b: TelemetryPacket(screenBrightness: 0.05), role: role,
                                       state: PuzzleSessionState(), uwb: .empty)
            XCTAssertEqual(input.cues(for: p).first?.aligned, true)
            let reversed = DiscoveryInput(a: input.a, b: input.b, role: role,
                                          state: PuzzleSessionState(stage: 2), uwb: .empty)
            XCTAssertEqual(reversed.cues(for: p).first?.aligned, false)
        }
    }

    func testShortLongShortHasNoDeadZone() {
        let p = KineticSoloPuzzle(mechanic: .morseDash)
        var state = PuzzleSessionState()
        for ticks in [5,6,5] {
            for _ in 0..<ticks {
                _ = p.step(alpha: TelemetryPacket(isProximityCovered: true), beta: TelemetryPacket(), uwb: .empty, deltaTime: 0.1, state: &state)
            }
            _ = p.step(alpha: TelemetryPacket(), beta: TelemetryPacket(), uwb: .empty, deltaTime: 0.1, state: &state)
        }
        XCTAssertEqual(state.stage, 3)
    }
}
