import SwiftUI

/// Purpose-built luminous OLED-black geometric instruments for all 18 `KineticSoloPuzzle` levels.
enum SoloCanvasRenderers {
    struct RenderInput {
        let theme: SwissTheme
        let frame: CGRect
        let center: CGPoint
        let time: TimeInterval
        let telemetry: TelemetryPacket
        let state: PuzzleSessionState
        let progress: Double
        let closeness: Double
        let isSolved: Bool
        let accent: Color
    }

    static func draw(
        mechanic: KineticSoloPuzzle.Mechanic,
        context: inout GraphicsContext,
        input: RenderInput
    ) {
        switch mechanic {
        case .pendulum: drawPendulum(&context, input)
        case .compassRose: drawCompassRose(&context, input)
        case .heartbeat: drawHeartbeat(&context, input)
        case .staircase: drawStaircase(&context, input)
        case .whisperShout: drawWhisperShout(&context, input)
        case .morseDash: drawMorseDash(&context, input)
        case .coinFlip: drawCoinFlip(&context, input)
        case .shutter: drawShutter(&context, input)
        case .dimmerSweep: drawDimmerSweep(&context, input)
        case .volumeLadder: drawVolumeLadder(&context, input)
        case .kineticJolt: drawKineticJolt(&context, input)
        case .metronome: drawMetronome(&context, input)
        case .powerCycle: drawPowerCycle(&context, input)
        case .fluxSweep: drawFluxSweep(&context, input)
        case .horizonSpin: drawHorizonSpin(&context, input)
        case .echoClap: drawEchoClap(&context, input)
        case .covertOps: drawCovertOps(&context, input)
        case .gravityWell: drawGravityWell(&context, input)
        }
    }

    // 1. Pendulum: Luminous orbital bob swinging between twin harmonic gates
    private static func drawPendulum(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let pivot = CGPoint(x: r.center.x, y: r.frame.minY + r.frame.height * 0.20)
        let arm = min(r.frame.width * 0.42, r.frame.height * 0.48)
        let angle = max(-1.1, min(1.1, r.telemetry.roll))

        var arc = Path()
        arc.addArc(center: pivot, radius: arm, startAngle: .radians(.pi * 0.5 - 0.96), endAngle: .radians(.pi * 0.5 + 0.96), clockwise: false)
        ctx.stroke(arc, with: .color(OrbitPalette.starlight.opacity(0.18)), style: StrokeStyle(lineWidth: 1.0, dash: [3, 6]))

        for (idx, side) in [-0.78, 0.78].enumerated() {
            let want = (r.state.stage % 2 == 0) ? (idx == 0) : (idx == 1)
            let p = CGPoint(x: pivot.x + CGFloat(sin(side)) * arm, y: pivot.y + CGFloat(cos(side)) * arm)
            let poly = OrbitDraw.polygonPath(center: p, radius: 13, sides: 4)
            if want && !r.isSolved { ctx.fill(poly, with: .color(r.accent.opacity(0.22))) }
            OrbitDraw.luminousStroke(&ctx, path: poly, color: want ? r.accent : OrbitPalette.starlight.opacity(0.32), lineWidth: want ? 1.8 : 1.0, glowOpacity: want ? 0.22 : 0)
        }

        let bob = CGPoint(x: pivot.x + CGFloat(sin(angle)) * arm, y: pivot.y + CGFloat(cos(angle)) * arm)
        var rod = Path()
        rod.move(to: pivot)
        rod.addLine(to: bob)
        OrbitDraw.luminousStroke(&ctx, path: rod, color: OrbitPalette.starlight.opacity(0.65), lineWidth: 1.4, glowOpacity: 0.12)
        OrbitDraw.celestialBody(&ctx, center: pivot, radius: 4, color: OrbitPalette.starlight, bloomScale: 1.8)
        OrbitDraw.celestialBody(&ctx, center: bob, radius: 13, color: r.accent, coreFraction: 0.48, bloomScale: 2.7)
    }

