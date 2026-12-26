import SwiftUI

/// A small drawing surface in centered design coordinates. Layers inherit the
/// parent's transform, so hinges, blades and articulated parts retain their pivots.
struct Ink {
    let ctx: GraphicsContext
    let color: Color

    func at(_ x: Double, _ y: Double, _ angle: Double = 0, _ scale: Double = 1) -> Ink {
        var copy = ctx
        copy.translateBy(x: x, y: y)
        copy.rotate(by: .radians(angle))
        copy.scaleBy(x: scale, y: scale)
        return Ink(ctx: copy, color: color)
    }

    func paint(_ path: Path, _ ink: Color?, _ fill: Double, _ width: Double) {
        let tone = ink ?? color
        if fill > 0 { ctx.fill(path, with: .color(tone.opacity(fill))) }
        if width > 0 {
            ctx.stroke(path, with: .color(tone), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }
    }

    func line(_ xy: [Double], _ ink: Color? = nil, _ width: Double = 1.6, fill: Double = 0) {
        var p = Path()
        p.move(to: CGPoint(x: xy[0], y: xy[1]))
        for i in stride(from: 2, to: xy.count, by: 2) { p.addLine(to: CGPoint(x: xy[i], y: xy[i+1])) }
        if fill > 0 { p.closeSubpath() }
        paint(p, ink, fill, width)
    }

    func oval(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double, _ ink: Color? = nil, _ fill: Double = 0, _ width: Double = 1.5) {
        paint(Path(ellipseIn: CGRect(x: x-rx, y: y-ry, width: 2*rx, height: 2*ry)), ink, fill, width)
    }

    func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ radius: Double, _ ink: Color? = nil, _ fill: Double = 0.1) {
        paint(Path(roundedRect: CGRect(x:x-w/2, y:y-h/2, width:w, height:h), cornerRadius: radius), ink, fill, 1.6)
    }

    func light(_ x: Double, _ y: Double, _ radius: Double, _ ink: Color? = nil) {
        var copy = ctx
        OrbitDraw.celestialBody(&copy, center: CGPoint(x:x,y:y), radius: radius,
                                color: ink ?? color, bloomScale: 3, bloomIntensity: 0.38)
    }

    func thread(_ x: Double, _ y: Double, _ cx: Double, _ cy: Double, _ endX: Double, _ endY: Double, _ ink: Color? = nil, _ width: Double = 1.5) {
        var p = Path()
        p.move(to: CGPoint(x:x,y:y))
        p.addQuadCurve(to: CGPoint(x:endX,y:endY), control: CGPoint(x:cx,y:cy))
        paint(p,ink,0,width)
    }

    func rays(_ count: Int, _ inner: Double, _ outer: Double, _ ink: Color? = nil, _ width: Double = 1.5) {
        for i in 0..<count {
            at(0,0,Double(i)*2 * .pi / Double(count)).line([0,-inner,0,-outer],ink,width)
        }
    }
}

struct NovaCanvas: View {
    let engine: PuzzleEngine
    let puzzle: NovaPuzzle
    let tint: Color
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var scene

    var body: some View {
        let state = engine.sessionState
        let guest = puzzle.mode == .coop && engine.localRole == .beta
        let other = tint == OrbitPalette.solarAmber ? OrbitPalette.celestialCyan : OrbitPalette.solarAmber
        let near = engine.closeness
        TimelineView(.animation(minimumInterval: OrbitPerformance.frameInterval(reduceMotion: reduced, active: scene == .active), paused: reduced || scene != .active || engine.isSolved)) { clock in
            let a = puzzle.mode == .solo ? engine.visualLocal : engine.visualAlpha
            let b = engine.visualBeta
            let t = reduced ? 0 : clock.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                let scale = min(size.width, size.height) / 330
                context.translateBy(x: size.width/2, y: size.height/2)
                context.scaleBy(x: scale, y: scale)
                let ink = Ink(ctx: context, color: guest ? other : tint)
                let art = Tableau(d: ink, a: a, b: b, state: state, partner: guest ? tint : other, time: t, near: near)
                art.draw(puzzle.id)
            }
        }
        .accessibilityHidden(true)
    }
}

struct Tableau {
    let d: Ink
    let a, b: TelemetryPacket
    let state: PuzzleSessionState
    let partner: Color
    let time, near: Double
    var c: Color { d.color }
    var dim: Color { c.opacity(0.32) }
    var white: Color { Color.white.opacity(0.88) }
    var stage: Int { state.stage }
    var phase: Double { state.phase }
    var gain: Double { Double(a.outputVolume) }
    var pitch: Double { clamp(a.pitch) }
    var roll: Double { clamp(a.roll) }
    var turn: Double { a.yaw - state.markerA }
    var cycle: Double { state.totalElapsed.truncatingRemainder(dividingBy: 4)/4 }
    func clamp(_ x: Double) -> Double { max(-1,min(1,x)) }
    func voice(_ t: TelemetryPacket) -> Double { max(0,clamp((Double(t.micDecibels)+58)/48)) }

