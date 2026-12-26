import XCTest
import SwiftUI
@testable import BlackboxMulti

final class OutsideTests: XCTestCase {
    typealias T = TelemetryPacket
    func testEveryReworkedStarResistsIdleInput() {
        XCTAssertEqual(OutsidePuzzle.entries.count,79)
        XCTAssertEqual(Set(OutsidePuzzle.entries.map(\.clue)).count,79)
        for puzzle in OutsidePuzzle.entries {
            XCTAssertTrue(PuzzleRegistry.puzzle(for:puzzle.id) is OutsidePuzzle)
            var state = PuzzleSessionState()
            var run = OutsideRun()
            for _ in 0..<160 {
                var idle = T()
                run.advance(puzzle.id,idle,dt:0.1)
                idle.localGesture = run.done
                let e = puzzle.step(alpha:idle,beta:idle,uwb:.empty,deltaTime:0.1,state:&state)
                XCTAssertFalse(e.isConditionMet,puzzle.id)
            }
        }
        var input = T()
        input.playControl = 35
        XCTAssertNil(input.shared(for:.all).playControl)
    }

    func testAllSharedSolutions() throws {
        let key = PairKey(nil)
        var visited = Set<String>()
        for p in OutsidePuzzle.entries where p.mode == .coop {
            var state = PuzzleSessionState()
            func frame(_ x:Int = 0,_ y:Int = 0,_ a:T = T(),_ b:T = T(),n:Int = 1) {
                var left = a, right = b
                left.playControl = x
                right.playControl = y
                for _ in 0..<n {
                    _ = p.step(alpha:left,beta:right,uwb:.empty,deltaTime:0.1,state:&state)
                }
            }
            switch p.id {
            case "bookends": frame(1,1)
            case "mirror": frame(123,321)
            case "flip-flop": frame(0,0,T(gravityZ:1)); frame(1,0,T(),T(gravityZ:1)); frame()
            case "twins": frame(key.common,key.common)
            case "see-saw": frame(2,3)
            case "drawbridge": frame(1); frame(1,100); frame()
            case "scissors": frame(1,2)
            case "dock": frame(1); frame(1,1)
            case "conductor":
                frame(1,0,T(),T(micDecibels:-15),n:4)
                frame(n:4)
                frame(1,0,T(),T(micDecibels:-15),n:4)
            case "light-wave": frame(1,2)
            case "crossfade": frame(2,6)
            case "volume-chorus": frame(0,0,T(),T(outputVolume:0)); frame(0,0,T(),T(outputVolume:0.25))
            case "domino": frame(0,0,T(pitch:1.3)); frame(); frame(0,1)
            case "sync-pulse": frame(1,1,n:21); frame()
            case "counter-spin": frame(100,100)
            case "transducer": frame(1,1)
            case "parallax": frame(1,1)
            case "darkroom": frame(0,1,T(didTakeScreenshot:true)); frame()
            case "power-handoff": frame(0,0,T(isCharging:true)); frame(); frame(0,0,T(),T(isCharging:true))
            case "duet-echo":
                for i in [1,3,5] { frame(); frame(0,0,T(micDecibels:-18)); frame(0,i) }
            case "crescendo": frame(1); frame(1,2); frame(3,2); frame(3,4)
            case "prism-lock": frame(1,1)
            case "equilibrium": frame(3020,6020,n:6)
            case "capacitor": frame(1,n:6); frame(1,1,n:6); frame(0,1,n:6); frame(n:6)
            case "earthquake": frame(n:8); frame(0,0,T(userAccelerationMagnitude:0.1),T(userAccelerationMagnitude:0.1)); frame(n:8)
            case "relay": frame(0,1); frame(11); frame(0,21); frame(31)
            case "waltz": frame(n:5); frame(1); frame(n:5); frame(0,2); frame(n:5); frame(3)
            case "flashbulb": frame(1); frame(1,1); frame(0,1)
            case "night-watch": frame(0,1,T(isProximityCovered:true))
            case "equivalent-exchange": frame(2)
            default: XCTFail(p.id)
            }
            XCTAssertTrue(state.flagB,p.id)
            visited.insert(p.id)
        }
        XCTAssertEqual(visited.count,30)
    }

    func testEverySeedHasUniqueTwinsAndValidControls() {
        for seed in 0...255 {
            let part = String(format:"%02X",seed)
            let k = PairKey(UUID(uuidString:part+"000000-0000-0000-0000-000000000000"))
            XCTAssertEqual(Set(k.symbols(true)).intersection(k.symbols(false)),[k.common])
            XCTAssertTrue((1...7).contains(k.phase) && (1...7).contains(8-k.phase))
            XCTAssertTrue((1...9).contains(k.empty))
            XCTAssertTrue((1...5).contains(k.total-3))
        }
    }