    // 2. Compass Rose: Precision celestial astrolabe illuminating 4 cardinal quarters
    private static func drawCompassRose(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let radius = min(r.frame.width, r.frame.height) * 0.32
        let locked = r.isSolved ? 4 : r.state.stage
        OrbitDraw.astrolabeRing(&ctx, center: r.center, radius: radius * 1.12, color: OrbitPalette.starlight.opacity(0.16), ticks: 32, tickLength: 4)

        for q in 0..<4 {
            let start = -.pi * 0.5 + Double(q) * (.pi * 0.5)
            var wedge = Path()
            wedge.move(to: r.center)
            wedge.addArc(center: r.center, radius: radius, startAngle: .radians(start), endAngle: .radians(start + .pi * 0.5), clockwise: false)
            wedge.closeSubpath()
            if q < locked {
                ctx.fill(wedge, with: .color(r.accent.opacity(0.24)))
            }
            ctx.stroke(wedge, with: .color(q < locked ? r.accent.opacity(0.8) : OrbitPalette.starlight.opacity(0.22)), style: StrokeStyle(lineWidth: 1.0))
        }

        let yaw = r.telemetry.yaw
        let tip = CGPoint(x: r.center.x + CGFloat(cos(yaw)) * radius * 0.96, y: r.center.y + CGFloat(sin(yaw)) * radius * 0.96)
        var needle = Path()
        needle.move(to: r.center)
        needle.addLine(to: tip)
        OrbitDraw.luminousStroke(&ctx, path: needle, color: r.accent, lineWidth: 2.2, glowOpacity: 0.25)
        OrbitDraw.celestialBody(&ctx, center: tip, radius: 5.5, color: OrbitPalette.starlight, bloomScale: 2.2)
    }

    // 3. Heartbeat: Luminous rhythmic pulse waveform across a dark oscilloscope horizon
    private static func drawHeartbeat(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let w = r.frame.width * 0.84
        let left = r.center.x - w * 0.5
        let covered = r.telemetry.isProximityCovered
        let locked = r.isSolved ? 3 : r.state.stage

        var wave = Path()
        for i in 0...72 {
            let frac = Double(i) / 72.0
            let x = left + CGFloat(frac) * w
            let beatPhase = (frac * 3.0 + r.time * 0.65).truncatingRemainder(dividingBy: 1.0)
            let spike = exp(-pow((beatPhase - 0.5) * 15.0, 2)) * (covered ? 68.0 : 28.0)
            let dip = -exp(-pow((beatPhase - 0.58) * 18.0, 2)) * (covered ? 24.0 : 10.0)
            let y = r.center.y - CGFloat(spike + dip)
            if i == 0 { wave.move(to: CGPoint(x: x, y: y)) } else { wave.addLine(to: CGPoint(x: x, y: y)) }
        }
        OrbitDraw.luminousStroke(&ctx, path: wave, color: covered ? r.accent : r.accent.opacity(0.68), lineWidth: 2.0, glowOpacity: 0.24)

        // 3 rhythmic pulse nodes
        for i in 0..<3 {
            let pt = CGPoint(x: r.center.x + CGFloat(i - 1) * 44, y: r.center.y + 62)
            if i < locked {
                OrbitDraw.celestialBody(&ctx, center: pt, radius: 7, color: r.accent, bloomScale: 2.4)
            } else {
                ctx.stroke(Path(ellipseIn: CGRect(x: pt.x - 7, y: pt.y - 7, width: 14, height: 14)),
                           with: .color(OrbitPalette.starlight.opacity(0.32)), style: StrokeStyle(lineWidth: 1.2))
            }
        }
    }