    func draw(_ id: String) {
        switch id {
        case "kite": kite()
        case "rudder": rudder()
        case "return-path": lighthouse()
        case "sunprint": printSun()
        case "hourglass": sand()
        case "firefly": firefly()
        case "exposure": exposure()
        case "lantern": lantern()
        case "umbra": umbra()
        case "breath": breath()
        case "ventriloquist": puppet()
        case "thunderhead": storm()
        case "ratchet": ratchet()
        case "umbilical": cable()
        case "snowglobe": globe()
        case "pinhole": pinhole()
        case "drawbridge": bridge()
        case "scissors": scissors()
        case "dock": dock()
        case "telegraph": telegraph()
        case "conductor": conductor()
        case "flashbulb": flash()
        case "transducer": transducer()
        case "parallax": parallax()
        case "darkroom": darkroom()
        case "capacitor": capacitor()
        case "earthquake": quake()
        case "umbrellas": umbrellas()
        default: assertionFailure("Missing scene for " + id)
        }
    }

    func kite() {
        let goal = d.at([0,55,0][min(stage,2)], [-72,-74,35][min(stage,2)], stage == 1 ? 0.29 : 0)
        goal.line([0,-37,34,-7,0,45,-34,-7,0,-37],white.opacity(0.38),1)
        let k = d.at(roll*81,-pitch*82,roll*0.42)
        k.thread(0,43,-30 + 12*sin(time*2),65,4,95,dim)
        k.line([0,-37,34,-7,0,45,-34,-7],c,1.8,fill:0.14+near*0.2)
        k.line([0,-37,-34,-7,0,-7,0,45,34,-7,0,-7],white,1,fill:0.48)
        k.light(0,-7,4+phase*4)
    }

    func rudder() {
        let r = d.at(0,0,stage == 0 ? 0 : turn)
        r.line([0,-92,35,27,19,63,-19,63,-35,27],c,2,fill:0.16)
        r.line([0,-90,0,27,-34,27],white,1.3,fill:0.4)
        for i in [-1.0,1.0] { r.thread(i*21,65,i*38,88,i*71,106,dim) }
        r.light(0,-92,5)
        if stage > 0 { d.oval(stage == 1 ? 92 : -92,0,13,25,white) }
    }

    func lighthouse() {
        let tower = d.at(0,0)
        tower.line([-26,65,-13,-34,13,-34,26,65],c,2,fill:0.18)
        tower.line([-18,-64,0,-81,18,-64],white,1,fill:0.6)
        for y in [-14.0,12,38] { tower.line([-15,y,14,y-10],c,5) }
        let beam = d.at(0,-49,stage == 0 ? 0 : turn)
        beam.line([0,0,-114,-27,-114,27],c,0,fill:0.2+near*0.23)
        d.light(0,-49,8+max(0,pitch)*8)
        d.line([-103,84,-69,60,-38,70,-12,49,76,77,110,74],dim,2)
        d.light(stage == 1 || stage == 2 ? 104 : -104,-49,4,white)
    }

    func printSun() {
        d.box(0,0,184,184,8,dim)
        let disc = d.at(0,0,stage == 0 ? 0 : turn)
        disc.rays(12,45,68,c.opacity(stage == 0 ? 0.35 : 0.95),3)
        disc.light(0,0,17+near*18)
        disc.line([0,-60,-10,-81,10,-81],white,1,fill:0.9)
        d.at(0,0,-0.79).line([-14,-90,0,-79,14,-90],white,2)
    }

    func sand() {
        let h = d.at(0,0,stage == 0 ? pitch * .pi : (min(0,pitch)*0.85))
        h.line([-62,-96,62,-96,-62,96,62,96,-62,-96],white,2)
        for y in [-105.0,105] { h.line([-74,y,74,y],c,6) }
        let f = stage == 0 ? 0 : phase
        let w = 54 * sqrt(max(0,1-f))
        h.line([-w,-w*1.56,w,-w*1.56,0,0],c,0,fill:0.72)
        h.line([-54,87,54,87,0,87-64*f],c,0,fill:0.83)
        if stage > 0 {
            for i in 0..<14 {
                let y = (time*63+Double(i)*7).truncatingRemainder(dividingBy: 87)
                if y < 87-62*f { h.oval(0,y,1.3,1.3,c,1) }
            }
        }
    }

    func firefly() {
        let active = stage != 2 || (0.35...0.68).contains(cycle)
        let x = stage == 2 ? -112*cos(cycle * .pi) : 0
        let bug = d.at(x,-16+14*sin(time*2))
        for side in [-1.0,1] {
            bug.at(0,0,side*(0.6+0.22*sin(time*12))).oval(0,-24,12,26,c,0.18)
            d.thread(side*74,87,side*39,41,side*(a.isProximityCovered ? 1 : 41),-12,dim,3)
        }
        bug.light(0,7,active ? 14 : 4,active ? .yellow : c)
        bug.oval(0,-9,6,7,white,1)
    }

    func exposure() {
        for x in [-1.0,1] {
            for y in [-1.0,1] { d.line([x*32,y*61,x*54,y*61,x*54,y*36],white,3) }
        }
        let x = (cycle-0.45)*270
        let y = stage == 0 ? -a.gravityZ*60-60 : 0
        d.at(x,y,time*0.37).rays(8,18,25,dim)
        d.light(x,y,14,abs(x)<=54 ? .white : c)
        d.thread(x-18,y,x-45,y+11,x-68,y+6,dim)
    }
}
