import SwiftUI

// Distances are in the same 330-point square used by the artwork.
struct HandGame {
    var film = Set<Int>()
    var mask = 1
    let code: [Int]
    var matched = 0
    var replay = 0
    var traced = false
    var finger: CGPoint?
    init(code: [Int] = Array([0,1,2,3].shuffled().prefix(3))) { self.code = code }

    static let corners = [CGPoint(x:0,y:-104), CGPoint(x:-94,y:60), CGPoint(x:94,y:60)]
    static func window(_ i: Int) -> CGPoint { CGPoint(x:i%2 == 0 ? -56 : 56, y:i<2 ? -56 : 56) }
    static func gap(_ stage: Int) -> Double { [-64.0,54,0][min(2,stage)] }
    static func tile(_ i: Int) -> CGPoint { CGPoint(x:i%6*30-75,y:i/6*30-105) }
    static func target(_ stage: Int) -> Double { stage == 0 ? 80 : 40 }
    static func figure(_ i: Int, _ stage: Int) -> Int { stage == 0 ? [2,0,1][i] : [1,2,0][i] }
    func near(_ p: CGPoint, _ x: Double, _ y: Double, _ r: Double = 40) -> Bool {
        hypot(p.x-x,p.y-y) <= r
    }
    mutating func move(_ id: String, _ p: CGPoint) {
        finger = p
        if id == "keyhole" && near(p,57,-57,26) { traced = true }
        if id == "negative" {
            for i in 0..<48 {
                let t = Self.tile(i)
                if near(p,t.x,t.y,34) { film.insert(i) }
            }
        }
    }
    mutating func finish(_ id: String, stage: Int, from a: CGPoint, to b: CGPoint) -> Bool {
        defer { finger = nil; traced = false }
        let dx = b.x-a.x, dy = b.y-a.y
        let tap = hypot(dx,dy) < 24
        switch id {
        case "keyhole":
            if stage == 0 { return near(a,-91,0,53) && b.x > 12 && abs(b.y)<48 }
            return near(a,0,-80) && traced && near(b,80,0)
        case "paper-plane":
            return near(a,-95,0,48) && dx > 40 && abs(195*dy/dx-Self.gap(stage)) < 33
        case "negative": return stage == 0 && film.count >= 42
        case "spectrum":
            guard tap, let i = Self.corners.firstIndex(where: { near(b,$0.x,$0.y) }) else { return false }
            mask ^= 7 ^ (1 << i)
            return mask == 7
        case "afterimage":
            guard tap, matched < code.count, let i = (0..<4).first(where: {
                let p = Self.window($0)
                return near(b,p.x,p.y,51)
            }) else { return false }
            if code[matched] != i { matched = 0; replay += 1; return false }
            matched += 1
            return matched == code.count
        case "fold":
            if stage == 0 { return a.x > 48 && abs(a.y)<120 && b.x < -32 }
            if stage == 1 { return a.y > 45 && abs(a.x)<90 && b.y < -38 }
            return tap && near(b,0,0)
        case "seesaw-key":
            return near(a,114,stage == 0 ? -7 : 13,49) && abs(b.x-Self.target(stage)) < 10 && abs(b.y)<58
        case "silhouette":
            guard tap, let i = (0..<3).first(where: { near(b,Double($0-1)*97,74,46) }) else { return false }
            return Self.figure(i,stage) == stage
        default: return false
        }
    }
}

struct HandCanvas: View {
    let engine: PuzzleEngine
    let puzzle: NovaPuzzle
    let tint: Color
    @State private var game = HandGame()
    @State private var lit: Int?
    @State private var playing = true

