import XCTest
@testable import BlackboxMulti

final class ZenithTests: XCTestCase {
    func testUnlockIgnoresUnknownIDsAndAllowsSoloOnly() {
        var ids = Set(PuzzleRegistry.soloPuzzles.prefix(17).map(\.id))
        ids.insert("obsolete")
        XCTAssertFalse(Zenith.unlocked(ids))
        ids.insert(PuzzleRegistry.soloPuzzles[17].id)
        XCTAssertTrue(Zenith.unlocked(ids))
    }

    func testFinaleBothBrightnessDirections() {
        for start: Float in [0, 0.5, 0.65, 1] {
            var z = Zenith()
            let target: Float = start > 0.5 ? 0.23 : 0.77
            func hold(_ t: TelemetryPacket) {
                for _ in 0..<12 { z.sample(t, dt: 0.05) }
            }
            hold(.init(screenBrightness: start))
            XCTAssertEqual(z.stage, 0)
            hold(.init(roll: 0.55, screenBrightness: start))
            XCTAssertEqual(z.stage, 1)
            hold(.init(pitch: 0.78, screenBrightness: start))
            XCTAssertEqual(z.stage, 2)
            hold(.init(screenBrightness: target))
            XCTAssertEqual(z.stage, 3)
            hold(.init(gravityZ: 1, screenBrightness: start))
            XCTAssertFalse(z.finished)
            hold(.init(screenBrightness: start))
            XCTAssertTrue(z.finished)
        }
    }

    func testInterruptionAndSlowTicksDoNotGrantAlignment() {
        var z = Zenith()
        let t = TelemetryPacket(roll: 0.55)
        z.sample(t, dt: 50)
        XCTAssertEqual(z.stage, 0)
        z.interrupt()
        XCTAssertEqual(z.progress, 0)
        z.sample(t, dt: 0.1)
        z.sample(.init(), dt: 0.1)
        XCTAssertEqual(z.progress, 0)
    }

    @MainActor func testFinalePersistsAndResetsWithPuzzleSave() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        func load() -> PuzzleEngine { PuzzleEngine(userDefaults: defaults, startHardwareLoop: false) }
        let empty = load()
        empty.finishZenith()
        XCTAssertFalse(empty.zenithComplete)
        defaults.set(PuzzleRegistry.soloPuzzles.prefix(18).map(\.id), forKey: PuzzleEngine.solvedIDsKey)
        let engine = load()
        XCTAssertEqual(engine.knownSolveCount, 18)
        engine.finishZenith()
        let reopened = load()
        XCTAssertTrue(reopened.zenithComplete)
        reopened.resetSolvedProgress()
        let reset = load()
        XCTAssertFalse(reset.zenithComplete)
        XCTAssertFalse(reset.canOpenZenith)
        XCTAssertTrue(reset.solvedIDs.isEmpty)
    }
}
