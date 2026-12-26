import SwiftUI

struct ThreadTrail {
    static let points = [CGPoint(x:-87,y:80), CGPoint(x:87,y:80), CGPoint(x:87,y:-33),
                         CGPoint(x:0,y:-115), CGPoint(x:-87,y:-33)]
    static let edges = [[0,1],[1,2],[2,3],[3,4],[4,0],[4,2],[0,2],[1,4]]
    private(set) var last: Int?
    private(set) var drawn = Set<Int>()
    var complete: Bool { drawn.count == Self.edges.count }

    mutating func visit(_ i: Int) {
        guard !complete, Self.points.indices.contains(i) else { return }
        guard let previous = last else { last = i; return }
        guard i != previous, let edge = Self.edges.firstIndex(where:{ $0.contains(previous) && $0.contains(i) }),
              drawn.insert(edge).inserted else { return }
        last = i
    }
}

struct Hunt {
    let target: CGPoint
    private(set) var finger: CGPoint?
    private(set) var best = 0
    var heat: Double {
        guard let finger else { return 0 }
        return max(0,1-hypot(finger.x-target.x,finger.y-target.y)/165)
    }
    var found: Bool { heat >= 0.86 }
    mutating func sweep(_ p: CGPoint) {
        finger = p
        best = max(best,found ? 5 : Int(heat*5))
    }
    mutating func lift() -> Bool {
        defer { finger = nil; best = 0 }
        return found
    }
}

enum SkyRules {
    static func room(_ s: String) -> Bool { s.count >= 3 && s.allSatisfy { $0 == " " } }
    static func aligned(_ angle: Double) -> Bool { cos(angle) > cos(0.21) }
    static func reverseIndex(_ seed: Int) -> Int { seed % 3 }
    static func match(_ index: Int, shape: Int, seen: Bool) -> Bool { seen && index == shape }
}

struct DiscoveryScenes: View {
    let engine: PuzzleEngine
    let id: String
    let tint: Color
    static let symbols = ["flame.fill","leaf.fill","bolt.fill","drop.fill"]
    private let gold = OrbitPalette.solarAmber
    @State private var text = ""
    @State private var trail = ThreadTrail()
    @State private var finger: CGPoint?
    @State private var spin = -1.65
    @State private var base = -1.65
    @State private var hunt = Hunt(target:CGPoint(x:Double.random(in:-76...76),y:Double.random(in:-76...76)))
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduced
    @AppStorage("orbit.haptics") private var haptics = true

    var body: some View {
        switch id {
        case "breathing-room": planets
        case "lost-property": missing
        case "counterclock": clocks
        case "silk-road": threads
        case "split-eclipse": eclipse
        default: search
        }
    }

    private func answer(_ correct: Bool) {
        guard engine.activePuzzleID == id, !engine.isSolved, !engine.outside.done else { return }
        engine.outside.wrong = !correct
        if correct { engine.outside.done = true }
    }

    private var planets: some View {
        VStack(spacing:20) {
            Canvas { ctx,size in
                let d = Ink(ctx:ctx,color:tint).at(size.width/2,size.height/2)
                let gap = 26+Double(min(text.filter { $0 == " " }.count,3))*21
                for side in [-1.0,1.0] {
                    let color = side < 0 ? tint : gold
                    d.oval(side*89,0,35,35,color.opacity(0.38))
                    let world = d.at(side*gap,0,side*0.36)
                    world.oval(0,0,30,30,color,0.25,2)
                    world.oval(0,0,45,9,color,0.04)
                    world.light(-8,-9,5,color)
                }
            }.frame(width:280,height:125)
            TextField("␣  ␣  ␣",text:$text)
                .font(.title3.monospaced()).multilineTextAlignment(.center)
                .autocorrectionDisabled().textInputAutocapitalization(.never)
                .keyboardType(.asciiCapable)
                .frame(width:196,height:48)
                .background(.white.opacity(0.08),in:Capsule())
                .overlay(Capsule().stroke(text.contains(where:{$0 != " "}) ? Color.orange : tint.opacity(0.32)))
                .accessibilityLabel("Space between planets")
                .onChange(of:text) { _,value in
                    if SkyRules.room(value) { answer(true) }
                    else if value.last == " " { engine.markAlignment() }
                    if value.count > 12 { text = String(value.prefix(12)) }
                }
        }.animation(reduced ? nil : .spring(duration:0.25),value:text.count)
    }

    private var missing: some View {
        VStack(spacing:38) {
            Image(systemName:"questionmark.circle")
                .font(.system(size:80,weight:.ultraLight))
                .overlay(alignment:.topTrailing) {
                    Image(systemName:"arrow.up.right").offset(x:20,y:-18).foregroundStyle(gold)
                }
            HStack(spacing:9) {
                ForEach(0..<4,id:\.self) { i in
                    Button {
                        answer(SkyRules.match(i,shape:engine.outside.shape,seen:engine.outside.seen))
                    } label: {
                        Image(systemName:Self.symbols[i]).font(.title2).frame(width:50,height:54)
                    }
                }
            }
        }
    }

