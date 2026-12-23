import Foundation

/// Public geometry is derived from the shared round. Only the actual game control
/// travels over the wire. No images, text, or system settings enter this channel.
struct PairKey {
    let n: Int
    init(_ round: UUID?) { n = Int(round?.uuid.0 ?? 0) }
    var object: Int { n%3 }
    var word: String { ["MOON","STAR","LEAF"][object] }
    var picture: String { ["moon","star","leaf"][object] }
    var common: Int { 1 + n%6 }
    var total: Int { 5 + n%4 }
    var phase: Int { 2 + n%5 }
    var colors: Int { 1 + n%3 }
    var first: Int { 1 + n%7 }
    var second: Int { 1 + (n/7)%7 }
    var empty: Int { 1 + n%9 }
    var pattern: Int { 1 + n%6 }
    func arrow(_ step: Int) -> Int { 1 + ((n >> (step*2)) & 3) }
    func symbols(_ host: Bool) -> [Int] {
        let offset = host ? 1 : 3
        var ids = [common,1+(common-1+offset)%6,1+(common+offset)%6]
        ids.swapAt(0,host ? n%3 : (n/3)%3)
        return ids
    }
}

extension OutsidePuzzle {
    func pairStep(_ a: TelemetryPacket, _ b: TelemetryPacket, _ delta: Double,
                  _ s: inout PuzzleSessionState) -> PuzzleEvaluation {
        s.stageCount = stageCount
        let dt = min(0.15,max(0,delta))
        s.totalElapsed += dt
        s.stageElapsed += dt
        let key = PairKey(a.roundID)
        let x = min(9999,max(0,a.playControl ?? 0))
        let y = min(9999,max(0,b.playControl ?? 0))
        let i = s.stage
        var pass = false
        var reset = false
        switch id {
        case "bookends": pass = x == key.object+1 && y == key.object+1
        case "mirror":
            let panes = [x/100,(x/10)%10,x%10]
            let allowed = Set(panes) == Set([1,2,3])
            let reflected = 444-x
            pass = allowed && reflected == y
        case "flip-flop":
            pass = [a.gravityZ>0.78 && b.gravityZ < -0.7,
                    b.gravityZ>0.78 && a.gravityZ < -0.7 && x == key.colors,
                    a.gravityZ < -0.7 && b.gravityZ < -0.7][i]
        case "twins": pass = x == key.common && y == x
        case "see-saw": pass = (1...5).contains(x) && (1...5).contains(y) && x != y && x+y == key.total
        case "drawbridge":
            pass = [x == 1,x == 1 && y >= 90,x == 0][i]
            reset = i == 1 && x == 0
        case "scissors": pass = x == 1 && y == 2
        case "dock": pass = i == 0 ? x == 1 : y == 1
        case "conductor":
            let aligned = i == 1 ? x == 0 && b.micDecibels < -42 : x == 1 && b.micDecibels > -35
            s.phase = aligned ? min(1,s.phase+dt*3) : 0
            pass = s.phase >= 1
        case "light-wave": pass = x == key.colors && y == 1+key.colors%3
        case "crossfade": pass = x == key.phase && y == 8-key.phase
        case "volume-chorus":
            pass = i == 0 ? b.outputVolume < 0.04 : abs(Double(b.outputVolume)*8-Double(key.phase)) < 0.44
        case "domino":
            pass = [a.pitch > 1.1,a.gravityZ < -0.88,y == 1][i]
            reset = i == 2 && s.stageElapsed > 2
        case "sync-pulse":
            if i == 0 {
                if x == 1 && y == 1 { s.phase = min(1,s.phase+dt/2) }
                else {
                    s.phase = 0
                    if x == 0 && y == 0 { s.markerA = 0; s.flagA = false }
                    else { s.markerA += dt; if s.markerA > 0.6 { s.flagA = true } }
                }
                pass = !s.flagA && s.phase >= 1
            } else {
                if x != y { s.markerB += dt }
                reset = s.markerB > 0.6
                pass = x == 0 && y == 0
            }
        case "counter-spin": pass = x >= 95 && y >= 95
        case "transducer": pass = x == key.first && y == key.second
        case "parallax": pass = x == key.empty && y == key.empty
        case "darkroom":
            pass = i == 0 ? y == 1 && a.didTakeScreenshot && !s.flagA : y == 0
            s.flagA = a.didTakeScreenshot
        case "power-handoff":
            pass = [a.isCharging && !b.isCharging,!a.isCharging && !b.isCharging,!a.isCharging && b.isCharging][i]
        case "duet-echo":
            if i%2 == 0 {
                if a.micDecibels < -42 { s.flagA = true }
                pass = s.flagA && a.micDecibels > -28
                if pass { s.flagA = false }
            } else { pass = y == i && a.micDecibels < -40 }
        case "crescendo": pass = (i%2 == 0 ? x : y) == i+1
        case "prism-lock": pass = x == key.colors && y == x
        case "equilibrium":
            let ax = x/100, bx = y/100
            let ay = x%100, by = y%100
            let match = x > 0 && y > 0 && abs(ax+bx-90)<7 && abs(ay-by)<7 && abs(ay-45)>13
            s.phase = match ? min(1,s.phase+dt*2) : 0
            pass = s.phase >= 1
        case "capacitor":
            let aligned = [x == 1 && y == 0,x == 1 && y == 1,x == 0 && y == 1,x == 0 && y == 0][i]
            s.phase = aligned ? min(1,s.phase+dt*2) : 0
            pass = s.phase >= 1
        case "earthquake":
            let flat = a.gravityZ < -0.84 && b.gravityZ < -0.84
            if i == 1 {
                if a.userAccelerationMagnitude > 0.023 { s.markerA = s.totalElapsed }
                if b.userAccelerationMagnitude > 0.023 { s.markerB = s.totalElapsed }
                pass = flat && min(s.markerA,s.markerB) > 0 && abs(s.markerA-s.markerB)<0.36
            } else {
                s.phase = flat && max(a.userAccelerationMagnitude,b.userAccelerationMagnitude)<0.02 ? min(1,s.phase+dt*1.5) : 0
                pass = s.phase >= 1
            }
        case "relay": pass = (i%2 == 0 ? y : x) == 10*i+key.arrow(i)
        case "waltz":
            s.phase = min(1,s.stageElapsed/1.65)
            let tap = (i%2 == 0 ? x : y) == i+1
            pass = tap && (0.25...0.98).contains(s.phase)
            if s.phase >= 1 { s.stageElapsed = 0; s.phase = 0 }
        case "flashbulb":
            pass = [x == 1,x == 1 && y == key.pattern,x == 0][i]
            reset = i == 1 && x == 0
        case "night-watch": pass = a.isProximityCovered && y == key.empty
        case "equivalent-exchange": pass = x-y == 2 && x >= 2 && y >= 0
        default: break
        }
        if reset { s = PuzzleSessionState(stageCount:stageCount) }
        else if pass {
            if i+1 == stageCount { s.flagB = true }
            else { s.stage += 1; s.phase = 0; s.stageElapsed = 0 }
        }
        let progress = (Double(s.stage)+s.phase)/Double(stageCount)
        return PuzzleEvaluation(isConditionMet:s.flagB,closeness:s.flagB ? 1 : progress)
    }
}