    var body: some View {
        let stage = engine.sessionState.stage
        GeometryReader { proxy in
            let size = proxy.size
            let scale = max(0.01,min(size.width,size.height)/330)
            let point: (CGPoint) -> CGPoint = { p in
                CGPoint(x:(p.x-size.width/2)/scale,y:(p.y-size.height/2)/scale)
            }
            Canvas { ctx, _ in
                ctx.translateBy(x:size.width/2,y:size.height/2)
                ctx.scaleBy(x:scale,y:scale)
                draw(Ink(ctx:ctx,color:tint),stage)
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance:0)
                .onChanged { value in
                    guard !engine.isSolved, puzzle.id != "afterimage" || !playing else { return }
                    game.move(puzzle.id,point(value.location))
                }
                .onEnded { value in
                    guard !engine.isSolved, puzzle.id != "afterimage" || !playing else { return }
                    if game.finish(puzzle.id,stage:stage,from:point(value.startLocation),to:point(value.location)) {
                        engine.submitTouch(id:puzzle.id,stage:stage)
                    }
                })
        }
        .task(id: game.replay) {
            guard puzzle.id == "afterimage" else { return }
            playing = true
            do {
                try await Task.sleep(for:.milliseconds(550))
                for i in game.code {
                    lit = i
                    try await Task.sleep(for:.milliseconds(520))
                    lit = nil
                    try await Task.sleep(for:.milliseconds(190))
                }
                playing = false
            } catch { return }
        }
    }

    private func draw(_ d: Ink, _ stage: Int) {
        let dim = tint.opacity(0.36)
        let p = game.finger
        switch puzzle.id {
        case "keyhole" where stage == 0:
            d.box(78,0,80,106,14,dim)
            d.oval(78,-9,13,13,.white)
            d.line([78,4,78,25],.white,6)
            let k = d.at(min(20,max(-91,p?.x ?? -91)),0)
            k.oval(0,0,22,22,tint,0.18,4)
            k.line([22,0,73,0,73,12,65,12,65,6,54,6,54,14],nil,4)
            k.light(0,0,5)
        case "keyhole":
            d.oval(0,0,80,80,dim)
            d.oval(80,0,17,17,.white)
            for i in 1...7 { d.at(0,0,Double(i)*0.196).light(0,-80,2) }
            let theta = p.map { atan2($0.x,-$0.y) } ?? 0
            let k = d.at(0,0,theta)
            k.line([0,12,0,-80],nil,5)
            k.light(0,-80,13)
        case "paper-plane":
            let goal = HandGame.gap(stage)
            let x = min(100,max(-95,p?.x ?? -95))
            let slope = (p?.y ?? 0)/max(1,x+95)
            for i in 1...12 {
                let step = Double(i)*15
                d.line([step-95,step*slope,step-89,(step+6)*slope],dim,2)
            }
            d.line([100,-128,100,goal-33,115,goal-33],nil,4)
            d.line([100,128,100,goal+33,115,goal+33],nil,4)
            let plane = d.at(x,(x+95)*slope,atan(slope))
            plane.line([-38,-22,34,0,-38,22,-22,0],nil,2,fill:0.32)
            plane.line([-22,0,34,0],.white)
        case "negative":
            d.box(0,0,194,254,7)
            d.light(32,-50,27,.white)
            d.line([-88,79,-23,-24,15,35,48,-2,88,79],nil,2,fill:0.5)
            if stage == 0 {
                for i in 0..<48 where !game.film.contains(i) {
                    let t = HandGame.tile(i)
                    d.box(t.x,t.y,30,30,0,.black,0.92)
                    d.line([t.x-10,t.y+9,t.x+10,t.y-9],dim,2)
                }
                if let p { d.light(p.x,p.y,9) }
            } else {
                for i in 0..<4 { d.at(0,0,Double(i)*1.571).line([-83,-56,-83,-83,-56,-83],.white,3) }
            }
        case "spectrum":
            d.line([0,-104,-94,60,94,60,0,-104],dim,2,fill:0.11)
            for (i,t) in HandGame.corners.enumerated() {
                let color: Color = [Color.red,.green,.cyan][i]
                d.oval(t.x,t.y,21,21,color)
                if game.mask & (1 << i) != 0 {
                    d.line([t.x,t.y,0,0],color,6)
                    d.light(t.x,t.y,14,color)
                }
            }
            d.light(0,0,12,game.mask == 7 ? .white : tint)
        case "afterimage":
            for i in 0..<4 {
                let t = HandGame.window(i)
                let on = lit == i || (!playing && game.code.prefix(game.matched).contains(i))
                d.box(t.x,t.y,90,90,21,on ? .white : tint,on ? 0.66 : 0.09)
                if on { d.light(t.x,t.y,18) }
            }
        case "fold":
            if stage == 0 {
                let x = min(100,max(-100,p?.x ?? 100))
                d.box(-50,0,100,200,1,dim)
                d.line([0,-100,x,-100,x,100,0,100],nil,2,fill:0.28)
                d.light(x,0,8)
            } else if stage == 1 {
                let y = min(100,max(-100,p?.y ?? 100))
                d.box(0,-50,100,100,1,dim)
                d.line([-50,0,-50,y,50,y,50,0],nil,2,fill:0.41)
                d.light(0,y,8)
            } else {
                d.box(0,0,100,100,2)
                d.line([-50,-50,0,0,50,-50])
                d.light(0,0,17,.orange)
            }
        case "seesaw-key":
            let x = min(120,max(14,p?.x ?? 114))
            let delta = x-HandGame.target(stage)
            d.line([-23,40,0,0,23,40],dim,2,fill:0.32)
            d.line([-141,0,141,0],dim)
            let arm = d.at(0,0,delta*0.004)
            arm.line([-132,0,132,0],nil,4)
            arm.box(-80,-19,36,36,6)
            arm.box(x,-19,stage == 0 ? 36 : 60,36,7,.white,0.3)
            arm.light(x,-19,7)
            d.light(0,0,abs(delta)<10 ? 10 : 3,.white)
        case "silhouette":
            func bird(_ ink: Ink, _ kind: Int) {
                let sign = kind == 1 ? -1.0 : 1
                let tip = kind == 2 ? 2.0 : -23
                ink.line([-34*sign,tip,0,0,12*sign,-27,32*sign,-15,20*sign,-13,8*sign,22,-15*sign,24,-8*sign,10],nil,2,fill:0.48)
                ink.light(15*sign,-17,2,.white)
            }
            bird(d.at(0,-72,0,1.7),stage)
            for i in 0..<3 { bird(d.at(Double(i-1)*97,74),HandGame.figure(i,stage)) }
        default: break
        }
    }
}