    // 4. Staircase: Atmospheric elevation layers rising through 3 altitude strata
    private static func drawStaircase(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let baseH = r.frame.height * 0.54
        let bottomY = r.center.y + baseH * 0.5
        let locked = r.isSolved ? 3 : r.state.stage
        let altNorm = OrbitDraw.clamp01(max(0, r.telemetry.relativeAltitudeMeters - r.state.markerA) / 1.1)

        // 3 curved atmospheric strata arcs
        for s in 0..<3 {
            let y = bottomY - CGFloat(s + 1) * (baseH * 0.30)
            let span = r.frame.width * (0.76 - CGFloat(s) * 0.12)
            var stratum = Path()
            stratum.move(to: CGPoint(x: r.center.x - span * 0.5, y: y))
            stratum.addQuadCurve(to: CGPoint(x: r.center.x + span * 0.5, y: y), control: CGPoint(x: r.center.x, y: y - 16))
            let reached = s < locked
            OrbitDraw.luminousStroke(&ctx, path: stratum, color: reached ? r.accent : OrbitPalette.starlight.opacity(0.24), lineWidth: reached ? 2.0 : 1.0, glowOpacity: reached ? 0.22 : 0)
        }

        // Ascending celestial sonde
        let sondeY = bottomY - CGFloat(altNorm) * baseH * 0.92
        var trail = Path()
        trail.move(to: CGPoint(x: r.center.x, y: bottomY))
        trail.addLine(to: CGPoint(x: r.center.x, y: sondeY))
        OrbitDraw.luminousStroke(&ctx, path: trail, color: r.accent.opacity(0.45), lineWidth: 1.2, glowOpacity: 0.12, dash: [3, 5])
        OrbitDraw.celestialBody(&ctx, center: CGPoint(x: r.center.x, y: sondeY), radius: 10, color: r.accent, bloomScale: 2.8)
    }

    // 5. Whisper Shout: Armed silent chamber erupting into radial acoustic harmonics
    private static func drawWhisperShout(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let micNorm = OrbitDraw.clamp01((Double(r.telemetry.micDecibels) + 60.0) / 60.0)
        let armed = r.state.stage >= 1 || r.isSolved
        let maxR = min(r.frame.width, r.frame.height) * 0.34

        OrbitDraw.astrolabeRing(&ctx, center: r.center, radius: maxR, color: OrbitPalette.starlight.opacity(0.18), ticks: 24, tickLength: 4)
        for i in 0..<18 {
            let a = Double(i) * (2.0 * .pi / 18.0) + r.time * 0.15
            let inner = maxR * 0.24
            let outer = inner + maxR * CGFloat(0.18 + micNorm * 0.62)
            var ray = Path()
            ray.move(to: CGPoint(x: r.center.x + CGFloat(cos(a)) * inner, y: r.center.y + CGFloat(sin(a)) * inner))
            ray.addLine(to: CGPoint(x: r.center.x + CGFloat(cos(a)) * outer, y: r.center.y + CGFloat(sin(a)) * outer))
            OrbitDraw.luminousStroke(&ctx, path: ray, color: armed ? r.accent : OrbitPalette.starlight.opacity(0.45), lineWidth: 1.6, glowOpacity: armed ? 0.22 : 0.08)
        }
        OrbitDraw.celestialBody(&ctx, center: r.center, radius: CGFloat(10 + micNorm * 14), color: armed ? r.accent : OrbitPalette.starlight, bloomScale: 2.8)
    }

    // 6. Morse Dash: Dot-Dash-Dot luminous optical signal array
    private static func drawMorseDash(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let locked = r.isSolved ? 3 : r.state.stage
        let widths: [CGFloat] = [24, 72, 24]
        let gap: CGFloat = 20
        let totalW = widths.reduce(0, +) + gap * 2
        var x = r.center.x - totalW * 0.5

        for (idx, w) in widths.enumerated() {
            let rect = CGRect(x: x, y: r.center.y - 12, width: w, height: 24)
            let done = idx < locked
            let active = idx == locked && r.telemetry.isProximityCovered
            if done {
                ctx.fill(Path(roundedRect: rect, cornerRadius: 12), with: .color(r.accent))
                OrbitDraw.radialBloom(&ctx, center: CGPoint(x: rect.midX, y: rect.midY), radius: w * 0.75, color: r.accent, intensity: 0.24)
            } else if active {
                ctx.fill(Path(roundedRect: rect, cornerRadius: 12), with: .color(r.accent.opacity(0.35)))
                OrbitDraw.luminousStroke(&ctx, path: Path(roundedRect: rect, cornerRadius: 12), color: r.accent, lineWidth: 1.6, glowOpacity: 0.24)
            } else {
                ctx.stroke(Path(roundedRect: rect, cornerRadius: 12), with: .color(OrbitPalette.starlight.opacity(0.32)), style: StrokeStyle(lineWidth: 1.2))
            }
            x += w + gap
        }
    }