    func testCrossPuzzleMemory() {
        var map = SkyMemory()
        XCTAssertFalse(map.visit("return-path"))
        XCTAssertFalse(map.visit("incline"))
        XCTAssertTrue(map.visit("return-path"))
        XCTAssertFalse(map.visit("return-path"))
        XCTAssertFalse(map.visit("flux-sweep"))
        map.magnify(0.4); map.magnify(1.9)
        XCTAssertTrue(map.visit("flux-sweep"))
        XCTAssertFalse(map.visit("flux-sweep"))
        XCTAssertFalse(map.visit("north-star"))
        map.followed = true
        XCTAssertTrue(map.visit("north-star"))
    }

    func testLocalInputsAndTiming() {
        var run = OutsideRun()
        run.type("ORBIT",in:"whisper-shout")
        XCTAssertFalse(run.done)
        run.type("orbit",in:"whisper-shout")
        run.type("ORBIT",in:"whisper-shout")
        XCTAssertTrue(run.done)
        run = OutsideRun()
        for i in [0.0,0.3,1.3] { run.strike(at:i) }
        XCTAssertFalse(run.done)
        run.strike(at:2.3)
        XCTAssertTrue(run.done)
        run = OutsideRun()
        for _ in 0..<30 { run.advance("hourglass",T(pitch:-1.2),dt:0.1) }
        run.advance("hourglass",T(pitch:1.2),dt:0.1)
        XCTAssertTrue(run.done)
    }

    @MainActor func testImageStampAndColor() throws {
        let id = UUID()
        let stamp = try XCTUnwrap(PrintReader.stamp(id))
        let image = UIGraphicsImageRenderer(size:CGSize(width:320,height:640)).image { c in
            UIColor.black.setFill(); c.fill(CGRect(x:0,y:0,width:320,height:640))
            UIColor.white.setFill(); c.fill(CGRect(x:60,y:220,width:200,height:200))
            c.cgContext.interpolationQuality = .none
            stamp.draw(in:CGRect(x:78,y:238,width:164,height:164))
        }
        let data = try XCTUnwrap(image.pngData())
        XCTAssertTrue(PrintReader.accepts(data,id:"shutter",round:id,step:0))
        XCTAssertFalse(PrintReader.accepts(data,id:"shutter",round:UUID(),step:0))
        XCTAssertTrue(PrintReader.accepts(data,id:"solo-contrast",round:id,step:0))
        XCTAssertFalse(PrintReader.accepts(data,id:"spectrum",round:id,step:0))
    }
}

extension OutsideTests {
    func testInterpolationDoesNotScoreOrAdvanceInput() {
        var game = OutsideRun()
        game.pressed = true
        game.advance("firefly",T(),dt:0.1)
        let projected = game.projected("firefly",now:game.sampledAt+0.04,sample:T())
        XCTAssertGreaterThan(projected.value,game.value)
        XCTAssertEqual(game.time,0.1,accuracy:0.00001)
        XCTAssertFalse(projected.done)
    }
    func testKeyCatchesAndClapWindows() {
        var game = OutsideRun()
        game.advance("keyhole",T(roll:0.55),dt:0.1)
        XCTAssertFalse(game.done)
        game.advance("keyhole",T(roll:-0.55),dt:0.1)
        XCTAssertTrue(game.done)
        game = OutsideRun()
        for i in 1...38 {
            game.advance("echo-clap",T(micDecibels:i == 27 || i == 37 ? -12 : -100),dt:0.1)
        }
        XCTAssertTrue(game.done)
    }
    @MainActor func testKeyMustBeCollectedAfterSeeingTheDiamond() throws {
        let name = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName:name))
        defer { defaults.removePersistentDomain(forName:name) }
        let engine = PuzzleEngine(userDefaults:defaults,startHardwareLoop:false)
        engine.enterPuzzle("keystone")
        engine.tick(deltaTime:0.1)
        XCTAssertFalse(engine.isSolved)
        engine.exitPuzzle()
        engine.enterPuzzle("keyhole")
        engine.applySimulatorOverride(enabled:true,alpha:T(roll:-0.6))
        engine.tick(deltaTime:0.1)
        engine.applySimulatorOverride(enabled:true,alpha:T(roll:0.6))
        engine.tick(deltaTime:0.1)
        XCTAssertTrue(engine.isSolved)
        engine.exitPuzzle()
        engine.enterPuzzle("keystone")
        engine.tick(deltaTime:0.1)
        XCTAssertTrue(engine.isSolved)
        engine.exitPuzzle()
        engine.enterPuzzle("keystone")
        engine.tick(deltaTime:0.1)
        XCTAssertFalse(engine.isSolved)
    }
}

extension OutsideTests {
    func testPendulumNeedsBothSocketsButNeverHelp() {
        for direction in [-1.0,1.0] {
            var run = OutsideRun()
            let first = CGPoint(x:100*direction,y:42)
            let second = CGPoint(x:-100*direction,y:42)
            run.catchLight(first)
            XCTAssertTrue(run.wrong)
            run.time = direction > 0 ? .pi/4 : 3 * .pi/4
            XCTAssertTrue(run.aligned("pendulum"))
            run.catchLight(second)
            XCTAssertEqual(run.choice,0)
            run.catchLight(first)
            XCTAssertFalse(run.aligned("pendulum"))
            run.catchLight(first)
            XCTAssertFalse(run.done)
            run.time += .pi/2
            XCTAssertTrue(run.aligned("pendulum"))
            run.catchLight(second)
            XCTAssertTrue(run.done)
        }
    }

