import SwiftUI

/// Open tracks keep both ends distinct. A hollow socket marks a destination,
/// a bright bead shows live input, and a gold bead belongs to the other phone.
struct NovaCanvas: View {
    let engine: PuzzleEngine
    let puzzle: NovaPuzzle
    let tint: Color

    var body: some View {
        let state = engine.sessionState
        let a = puzzle.mode == .solo && !engine.isSimulatorOverrideEnabled ? engine.localTelemetry : engine.effectiveAlphaTelemetry
        let b = engine.effectiveBetaTelemetry
        let guest = puzzle.mode == .coop && engine.localRole == .beta
        let gates = puzzle.gates(state)
        let cues = gates.map { $0.cue(a,b,state) }
        Canvas { ctx, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = min(size.width, size.height) * 0.37
            let energy = engine.closeness
            OrbitDraw.radialBloom(&ctx, center: center, radius: radius * 1.35, color: tint, intensity: 0.06 + energy * 0.13)
            if let mark = NovaMark.path(puzzle.id, center: center, radius: radius * 0.8) {
                let completion = (Double(state.stage) + state.phase) / Double(puzzle.stageCount)
                ctx.stroke(mark, with: .color(tint.opacity(0.13)), style: StrokeStyle(lineWidth: 2, lineJoin: .round))
                ctx.stroke(mark.trimmedPath(from: 0, to: completion), with: .color(tint.opacity(0.58)), lineWidth: 2)
            }
            for i in gates.indices {
                let color = gates[i].partner == guest ? tint : (tint == OrbitPalette.solarAmber ? OrbitPalette.celestialCyan : OrbitPalette.solarAmber)
                let offset = CGFloat(i) - CGFloat(gates.count - 1) / 2
                let cue = cues[i]
                func point(_ u: Double) -> CGPoint {
                    let t = u * 2 - 1
                    let w = Double(puzzle.shape % 3 + 1)
                    let layer = Double(offset)
                    let x: Double, y: Double
                    switch puzzle.shape / 3 {
                    case 0:
                        x = t
                        y = 0.44 * abs(t) - 0.22 + 0.22 * sin(w * .pi * t) + layer * 0.74
                    case 1:
                        x = t
                        y = 0.26 * cos(w * .pi * t) + layer * 0.8
                    case 2:
                        let angle = t * .pi * 0.86 - .pi / 2
                        let r = 0.77 + layer * 0.34 + 0.1 * sin(w * angle)
                        x = r * cos(angle)
                        y = r * sin(angle)
                    case 3:
                        x = layer * 0.74 + 0.27 * sin(t * w * .pi)
                        y = -t
                    case 4:
                        x = t
                        y = 0.32 * cos(t * w * .pi / 2) - 0.13 + layer * 0.85
                    case 5:
                        x = t
                        y = 0.36 * sin(t * (w+2) * .pi) * (1 - t*t) + layer * 0.86
                    case 6:
                        x = t
                        y = 0.17 * asin(sin(w * t * .pi)) + layer * 0.78
                    case 7:
                        x = layer * 0.84 + t * 0.18 + 0.14 * cos(t * w * .pi)
                        y = -t
                    case 8:
                        x = layer * 0.98 + 0.32 * sin(w * t * .pi / 2)
                        y = -t
                    case 9:
                        let angle = t * 1.34
                        let side = layer < 0 ? -1.0 : 1.0
                        x = side * (0.14 + 0.78 * cos(angle))
                        y = sin(angle) * (0.7 + 0.09 * w)
                    case 10:
                        x = t
                        y = layer * 0.53 + 0.15 * sin(w * .pi * t + layer)
                    default:
                        x = layer * 0.56 + 0.16 * sin(w * t * .pi)
                        y = -t
                    }
                    return CGPoint(x: center.x + CGFloat(x)*radius, y: center.y + CGFloat(y)*radius)
                }
                func track(_ lo: Double, _ hi: Double) -> Path {
                    var path = Path()
                    path.move(to: point(lo))
                    for j in 1...80 { path.addLine(to: point(lo + (hi-lo)*Double(j)/80)) }
                    return path
                }
                ctx.stroke(track(0,1), with: .color(color.opacity(0.32)), lineWidth: 1.3)
                for k in 0...16 {
                    let p = point(Double(k)/16)
                    let d: CGFloat = k % 4 == 0 ? 2 : 1
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x-d, y: p.y-d, width: 2*d, height: 2*d)), with: .color(color.opacity(0.66)))
                }
                let glow = track(cue.band.lowerBound, cue.band.upperBound)
                OrbitDraw.luminousStroke(&ctx, path: glow, color: color.opacity(0.7), lineWidth: 4, glowOpacity: 0.18)
                let p = point(cue.midpoint)
                ctx.stroke(Path(ellipseIn: CGRect(x:p.x-11,y:p.y-11,width:22,height:22)),
                           with: .color(color), style: StrokeStyle(lineWidth:1.6, dash:cue.aligned ? [] : [4,3]))
                OrbitDraw.celestialBody(&ctx, center: point(cue.value), radius: cue.aligned ? 9 : 6, color: color)
            }
            let halo = radius * 1.23
            if state.phase > 0 {
                var path = Path()
                path.addArc(center: center, radius: halo, startAngle: .degrees(-90),
                            endAngle: .degrees(-90 + 360 * state.phase), clockwise: false)
                ctx.stroke(path, with: .color(tint), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            }
        }
        .accessibilityHidden(true)
    }
}