    // 7. Coin Flip: Rotating 3D-projected celestial coin flipping face-up -> face-down -> face-up
    private static func drawCoinFlip(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let rad = min(r.frame.width, r.frame.height) * 0.28
        let gz = max(-1.0, min(1.0, r.telemetry.gravityZ))
        let ry = max(10, rad * CGFloat(abs(gz)))
        let isDown = gz > 0.15

        // Horizon axis
        var axis = Path()
        axis.move(to: CGPoint(x: r.center.x - rad * 1.3, y: r.center.y))
        axis.addLine(to: CGPoint(x: r.center.x + rad * 1.3, y: r.center.y))
        ctx.stroke(axis, with: .color(OrbitPalette.starlight.opacity(0.18)), style: StrokeStyle(lineWidth: 0.9, dash: [4, 5]))

        let coinRect = CGRect(x: r.center.x - rad, y: r.center.y - ry, width: rad * 2, height: ry * 2)
        ctx.fill(Path(ellipseIn: coinRect), with: .color((isDown ? OrbitPalette.solarAmber : r.accent).opacity(0.16)))
        OrbitDraw.luminousStroke(&ctx, path: Path(ellipseIn: coinRect), color: isDown ? OrbitPalette.solarAmber : r.accent, lineWidth: 2.0, glowOpacity: 0.24)

        let innerRect = CGRect(x: r.center.x - rad * 0.52, y: r.center.y - ry * 0.52, width: rad * 1.04, height: ry * 1.04)
        ctx.stroke(Path(ellipseIn: innerRect), with: .color(OrbitPalette.starlight.opacity(0.45)), style: StrokeStyle(lineWidth: 1.0))
    }

    // 8. Shutter: Geometric optical aperture blades snapping around a crisp camera viewfinder
    private static func drawShutter(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let rad = min(r.frame.width, r.frame.height) * 0.30
        let upright = OrbitDraw.clamp01(r.telemetry.pitch / 1.2)
        let closed = r.isSolved ? 0.92 : (0.18 + upright * 0.45)

        OrbitDraw.astrolabeRing(&ctx, center: r.center, radius: rad, color: OrbitPalette.starlight.opacity(0.35), ticks: 12, tickLength: 4)
        for i in 0..<6 {
            let a = Double(i) * (.pi / 3.0) + closed * 0.55
            let p1 = CGPoint(x: r.center.x + CGFloat(cos(a)) * rad, y: r.center.y + CGFloat(sin(a)) * rad)
            let p2 = CGPoint(x: r.center.x + CGFloat(cos(a + 1.12)) * rad * CGFloat(1.0 - closed * 0.42),
                             y: r.center.y + CGFloat(sin(a + 1.12)) * rad * CGFloat(1.0 - closed * 0.42))
            var blade = Path()
            blade.move(to: p1)
            blade.addLine(to: p2)
            OrbitDraw.luminousStroke(&ctx, path: blade, color: r.accent, lineWidth: 1.8, glowOpacity: 0.20)
        }
        // Subtle corner viewfinder brackets
        let b = rad * 1.16
        let arm: CGFloat = 14
        var brackets = Path()
        for (sx, sy) in [(-1.0, -1.0), (1.0, -1.0), (-1.0, 1.0), (1.0, 1.0)] {
            let cx = r.center.x + CGFloat(sx) * b
            let cy = r.center.y + CGFloat(sy) * b
            brackets.move(to: CGPoint(x: cx - CGFloat(sx) * arm, y: cy))
            brackets.addLine(to: CGPoint(x: cx, y: cy))
            brackets.addLine(to: CGPoint(x: cx, y: cy - CGFloat(sy) * arm))
        }
        ctx.stroke(brackets, with: .color(OrbitPalette.starlight.opacity(0.42)), style: StrokeStyle(lineWidth: 1.2))
    }

    // 9. Dimmer Sweep: 3 orbital solar phases (low -> bright -> mid)
    private static func drawDimmerSweep(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let locked = r.isSolved ? 3 : r.state.stage
        let bright = OrbitDraw.clamp01(Double(r.telemetry.screenBrightness))
        let targets: [Double] = [0.12, 0.88, 0.50]

        for i in 0..<3 {
            let cx = r.center.x + CGFloat(i - 1) * (r.frame.width * 0.28)
            let cy = r.center.y
            let targetR = CGFloat(10 + targets[i] * 26)
            let done = i < locked
            let active = i == locked
            OrbitDraw.astrolabeRing(&ctx, center: CGPoint(x: cx, y: cy), radius: targetR, color: active ? r.accent : OrbitPalette.starlight.opacity(0.24), ticks: 8, tickLength: 3)
            let curR = done ? targetR : (active ? CGFloat(10 + bright * 26) : 8)
            OrbitDraw.celestialBody(&ctx, center: CGPoint(x: cx, y: cy), radius: curR, color: done ? r.accent : (active ? OrbitPalette.solarAmber : OrbitPalette.dimStarlight.opacity(0.4)), bloomScale: 2.2)
        }
    }