    func testHourglassOnlySignalsDuringReturnWindow() {
        for wait in [2.1,2.7,3.3,4.1,4.9] {
            var run = OutsideRun()
            run.advance("hourglass",T(pitch:-1.25),dt:0.05)
            run.advance("hourglass",T(pitch:-1.25),dt:wait)
            let ready = run.aligned("hourglass")
            XCTAssertEqual(ready,OutsideRun.flipWindow.contains(wait))
            run.advance("hourglass",T(pitch:1.25),dt:0)
            XCTAssertEqual(run.done,ready)
            XCTAssertFalse(run.aligned("hourglass"))
        }
    }

    func testOnlyTheReflectionCanLiftTheSun() {
        var sky = HorizonRun()
        let goal = CGPoint(x:HorizonRun.socket.x,y:-HorizonRun.socket.y)
        sky.begin(sky.sun,at:10)
        sky.move(goal)
        sky.release()
        XCTAssertFalse(sky.solved)
        XCTAssertNotNil(sky.ripple)
        sky.begin(sky.reflection,at:11)
        sky.move(CGPoint(x:12,y:82))
        XCTAssertEqual(sky.sun,CGPoint(x:12,y:-82))
        sky.release()
        XCTAssertFalse(sky.solved)
        sky.begin(sky.reflection,at:12)
        sky.move(goal)
        XCTAssertTrue(sky.aligned)
        XCTAssertFalse(sky.solved)
        sky.endTouch()
        XCTAssertFalse(sky.solved)
        sky.begin(sky.reflection,at:13)
        sky.release()
        XCTAssertTrue(sky.solved)
    }

    func testReflectionStaysReachableAndPreservesFingerOffset() {
        var sky = HorizonRun()
        let p = sky.reflection
        sky.begin(CGPoint(x:p.x+14,y:p.y),at:0)
        sky.move(CGPoint(x:14,y:64))
        XCTAssertEqual(sky.sun.x,0,accuracy:0.01)
        sky.move(CGPoint(x:600,y:-480))
        XCTAssertEqual(sky.reflection,CGPoint(x:115,y:32))
        sky.release()
        sky.begin(sky.reflection,at:1)
        XCTAssertTrue(sky.holding)
    }

    func testFirstTrioAndEchoSignals() {
        var run = OutsideRun()
        run.advance("keyhole",T(roll:0.22),dt:0.1)
        XCTAssertEqual(run.lock.count,0)
        XCTAssertGreaterThan(run.lock.bestRight,0)
        run.advance("keyhole",T(roll:0.55),dt:0.1)
        XCTAssertTrue(run.lock.right)
        XCTAssertFalse(run.done)
        run = OutsideRun()
        for _ in 0..<12 { run.advance("kite",T(micDecibels:-18),dt:0.1) }
        XCTAssertTrue(run.aligned("kite"))
        for _ in 0..<4 { run.advance("kite",T(micDecibels:-90),dt:0.1) }
        XCTAssertTrue(run.done)
        run = OutsideRun()
        run.time = 0.7
        XCTAssertFalse(run.echoOpen(0))
        run.time = 2.7
        XCTAssertTrue(run.echoOpen(0))
        XCTAssertFalse(run.echoOpen(1))
    }

    func testSkyTraceFollowsTheActionAndClearsOnReturn() {
        var sky = SkyMemory()
        XCTAssertNil(sky.trace)
        XCTAssertFalse(sky.visit("flux-sweep"))
        XCTAssertEqual(sky.trace?.symbol,"minus.magnifyingglass")
        sky.magnify(0.4)
        XCTAssertEqual(sky.trace?.symbol,"plus.magnifyingglass")
        XCTAssertEqual(sky.trace?.returnReady,false)
        sky.magnify(1.9)
        XCTAssertEqual(sky.trace?.returnReady,true)
        XCTAssertTrue(sky.visit("flux-sweep"))
        XCTAssertNil(sky.trace)
        XCTAssertFalse(sky.visit("return-path"))
        XCTAssertFalse(sky.visit("paper-plane"))
        XCTAssertEqual(sky.trace?.star,"return-path")
        XCTAssertEqual(sky.trace?.returnReady,true)
        XCTAssertTrue(sky.visit("return-path"))
        XCTAssertNil(sky.trace)
    }

    func testObservatoryPatternIsStableAcrossPeeks() {
        var sky = SkyMemory()
        sky.observatory = true
        XCTAssertFalse(sky.visit("silhouette"))
        XCTAssertFalse(sky.observatory)
        let count = sky.petals
        XCTAssertTrue((4...7).contains(count))
        sky.observatory = true
        XCTAssertTrue(sky.trace?.returnReady == true)
        XCTAssertFalse(sky.visit("silhouette"))
        XCTAssertEqual(count,sky.petals)
        XCTAssertTrue(sky.observatory)
    }
}
