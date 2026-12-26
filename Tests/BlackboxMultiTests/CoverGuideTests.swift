import XCTest
@testable import BlackboxMulti

final class CoverGuideTests: XCTestCase {
    func testUseReleaseSignalToPlayRealMorsePuzzle() {
        for dt in [1.0/15, 0.085, 0.1] {
            let puzzle = KineticSoloPuzzle(mechanic:.morseDash)
            var s = PuzzleSessionState()
            var guide = CoverGuide()
            func tick(_ covered: Bool) -> CoverCue? {
                let sample = TelemetryPacket(isProximityCovered:covered)
                _ = puzzle.step(alpha:sample,beta:sample,uwb:.empty,deltaTime:dt,state:&s)
                return guide.sample(id:puzzle.id,role:.alpha,near:covered,state:s,dt:dt)
            }
            for i in 0..<3 {
                XCTAssertEqual(tick(true),.detected)
                var signaled = false
                for _ in 0..<12 {
                    if tick(true) == .release { signaled = true; break }
                }
                XCTAssertTrue(signaled)
                XCTAssertEqual(s.markerA > MorseTiming.shortLimit,i == 1)
                // Reaction time after feeling the two pulses.
                for _ in 0..<3 { XCTAssertNil(tick(true)) }
                XCTAssertEqual(tick(false),.accepted)
                XCTAssertEqual(s.stage,i+1)
                XCTAssertNil(tick(false))
            }
        }
    }

    func testMissedDashAndEarlyEclipseDoNotConfirm() {
        for id in ["morse-dash","eclipse"] {
            var g = CoverGuide()
            let s = PuzzleSessionState()
            XCTAssertEqual(g.sample(id:id,role:.alpha,near:true,state:s,dt:0.07),.detected)
            XCTAssertEqual(g.sample(id:id,role:.alpha,near:false,state:s,dt:0.07),.retry)
            XCTAssertNil(g.sample(id:id,role:.alpha,near:false,state:s,dt:0.07))
        }
    }

    func testReleaseWaitsForActualConditions() {
        for (id,from,to) in [("lantern",1,2),("eclipse",0,1),("telegraph",0,1),("passing-baton",0,1),("umbrellas",1,2)] {
            var g = CoverGuide()
            func tick(_ stage: Int, _ near: Bool) -> CoverCue? {
                g.sample(id:id,role:.alpha,near:near,state:PuzzleSessionState(stage:stage),dt:0.07)
            }
            _ = tick(from,false)
            XCTAssertEqual(tick(from,true),.detected)
            for _ in 0..<20 { XCTAssertNil(tick(from,true),id) }
            XCTAssertEqual(tick(to,true),.release,id)
            XCTAssertNil(tick(to,true))
            XCTAssertEqual(tick(to,false),.accepted)
        }
    }

    func testFinalHoldsNeverAskForEarlyRelease() {
        for (id,role) in [("night-watch",PlayerRole.alpha),("blind-and-loud",.alpha),("telegraph",.beta)] {
            var g = CoverGuide()
            for i in 0..<40 {
                let cue = g.sample(id:id,role:role,near:true,state:PuzzleSessionState(stage:1),dt:0.07)
                XCTAssertEqual(cue,i == 0 ? .detected : nil,id)
            }
        }
    }

    func testBatonGuestUsesAcknowledgedStage() {
        var g = CoverGuide()
        func tick(_ stage:Int) -> CoverCue? {
            g.sample(id:"passing-baton",role:.beta,near:true,state:PuzzleSessionState(stage:stage),dt:0.07)
        }
        XCTAssertEqual(tick(1),.detected)
        XCTAssertNil(tick(1))
        XCTAssertEqual(tick(2),.release)
        XCTAssertNil(tick(2))
    }
}