    // 10. Volume Ladder: 3 stacked harmonic wave chambers (low -> mid -> high)
    private static func drawVolumeLadder(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let locked = r.isSolved ? 3 : r.state.stage
        let vol = OrbitDraw.clamp01(Double(r.telemetry.outputVolume))
        let w = r.frame.width * 0.68

        for i in 0..<3 {
            let y = r.center.y + CGFloat(1 - i) * 56
            let done = i < locked
            let active = i == locked
            let fill = done ? 1.0 : (active ? vol : 0.08)
            let barRect = CGRect(x: r.center.x - w * 0.5, y: y - 9, width: w, height: 18)
            ctx.stroke(Path(roundedRect: barRect, cornerRadius: 9), with: .color(OrbitPalette.starlight.opacity(0.22)), style: StrokeStyle(lineWidth: 1.0))
            let fillRect = CGRect(x: barRect.minX, y: barRect.minY, width: max(18, w * CGFloat(fill)), height: 18)
            ctx.fill(Path(roundedRect: fillRect, cornerRadius: 9), with: .color((done ? r.accent : r.accent.opacity(0.55))))
        }
    }

    // 11. Kinetic Jolt: High-energy seismic wave damping into a pure still line
    private static func drawKineticJolt(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let accel = OrbitDraw.clamp01(r.telemetry.userAccelerationMagnitude / 1.5)
        let armed = r.state.stage >= 1 || r.isSolved
        let span = r.frame.width * 0.80

        var wave = Path()
        for i in 0...64 {
            let f = Double(i) / 64.0
            let x = r.center.x - span * 0.5 + CGFloat(f) * span
            let amp = (armed ? 8.0 : 12.0) + accel * 48.0
            let y = r.center.y + CGFloat(sin(f * .pi * 9.0 + r.time * 14.0) * sin(f * .pi) * amp)
            if i == 0 { wave.move(to: CGPoint(x: x, y: y)) } else { wave.addLine(to: CGPoint(x: x, y: y)) }
        }
        OrbitDraw.luminousStroke(&ctx, path: wave, color: armed ? r.accent : OrbitPalette.coralPulse, lineWidth: 2.0, glowOpacity: 0.25)
    }

    // 12. Metronome: Twin harmonic oscillators syncing tilt to a live sweeping beat
    private static func drawMetronome(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let pivot = CGPoint(x: r.center.x, y: r.center.y + r.frame.height * 0.26)
        let arm = min(r.frame.width * 0.42, r.frame.height * 0.44)
        let beatAngle = sin(r.state.phase * .pi * 2.0) * 0.82
        let userAngle = max(-1.0, min(1.0, r.telemetry.roll))

        var arc = Path()
        arc.addArc(center: pivot, radius: arm, startAngle: .radians(-.pi * 0.5 - 0.9), endAngle: .radians(-.pi * 0.5 + 0.9), clockwise: false)
        ctx.stroke(arc, with: .color(OrbitPalette.starlight.opacity(0.18)), style: StrokeStyle(lineWidth: 1.0))

        let beatTip = CGPoint(x: pivot.x + CGFloat(sin(beatAngle)) * arm, y: pivot.y - CGFloat(cos(beatAngle)) * arm)
        var beatArm = Path(); beatArm.move(to: pivot); beatArm.addLine(to: beatTip)
        ctx.stroke(beatArm, with: .color(OrbitPalette.starlight.opacity(0.45)), style: StrokeStyle(lineWidth: 1.4, dash: [4, 4]))
        OrbitDraw.celestialBody(&ctx, center: beatTip, radius: 6, color: OrbitPalette.starlight, bloomScale: 2.0)

        let userTip = CGPoint(x: pivot.x + CGFloat(sin(userAngle)) * arm, y: pivot.y - CGFloat(cos(userAngle)) * arm)
        var userArm = Path(); userArm.move(to: pivot); userArm.addLine(to: userTip)
        OrbitDraw.luminousStroke(&ctx, path: userArm, color: r.accent, lineWidth: 2.2, glowOpacity: 0.24)
        OrbitDraw.celestialBody(&ctx, center: userTip, radius: 9, color: r.accent, bloomScale: 2.5)
    }

