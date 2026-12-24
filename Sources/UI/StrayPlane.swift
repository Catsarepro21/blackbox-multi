import SwiftUI

/// A plane that crossed the right edge of its level now flies in the
/// coordinate space of the sky. The camera can't pan it out of reach.
struct PaperFlight: Equatable {
    let start: TimeInterval

    static func launched(from point: CGPoint, dx: Double, edge: Double, projected: Double) -> Bool {
        guard hypot(point.x+49,point.y)<52, dx>44 else { return false }
        return edge<34 || projected>174
    }

    func position(_ size: CGSize, at now: TimeInterval, reduced: Bool) -> CGPoint {
        let t = max(0,now-start-0.32)
        let cx = size.width/2, cy = size.height/2
        let radius = min(149,size.width*0.34,size.height*0.24)
        let a = reduced ? 0.78 : (t*0.95 - Double.pi/2)
        let x = cx+radius*sin(a)
        let y = cy-radius*0.79*sin(a*2)
        return CGPoint(x:x,y:y)
    }

    func catches(_ point: CGPoint, in size: CGSize, at now: TimeInterval, reduced: Bool) -> Bool {
        // Taps arrive at finger-up. Accept where the nose was on touch-down too.
        for rewind in [0.0,0.09,0.18] {
            let p = position(size,at:now-rewind,reduced:reduced)
            if hypot(p.x-point.x,p.y-point.y) <= 42 { return true }
        }
        return false
    }

    static func paint(_ p: Ink) {
        p.line([-27,-22,34,0,-27,22,-13,0,-27,-22],nil,2,fill:0.34)
        p.line([-13,0,34,0],.white)
        p.light(-13,0,2.8,.white)
    }
}

struct StrayPlane: View {
    let flight: PaperFlight
    let tint: Color
    var previewTime: Double? = nil
    let catchPlane: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var scene

    var body: some View {
        let paused = reduced || scene != .active || previewTime != nil
        TimelineView(.animation(minimumInterval:OrbitPerformance.frameInterval(reduceMotion:false),paused:paused)) { _ in
            let now = previewTime ?? ProcessInfo.processInfo.systemUptime
            Canvas { ctx,size in
                let d = Ink(ctx:ctx,color:tint)
                let center = flight.position(size,at:now,reduced:reduced)
                let before = flight.position(size,at:now-0.04,reduced:reduced)
                let angle = reduced ? -0.25 : atan2(center.y-before.y,center.x-before.x)
                if !reduced {
                    for j in 1...13 {
                        let p = flight.position(size,at:now-Double(j)*0.047,reduced:false)
                        let opacity = 1-Double(j)/14
                        d.oval(p.x,p.y,2,2,tint.opacity(opacity),1)
                    }
                }
                let plane = d.at(center.x,center.y,angle)
                plane.oval(0,0,39,39,tint.opacity(0.56))
                plane.oval(0,0,38,38,.black,0.78)
                PaperFlight.paint(plane.at(0,0,0,0.92))
            }
        }
        .allowsHitTesting(false)
        .accessibilityElement(children:.ignore)
        .accessibilityLabel("Catch the escaped paper plane")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { catchPlane() }
    }
}