    private var clocks: some View {
        let reverse = SkyRules.reverseIndex(engine.outside.shape)
        return TimelineView(.animation(minimumInterval:reduced ? 1 : 1.0/24,paused:phase != .active || engine.isSolved)) { frame in
            let now = frame.date.timeIntervalSinceReferenceDate
            let time = reduced ? floor(now) : now
            HStack(spacing:6) {
                ForEach(0..<3,id:\.self) { i in
                    Button { answer(i == reverse) } label: {
                        Canvas { ctx,_ in
                            let d = Ink(ctx:ctx,color:tint).at(45,45)
                            d.oval(0,0,42,42,nil,0.06)
                            d.rays(12,34,38,nil,1.5)
                            let direction = i == reverse ? -1.0 : 1.0
                            let hand = d.at(0,0,time*direction+Double(i)*2)
                            hand.line([0,6,0,-29],.white,2)
                            hand.light(0,-29,4,gold)
                            d.light(0,0,3)
                        }.frame(width:90,height:90).contentShape(Circle())
                    }.accessibilityLabel(i == reverse ? "Clock moving backwards" : "Clock moving forward")
                }
            }
        }
    }

    private var threads: some View {
        Canvas { ctx,_ in
            let d = Ink(ctx:ctx,color:tint).at(145,145)
            for (i,edge) in ThreadTrail.edges.enumerated() {
                let p = ThreadTrail.points[edge[0]], q = ThreadTrail.points[edge[1]]
                d.line([p.x,p.y,q.x,q.y],trail.drawn.contains(i) ? gold : tint.opacity(0.36),2)
            }
            if let i = trail.last, let p = finger {
                let a = ThreadTrail.points[i]
                d.line([a.x,a.y,p.x,p.y],.white)
            }
            for (i,p) in ThreadTrail.points.enumerated() {
                d.light(p.x,p.y,trail.last == i ? 10 : 6,i < 2 ? gold : tint)
            }
        }.frame(width:290,height:290).contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance:0).onChanged { v in
            guard !trail.complete else { return }
            let p = CGPoint(x:v.location.x-145,y:v.location.y-145)
            if finger == nil { trail = ThreadTrail() }
            finger = p
            if let i = ThreadTrail.points.firstIndex(where:{hypot($0.x-p.x,$0.y-p.y)<29}) {
                trail.visit(i)
                if trail.complete { answer(true) }
            }
        }.onEnded { _ in finger = nil })
        .sensoryFeedback(.selection,trigger:trail.drawn.count) { a,b in haptics && b>a }
    }

    private var eclipse: some View {
        Canvas { ctx,_ in
            let d = Ink(ctx:ctx,color:tint).at(143,143)
            d.oval(0,0,119,119,tint.opacity(0.2))
            for fixed in [true,false] {
                let half = d.at(0,0,fixed ? .pi : spin)
                var path = Path()
                path.addArc(center:.zero,radius:87,startAngle:.degrees(-90),endAngle:.degrees(90),clockwise:false)
                path.closeSubpath()
                half.paint(path,fixed ? tint : gold,0.26,2)
                half.light(0,fixed ? 91 : -91,6,.white)
            }
        }.frame(width:286,height:286).contentShape(Rectangle())
        .gesture(RotateGesture().onChanged { v in
            spin = base+v.rotation.radians
        }.onEnded { v in
            spin = base+v.rotation.radians
            base = spin
            answer(SkyRules.aligned(spin))
        })
        .sensoryFeedback(.selection,trigger:SkyRules.aligned(spin)) { _,yes in haptics && yes }
        .accessibilityElement().accessibilityLabel("Rotate half of an eclipse")
        .accessibilityAdjustableAction { direction in
            spin += direction == .increment ? 0.2 : -0.2
            base = spin
            if SkyRules.aligned(spin) { answer(true) }
        }
    }

    private var search: some View {
        Canvas { ctx,_ in
            let d = Ink(ctx:ctx,color:tint).at(146,146)
            d.oval(0,0,139,139,tint.opacity(0.58),0.04)
            if let p = hunt.finger {
                let r = 13+(1-hunt.heat)*65
                let color = hunt.found ? gold : tint
                let local = d.at(p.x,p.y)
                local.oval(0,0,r,r,color,0.08,2)
                local.oval(0,0,21,21,color)
                let a = atan2(hunt.target.y-p.y,hunt.target.x-p.x)
                local.at(0,0,a).light(r,0,6,color)
                if hunt.found { local.rays(12,26,37,gold) }
            } else {
                d.oval(0,0,25,25,tint,0.15)
                d.light(0,0,5)
            }
        }.frame(width:292,height:292).contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance:0).onChanged { v in
            hunt.sweep(CGPoint(x:v.location.x-146,y:v.location.y-146))
        }.onEnded { _ in answer(hunt.lift()) })
        .sensoryFeedback(.selection,trigger:hunt.best) { a,b in haptics && b>a }
    }
}