    // 13. Power Cycle: 3-node energy conduit cycling through conservation -> restore -> radiance
    private static func drawPowerCycle(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let locked = r.isSolved ? 3 : r.state.stage
        let sep = r.frame.width * 0.27
        let pts = [-1, 0, 1].map { CGPoint(x: r.center.x + CGFloat($0) * sep, y: r.center.y) }

        var bus = Path(); bus.move(to: pts[0]); bus.addLine(to: pts[2])
        ctx.stroke(bus, with: .color(OrbitPalette.starlight.opacity(0.22)), style: StrokeStyle(lineWidth: 1.2))

        for (i, pt) in pts.enumerated() {
            let done = i < locked
            let hex = OrbitDraw.polygonPath(center: pt, radius: 24, sides: 6)
            ctx.fill(hex, with: .color(done ? r.accent.opacity(0.28) : OrbitPalette.obsidian))
            OrbitDraw.luminousStroke(&ctx, path: hex, color: done ? r.accent : OrbitPalette.starlight.opacity(0.35), lineWidth: done ? 1.8 : 1.1, glowOpacity: done ? 0.24 : 0)
            if done {
                OrbitDraw.celestialBody(&ctx, center: pt, radius: 6, color: r.accent, bloomScale: 2.2)
            }
        }
    }

    // 14. Flux Sweep: Concentric magnetic field contours expanding & contracting with flux
    private static func drawFluxSweep(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let field = OrbitDraw.clamp01((r.telemetry.magneticFieldMicroTesla - 40.0) / 140.0)
        let maxR = min(r.frame.width, r.frame.height) * 0.34

        for k in 1...4 {
            let rad = maxR * CGFloat(Double(k) / 4.0) * CGFloat(0.72 + field * 0.36)
            OrbitDraw.luminousStroke(&ctx, path: Path(ellipseIn: CGRect(x: r.center.x - rad, y: r.center.y - rad, width: rad * 2, height: rad * 2)),
                                     color: r.accent.opacity(0.24 + field * 0.56), lineWidth: k == 1 ? 1.8 : 1.0, glowOpacity: 0.16)
        }
        OrbitDraw.celestialBody(&ctx, center: r.center, radius: CGFloat(10 + field * 14), color: r.accent, bloomScale: 2.8)
    }

    // 15. Horizon Spin: Full 360° barrel-roll gimbal locking 4 cardinal nodes
    private static func drawHorizonSpin(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let rad = min(r.frame.width, r.frame.height) * 0.30
        let locked = r.isSolved ? 4 : r.state.stage
        OrbitDraw.astrolabeRing(&ctx, center: r.center, radius: rad, color: OrbitPalette.starlight.opacity(0.24), ticks: 24, tickLength: 4)

        var layer = ctx
        layer.translateBy(x: r.center.x, y: r.center.y)
        layer.rotate(by: .radians(r.telemetry.roll))
        var bar = Path(); bar.move(to: CGPoint(x: -rad * 0.92, y: 0)); bar.addLine(to: CGPoint(x: rad * 0.92, y: 0))
        OrbitDraw.luminousStroke(&layer, path: bar, color: r.accent, lineWidth: 2.2, glowOpacity: 0.24)

        for i in 0..<4 {
            let a = Double(i) * (.pi * 0.5) - .pi * 0.5
            let pt = CGPoint(x: r.center.x + CGFloat(cos(a)) * (rad + 16), y: r.center.y + CGFloat(sin(a)) * (rad + 16))
            if i < locked {
                OrbitDraw.celestialBody(&ctx, center: pt, radius: 5.5, color: r.accent, bloomScale: 2.2)
            } else {
                ctx.stroke(Path(ellipseIn: CGRect(x: pt.x - 5, y: pt.y - 5, width: 10, height: 10)),
                           with: .color(OrbitPalette.starlight.opacity(0.32)), style: StrokeStyle(lineWidth: 1.0))
            }
        }
    }

