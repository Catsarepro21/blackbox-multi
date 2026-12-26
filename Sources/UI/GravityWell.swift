import SwiftUI

/// The two dots orbiting the well are empty sockets. Their counterparts
/// live outside the canvas, on the real back and help controls.
struct GravityRun {
    static let space = "orbit.gravity"
    var absorbed = Set<Int>()
    private(set) var dragging = false
    var complete: Bool { absorbed.count == 2 }

    mutating func begin(_ point: CGPoint, center: CGPoint) {
        dragging = hypot(point.x-center.x,point.y-center.y) <= 64
    }

    @discardableResult mutating func collect(_ point: CGPoint, width: CGFloat, top: CGFloat) -> Bool {
        guard dragging else { return false }
        for side in [0,1] {
            let x: CGFloat = side == 0 ? 34 : width-34
            if hypot(point.x-x,point.y-top) < 70 {
                return absorbed.insert(side).inserted
            }
        }
        return false
    }

    mutating func release() -> Bool {
        defer { dragging = false }
        return dragging && complete
    }

    static func color(_ side: Int) -> Color {
        side == 0 ? OrbitPalette.solarAmber : OrbitPalette.celestialCyan
    }
}

struct GravityTarget: View {
    let side: Int
    let caught: Bool

    var body: some View {
        Circle().stroke(GravityRun.color(side).opacity(caught ? 0.25 : 0.9),lineWidth:1.5)
            .frame(width:36,height:36)
            .overlay(alignment:.bottom) {
                if !caught {
                    Circle().fill(GravityRun.color(side)).frame(width:9,height:9)
                        .shadow(color:GravityRun.color(side),radius:4)
                        .offset(y:4)
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

struct GravityWell: View {
    let engine: PuzzleEngine
    let tint: Color
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var finger: CGPoint?
    @GestureState private var held = false

    var body: some View {
        GeometryReader { geo in
            let rect = geo.frame(in:.named(GravityRun.space))
            let center = CGPoint(x:rect.midX,y:rect.midY)
            let caught = engine.gravity.absorbed
            let position = finger ?? center
            Canvas { ctx,_ in
                let d = Ink(ctx:ctx,color:tint).at(-rect.minX,-rect.minY)
                draw(d,rect:rect,center:center,position:position,caught:caught)
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance:0,coordinateSpace:.named(GravityRun.space))
                .updating($held) { _,state,_ in state = true }
                .onChanged { value in
                    guard !engine.isSolved else { return }
                    if finger == nil { engine.gravity.begin(value.startLocation,center:center) }
                    guard engine.gravity.dragging else { return }
                    finger = value.location
                    if engine.gravity.collect(value.location,width:rect.width,top:rect.minY-26) {
                        engine.markAlignment()
                    }
                }
                .onEnded { value in
                    guard engine.activePuzzleID == "gravity-well", !engine.isSolved else { return }
                    engine.gravity.collect(value.location,width:rect.width,top:rect.minY-26)
                    engine.outside.done = engine.gravity.release()
                    finger = nil
                })
            .onChange(of:held) { _,active in
                if !active { finger = nil }
            }
            .accessibilityElement(children:.ignore)
            .accessibilityLabel("Gravity well")
            .accessibilityValue("\(caught.count) of two lights collected")
            .accessibilityAction(named:"Pull the left light") { pull(0) }
            .accessibilityAction(named:"Pull the right light") { pull(1) }
        }
    }

    private func pull(_ side: Int) {
        guard engine.activePuzzleID == "gravity-well", !engine.isSolved else { return }
        if engine.gravity.absorbed.insert(side).inserted { engine.markAlignment() }
        engine.outside.done = engine.gravity.complete
    }

    private func draw(_ d: Ink, rect: CGRect, center: CGPoint, position p: CGPoint, caught: Set<Int>) {
        let radius = 28.0+Double(caught.count)*7
        let well = d.at(p.x,p.y)
        let disk = well.at(0,0,-0.27)
        disk.oval(0,0,radius*2.65,radius*0.71,tint.opacity(0.32))
        disk.oval(0,0,radius*2.4,radius*0.61,tint.opacity(0.68))
        well.light(0,0,radius+3,tint)
        well.oval(0,0,radius,radius,.black,1)
        disk.thread(-radius*2.4,0,0,radius*1.22,radius*2.4,0,.white,1.4)

        for side in [0,1] {
            let sign = side == 0 ? -1.0 : 1.0
            let color = GravityRun.color(side)
            let x = side == 0 ? 34.0 : rect.width-34
            let socket = sign*(radius+18)
            well.oval(socket,-35,8,8,color,caught.contains(side) ? 1 : 0,2)
            if caught.contains(side) {
                well.light(socket,-35,5,color)
            } else {
                let dist = hypot(x-p.x,rect.minY-26-p.y)
                let force = max(0,1-dist/320)
                for i in 1...10 {
                    let t = Double(i)/11
                    let dx = x+(p.x+socket-x)*t
                    let dy = rect.minY+(p.y-35-rect.minY)*t
                    let bow = reduced ? 0 : sign*sin(t * .pi)*22*(1-force)
                    d.oval(dx+bow,dy,1.4,1.4,color.opacity(0.33+force*0.57),1)
                }
            }
        }
        if finger != nil {
            d.oval(center.x,center.y,21,21,tint.opacity(0.4))
        }
    }
}
