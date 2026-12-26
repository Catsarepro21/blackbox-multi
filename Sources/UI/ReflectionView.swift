import SwiftUI

/// World coordinates have their origin at the waterline. Only the reflection
/// accepts a grab, and the sun always mirrors it across that line.
struct HorizonRun {
    static let socket = CGPoint(x:66,y:-103)
    private(set) var reflection = CGPoint(x:-66,y:49)
    private var grab: CGPoint?
    private(set) var touching = false
    private(set) var ripple: TimeInterval?
    private(set) var solved = false
    private(set) var ticks = 0

    var sun: CGPoint { CGPoint(x:reflection.x,y:-reflection.y) }
    var holding: Bool { grab != nil }
    var distance: Double { hypot(sun.x-Self.socket.x,sun.y-Self.socket.y) }
    var aligned: Bool { distance <= 23 }

    mutating func begin(_ point: CGPoint, at now: TimeInterval) {
        guard !solved, !touching else { return }
        touching = true
        ripple = now
        guard point.y > 0, hypot(point.x-reflection.x,point.y-reflection.y) < 43 else { return }
        grab = CGPoint(x:point.x-reflection.x,y:point.y-reflection.y)
        ticks += 1
    }

    mutating func move(_ point: CGPoint) {
        guard let grab, !solved else { return }
        let near = aligned
        reflection.x = min(115,max(-115,point.x-grab.x))
        reflection.y = min(128,max(32,point.y-grab.y))
        if !near && aligned { ticks += 1 }
    }

    mutating func release() {
        if holding && aligned {
            reflection = CGPoint(x:Self.socket.x,y:-Self.socket.y)
            solved = true
        }
        endTouch()
    }

    mutating func endTouch() {
        grab = nil
        touching = false
    }
}

struct ReflectionView: View {
    let engine: PuzzleEngine
    var preview: HorizonRun? = nil
    @State private var run = HorizonRun()
    @GestureState private var dragging = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var scene
    @AppStorage("orbit.haptics") private var haptics = true

    private var game: HorizonRun { preview ?? run }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let unit = max(0.1,min(size.width/326,size.height/330,1.6))
            let point: (CGPoint) -> CGPoint = { p in
                CGPoint(x:(p.x-size.width/2)/unit,y:(p.y-size.height/2)/unit)
            }
            let active = !reduced && scene == .active && !game.solved && preview == nil
            TimelineView(.animation(minimumInterval:OrbitPerformance.frameInterval(reduceMotion:false,idle:true),paused:!active)) { frame in
                let time = active ? frame.date.timeIntervalSinceReferenceDate : 0
                let state = game
                Canvas { ctx,area in
                    let d = Ink(ctx:ctx,color:OrbitPalette.solarAmber).at(area.width/2,area.height/2,0,unit)
                    Self.paint(d,state,time)
                }
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance:0)
                .updating($dragging) { _,held,_ in held = true }
                .onChanged { v in
                    guard preview == nil && !engine.isSolved else { return }
                    if !run.touching {
                        run.begin(point(v.startLocation),at:reduced ? 0 : Date.timeIntervalSinceReferenceDate)
                    }
                    run.move(point(v.location))
                }
                .onEnded { v in
                    run.move(point(v.location))
                    run.release()
                    if run.solved { finish() }
                })
            .onChange(of:dragging) { _,held in
                if !held { run.endTouch() }
            }
        }
        .sensoryFeedback(.selection,trigger:game.ticks) { _,_ in haptics }
        .accessibilityElement(children:.ignore)
        .accessibilityLabel("Sun above the water")
        .accessibilityValue(location)
        .accessibilityAction(named:"Move reflection right") { step(22,0) }
        .accessibilityAction(named:"Move reflection left") { step(-22,0) }
        .accessibilityAction(named:"Move reflection deeper") { step(0,18) }
        .accessibilityAction(named:"Move reflection up") { step(0,-18) }
    }

    private var location: String {
        if game.solved { return "Sun in place" }
        let x = game.sun.x-HorizonRun.socket.x, y = game.sun.y-HorizonRun.socket.y
        let side = abs(x)<12 ? "Centered" : (x<0 ? "Left of target" : "Right of target")
        return side + (abs(y)<10 ? ", level" : (y>0 ? ", too low" : ", too high"))
    }

    private func step(_ dx: Double, _ dy: Double) {
        let p = run.reflection
        run.begin(p,at:Date.timeIntervalSinceReferenceDate)
        run.move(CGPoint(x:p.x+dx,y:p.y+dy))
        run.release()
        if run.solved { finish() }
    }

    private func finish() {
        guard preview == nil, engine.activePuzzleID == "switch-horizon", !engine.isSolved else { return }
        engine.outside.done = true
    }

    private static func paint(_ d: Ink, _ sky: HorizonRun, _ time: Double) {
        let blue = OrbitPalette.celestialCyan
        let gold = OrbitPalette.solarAmber
        let sun = sky.sun
        let reflection = sky.reflection
        let goal = HorizonRun.socket
        let warmth = 1-min(1,sky.distance/175)
        let socket = d.at(goal.x,goal.y)
        socket.oval(0,0,26,26,gold.opacity(0.52+0.48*warmth),0,sky.aligned ? 3 : 1.6)
        socket.rays(12,31,35+warmth*7,gold.opacity(0.24+warmth*0.7))
        for side in [-1.0,1.0] {
            d.line([side*147,0,side*147,-14,side*120,-25,side*71,-3,side*50,0],blue.opacity(0.36),1,fill:0.14)
            d.line([side*147,0,side*111,-8,side*82,0],blue.opacity(0.68),1,fill:0.18)
        }
        d.line([-148,0,148,0],blue,1.4)
        d.light(sun.x,sun.y,19,gold)
        d.oval(sun.x,sun.y,17,17,.white,0.42,0)
        let echo = d.at(reflection.x,reflection.y)
        for i in 0..<15 {
            let y = 10+Double(i)*9
            let drift = sin(time*1.6+Double(i)*1.4)
            let width = 17+9*cos(Double(i)*1.2)
            let x = reflection.x*0.7+drift*19
            d.line([x-width,y,x+width,y],blue.opacity(0.16+0.08*drift))
            d.line([-129+drift*8,y,-98+drift*11,y],blue.opacity(0.17))
            d.line([80-drift*8,y,120-drift*12,y],blue.opacity(0.19))
        }
        for i in -4...4 {
            let y = Double(i)*4.6
            let spread = sqrt(max(0,400-y*y))
            let shimmer = sin(2.3*time+Double(i)*1.9)*4
            echo.line([shimmer-spread,y,shimmer+spread,y],gold,sky.holding ? 3.6 : 2.4)
        }
        if let start = sky.ripple, time-start < 0.85 || sky.touching {
            let age = max(0,time-start)
            let amount = min(1,age/0.85)
            echo.oval(0,0,32+amount*26,24+amount*5,gold.opacity(1-amount),0,2)
            echo.oval(0,0,28,22,gold.opacity(sky.holding ? 1 : 0.65))
        }
    }
}