    // 16. Echo Clap: Twin acoustic resonance rings echoing a double clap
    private static func drawEchoClap(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let mic = OrbitDraw.clamp01((Double(r.telemetry.micDecibels) + 60.0) / 60.0)
        let locked = r.isSolved ? 2 : r.state.stage
        let sep = r.frame.width * 0.22

        for i in 0..<2 {
            let cx = r.center.x + (i == 0 ? -sep : sep)
            let done = i < locked
            let rad = CGFloat(24 + (done ? 22 : mic * 28))
            OrbitDraw.luminousStroke(&ctx, path: Path(ellipseIn: CGRect(x: cx - rad, y: r.center.y - rad, width: rad * 2, height: rad * 2)),
                                     color: done ? r.accent : OrbitPalette.starlight.opacity(0.45), lineWidth: 1.8, glowOpacity: done ? 0.25 : 0.10)
            OrbitDraw.celestialBody(&ctx, center: CGPoint(x: cx, y: r.center.y), radius: done ? 10 : 6, color: done ? r.accent : OrbitPalette.starlight, bloomScale: 2.4)
        }
    }

    // 17. Covert Ops: Geometric stealth iris veiling & revealing a dim core
    private static func drawCovertOps(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let rad = min(r.frame.width, r.frame.height) * 0.30
        let dim = 1.0 - OrbitDraw.clamp01(Double(r.telemetry.screenBrightness))
        let covered = r.telemetry.isProximityCovered
        let blades = 8

        for i in 0..<blades {
            let a = Double(i) * (2.0 * .pi / Double(blades))
            let inner = rad * CGFloat(covered ? 0.14 : (0.35 + (1.0 - dim) * 0.25))
            let p1 = CGPoint(x: r.center.x + CGFloat(cos(a)) * rad, y: r.center.y + CGFloat(sin(a)) * rad)
            let p2 = CGPoint(x: r.center.x + CGFloat(cos(a + 0.5)) * inner, y: r.center.y + CGFloat(sin(a + 0.5)) * inner)
            var line = Path(); line.move(to: p1); line.addLine(to: p2)
            OrbitDraw.luminousStroke(&ctx, path: line, color: r.accent.opacity(0.75), lineWidth: 1.5, glowOpacity: 0.18)
        }
        OrbitDraw.astrolabeRing(&ctx, center: r.center, radius: rad, color: OrbitPalette.starlight.opacity(0.24), ticks: 16, tickLength: 4)
        OrbitDraw.celestialBody(&ctx, center: r.center, radius: CGFloat(6 + dim * 10), color: r.accent, bloomScale: 2.4)
    }

    // 18. Gravity Well: 3-axis orbital armillary cycling flat -> upright -> face-down
    private static func drawGravityWell(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let rad = min(r.frame.width, r.frame.height) * 0.30
        let locked = r.isSolved ? 3 : r.state.stage
        let tilt = r.telemetry.pitch

        for (i, rot) in [0.0, .pi / 3.0, -.pi / 3.0].enumerated() {
            var layer = ctx
            layer.translateBy(x: r.center.x, y: r.center.y)
            layer.rotate(by: .radians(rot + tilt * 0.35))
            let rx = rad
            let ry = rad * 0.38
            let active = i <= locked
            OrbitDraw.luminousStroke(&layer, path: Path(ellipseIn: CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2)),
                                     color: active ? r.accent : OrbitPalette.starlight.opacity(0.26), lineWidth: active ? 1.8 : 1.0, glowOpacity: active ? 0.22 : 0)
        }
        OrbitDraw.celestialBody(&ctx, center: r.center, radius: CGFloat(8 + Double(locked) * 3), color: r.accent, bloomScale: 2.6)
    }

    /// Preserved helper signature for any legacy callers.
    static func drawStageBlocks(_ ctx: inout GraphicsContext, theme: SwissTheme, frame: CGRect, stage: Int, total: Int, accent: Color) {
        // Stage indicators are now cleanly integrated into LevelScreen's minimalist harmonic spine.
    }
}
