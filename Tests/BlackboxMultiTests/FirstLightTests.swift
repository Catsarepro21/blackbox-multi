import XCTest
@testable import BlackboxMulti

final class FirstLightTests: XCTestCase {
    func testOneCatchIsNeverEnoughInEitherDirection() {
        for direction in [-1.0,1.0] {
            var run = FirstLight()
            run.sample(TelemetryPacket(roll:.nan))
            run.sample(TelemetryPacket(roll:.pi))
            XCTAssertEqual(run.count,0)
            for _ in 0..<15 { run.sample(TelemetryPacket(roll:direction*0.58)) }
            XCTAssertEqual(run.count,1)
            XCTAssertFalse(run.complete)
            run.sample(TelemetryPacket())
            run.sample(TelemetryPacket(roll:-direction*0.57))
            XCTAssertTrue(run.complete)
        }
    }

    func testDragOwnsTheKeyUntilReleaseAndOnlyNewTeethTick() {
        var run = FirstLight()
        run.drag(42)
        XCTAssertEqual(run.feedback,1)
        for _ in 0..<10 { run.drag(30); run.drag(44) }
        XCTAssertEqual(run.feedback,1)
        run.drag(106)
        run.sample(TelemetryPacket(roll:-1))
        XCTAssertEqual(run.position,1)
        XCTAssertFalse(run.complete)
        run.release()
        run.drag(-106)
        XCTAssertTrue(run.complete)
    }

    @MainActor func testFirstLaunchAwardsOneRealStarAndAllowsLeaving() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName:suite))
        defer { defaults.removePersistentDomain(forName:suite) }
        let engine = PuzzleEngine(userDefaults:defaults,startHardwareLoop:false)
        engine.beginFirstLight()
        XCTAssertTrue(engine.isOpening)
        XCTAssertEqual(engine.activePuzzleID,"keyhole")
        engine.exitPuzzle()
        XCTAssertTrue(engine.solvedIDs.isEmpty)
        XCTAssertFalse(engine.welcomeStar)
        engine.beginFirstLight()
        XCTAssertNil(engine.activePuzzleID)
        engine.resetOnboarding()
        engine.beginFirstLight()
        engine.outside.lock.drag(-110)
        engine.tick(deltaTime:0.1)
        XCTAssertFalse(engine.isSolved)
        engine.outside.lock.drag(110)
        engine.tick(deltaTime:0.1)
        XCTAssertTrue(engine.isSolved)
        engine.exitPuzzle()
        XCTAssertTrue(engine.welcomeStar)
        let player = PuzzleEngine(userDefaults:defaults,startHardwareLoop:false)
        player.beginFirstLight()
        XCTAssertNil(player.activePuzzleID)
        XCTAssertEqual(player.solvedIDs,["keyhole"])
        player.beginFirstLight(replay:true)
        XCTAssertEqual(player.outside.lock.count,0)
        XCTAssertFalse(player.isOpening)
        XCTAssertEqual(player.solvedIDs,["keyhole"])
    }

    @MainActor func testUpgradeSkipAndReplayPreserveStars() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName:suite))
        defer { defaults.removePersistentDomain(forName:suite) }
        defaults.set(true,forKey:PuzzleEngine.onboardedKey)
        defaults.set(["kite","gravity-well"],forKey:PuzzleEngine.solvedIDsKey)
        let player = PuzzleEngine(userDefaults:defaults,startHardwareLoop:false)
        XCTAssertTrue(player.isOnboarded)
        player.completeOnboarding(skipped:true)
        XCTAssertFalse(player.welcomeStar)
        let reloaded = PuzzleEngine(userDefaults:defaults,startHardwareLoop:false)
        XCTAssertTrue(reloaded.isOnboarded)
        reloaded.beginFirstLight(replay:true)
        XCTAssertEqual(reloaded.activePuzzleID,"keyhole")
        reloaded.exitPuzzle()
        XCTAssertEqual(reloaded.solvedIDs,["kite","gravity-well"])
        XCTAssertNil(reloaded.activePuzzleID)
        XCTAssertTrue(reloaded.isOnboarded)
    }

    func testPlaneLaunchAndCatchGeometry() {
        let p = CGPoint(x:-49,y:0)
        XCTAssertFalse(PaperFlight.launched(from:p,dx:4,edge:180,projected:900))
        XCTAssertFalse(PaperFlight.launched(from:CGPoint(x:88,y:0),dx:55,edge:14,projected:200))
        XCTAssertTrue(PaperFlight.launched(from:p,dx:80,edge:125,projected:214))
        XCTAssertTrue(PaperFlight.launched(from:p,dx:186,edge:24,projected:0))
        let flight = PaperFlight(start:10)
        for size in [CGSize(width:320,height:518),CGSize(width:430,height:839)] {
            for i in 0...80 {
                let now = 10+Double(i)/10
                let pos = flight.position(size,at:now,reduced:false)
                XCTAssertTrue(CGRect(origin:.zero,size:size).insetBy(dx:40,dy:90).contains(pos))
                XCTAssertTrue(flight.catches(pos,in:size,at:now+0.16,reduced:false))
                XCTAssertFalse(flight.catches(.zero,in:size,at:now,reduced:false))
            }
            XCTAssertEqual(flight.position(size,at:10,reduced:true),flight.position(size,at:63,reduced:true))
        }
    }

    @MainActor func testMapCatchScoresExactlyOneRealLevel() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName:suite))
        defer { defaults.removePersistentDomain(forName:suite) }
        let player = PuzzleEngine(userDefaults:defaults,startHardwareLoop:false)
        player.completeOnboarding()
        XCTAssertTrue(player.welcomeStar)
        player.enterPuzzle("paper-plane")
        XCTAssertFalse(player.welcomeStar)
        player.throwPlane(from:CGPoint(x:-49,y:0),dx:190,edge:10,projected:205)
        let stale = try XCTUnwrap(player.loosePlane)
        XCTAssertNil(player.activePuzzleID)
        XCTAssertTrue(player.solvedIDs.isEmpty)
        player.enterPuzzle("kite")
        player.exitPuzzle()
        player.catchPlane(stale)
        XCTAssertNil(player.activePuzzleID)
        player.enterPuzzle("paper-plane")
        player.throwPlane(from:CGPoint(x:-49,y:0),dx:190,edge:10,projected:205)
        player.catchPlane(try XCTUnwrap(player.loosePlane))
        player.tick(deltaTime:0.1)
        XCTAssertTrue(player.isSolved)
        XCTAssertNil(player.loosePlane)
        XCTAssertEqual(player.solvedIDs,["paper-plane"])
        player.exitPuzzle()
        player.enterPuzzle("paper-plane")
        XCTAssertFalse(player.outside.done)
    }

    func testWellRemembersEachLightOnlyAfterValidDrag() {
        var g = GravityRun()
        let c = CGPoint(x:195,y:400), l = CGPoint(x:34,y:26), r = CGPoint(x:356,y:26)
        g.begin(l,center:c)
        XCTAssertFalse(g.collect(l,width:390,top:26))
        g.begin(c,center:c)
        XCTAssertTrue(g.collect(l,width:390,top:26))
        XCTAssertFalse(g.collect(l,width:390,top:26))
        XCTAssertFalse(g.release())
        g.begin(c,center:c)
        XCTAssertTrue(g.collect(r,width:390,top:26))
        XCTAssertTrue(g.release())
        XCTAssertFalse(g.release())
    }
}
