import SwiftUI

/// Dedicated Swiss-Drafting / Bauhaus Canvas animations for all 18 `KineticSoloPuzzle` levels.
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

    // 1. Pendulum: Swinging bob on protractor arc with 4 beat notches
    private static func drawPendulum(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let pivot = CGPoint(x: r.center.x, y: r.frame.minY + r.frame.height * 0.22)
        let arm = min(r.frame.width * 0.38, r.frame.height * 0.44)
        let angle = max(-1.1, min(1.1, r.telemetry.roll))

        var arc = Path()
        arc.addArc(center: pivot, radius: arm, startAngle: .radians(.pi * 0.5 - 0.95), endAngle: .radians(.pi * 0.5 + 0.95), clockwise: false)
        ctx.stroke(arc, with: .color(r.theme.mutedInk), style: StrokeStyle(lineWidth: 1.5, dash: [5, 5]))

        // Left & right target gates
        for (idx, side) in [-0.78, 0.78].enumerated() {
            let wantThis = (r.state.stage % 2 == 0) ? (idx == 0) : (idx == 1)
            let p = CGPoint(x: pivot.x + CGFloat(sin(side)) * arm, y: pivot.y + CGFloat(cos(side)) * arm)
            let box = CGRect(x: p.x - 10, y: p.y - 10, width: 20, height: 20)
            if wantThis && !r.isSolved {
                ctx.fill(Path(box), with: .color(r.accent.opacity(0.25)))
            }
            ctx.stroke(Path(box), with: .color(wantThis ? r.accent : r.theme.ink), style: StrokeStyle(lineWidth: wantThis ? 2.0 : 1.0))
        }

        // Pendulum arm & bob
        let bob = CGPoint(x: pivot.x + CGFloat(sin(angle)) * arm, y: pivot.y + CGFloat(cos(angle)) * arm)
        var rod = Path()
        rod.move(to: pivot)
        rod.addLine(to: bob)
        ctx.stroke(rod, with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 2.0))
        ctx.fill(Path(ellipseIn: CGRect(x: pivot.x - 4, y: pivot.y - 4, width: 8, height: 8)), with: .color(r.theme.ink))
        ctx.fill(Path(ellipseIn: CGRect(x: bob.x - 14, y: bob.y - 14, width: 28, height: 28)), with: .color(r.accent))
        ctx.stroke(Path(ellipseIn: CGRect(x: bob.x - 14, y: bob.y - 14, width: 28, height: 28)), with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 1.5))

        drawStageBlocks(&ctx, theme: r.theme, frame: r.frame, stage: r.isSolved ? 4 : r.state.stage, total: 4, accent: r.accent)
    }

    // 2. Compass Rose: 4 quadrant wedges filling as yaw rotates
    private static func drawCompassRose(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let radius = min(r.frame.width, r.frame.height) * 0.28
        let locked = r.isSolved ? 4 : r.state.stage

        for q in 0..<4 {
            let start = -.pi * 0.5 + Double(q) * (.pi * 0.5)
            var wedge = Path()
            wedge.move(to: r.center)
            wedge.addArc(center: r.center, radius: radius, startAngle: .radians(start), endAngle: .radians(start + .pi * 0.5), clockwise: false)
            wedge.closeSubpath()
            if q < locked {
                ctx.fill(wedge, with: .color(r.accent.opacity(0.28)))
            }
            ctx.stroke(wedge, with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 1.2))
        }

        // Rotating drafting needle
        let needleAngle = -.pi * 0.5 + r.state.phase * 2.0 * .pi
        let tip = CGPoint(x: r.center.x + CGFloat(cos(needleAngle)) * (radius + 14),
                          y: r.center.y + CGFloat(sin(needleAngle)) * (radius + 14))
        let tail = CGPoint(x: r.center.x - CGFloat(cos(needleAngle)) * (radius * 0.35),
                           y: r.center.y - CGFloat(sin(needleAngle)) * (radius * 0.35))
        var needle = Path()
        needle.move(to: tail)
        needle.addLine(to: tip)
        ctx.stroke(needle, with: .color(r.accent), style: StrokeStyle(lineWidth: 3.0))
        ctx.fill(Path(ellipseIn: CGRect(x: r.center.x - 5, y: r.center.y - 5, width: 10, height: 10)), with: .color(r.theme.ink))
    }

    // 3. Heartbeat: Live ECG pulse strip with 3 beat gates
    private static func drawHeartbeat(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let w = r.frame.width * 0.80
        let left = r.center.x - w * 0.5
        let baseY = r.center.y
        let amp: CGFloat = r.telemetry.isProximityCovered ? 58 : 14

        var wave = Path()
        let samples = 64
        for i in 0...samples {
            let t = Double(i) / Double(samples)
            let x = left + CGFloat(t) * w
            let pulse = sin((t * 6.0 - r.time * 2.4) * .pi)
            let spike = pow(max(0, pulse), 6) * Double(amp)
            let y = baseY - CGFloat(spike) + CGFloat(sin(t * 18 + r.time * 4) * 3)
            if i == 0 { wave.move(to: CGPoint(x: x, y: y)) } else { wave.addLine(to: CGPoint(x: x, y: y)) }
        }
        ctx.stroke(wave, with: .color(r.telemetry.isProximityCovered ? r.accent : r.theme.ink), style: StrokeStyle(lineWidth: 2.2))

        // 3 pulse gates
        let locked = r.isSolved ? 3 : r.state.stage
        for i in 0..<3 {
            let gx = left + w * CGFloat(Double(i) + 0.5) / 3.0
            let gate = CGRect(x: gx - 18, y: baseY + 42, width: 36, height: 16)
            if i < locked { ctx.fill(Path(gate), with: .color(r.accent)) }
            ctx.stroke(Path(gate), with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 1.5))
        }
    }

    // 4. Staircase: 3 architectural terrace steps with rising plumb line
    private static func drawStaircase(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let w = r.frame.width * 0.72
        let h = r.frame.height * 0.46
        let originX = r.center.x - w * 0.5
        let baseY = r.center.y + h * 0.5
        let locked = r.isSolved ? 3 : r.state.stage

        for step in 0..<3 {
            let sx = originX + CGFloat(step) * (w / 3.0)
            let sh = h * CGFloat(step + 1) / 3.0
            let rect = CGRect(x: sx, y: baseY - sh, width: w / 3.0 - 6, height: sh)
            if step < locked {
                ctx.fill(Path(rect), with: .color(r.accent.opacity(0.30)))
            } else {
                r.theme.drawDiagonalHatch(context: &ctx, rect: rect, spacing: 8)
            }
            ctx.stroke(Path(rect), with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 1.5))
        }

        // Live altitude horizontal datum line
        let elevY = baseY - h * CGFloat(clamp01(r.state.phase))
        var datum = Path()
        datum.move(to: CGPoint(x: originX - 14, y: elevY))
        datum.addLine(to: CGPoint(x: originX + w + 14, y: elevY))
        ctx.stroke(datum, with: .color(r.accent), style: StrokeStyle(lineWidth: 2.5))
    }

    // 5. Whisper Shout: Contracting silence chamber -> radiating burst
    private static func drawWhisperShout(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let maxR = min(r.frame.width, r.frame.height) * 0.30
        if r.state.stage == 0 && !r.isSolved {
            let shrink = maxR * CGFloat(1.0 - r.state.phase * 0.65)
            ctx.stroke(Path(ellipseIn: CGRect(x: r.center.x - maxR, y: r.center.y - maxR, width: maxR * 2, height: maxR * 2)),
                       with: .color(r.theme.mutedInk), style: StrokeStyle(lineWidth: 1.0, dash: [4, 4]))
            ctx.stroke(Path(ellipseIn: CGRect(x: r.center.x - shrink, y: r.center.y - shrink, width: shrink * 2, height: shrink * 2)),
                       with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 2.0))
        } else {
            let burst = r.isSolved ? 1.0 : r.state.phase
            let rays = 12
            for i in 0..<rays {
                let a = Double(i) * (2.0 * .pi / Double(rays)) + r.time * 0.3
                let inner = maxR * 0.25
                let outer = maxR * CGFloat(0.4 + burst * 0.75)
                var ray = Path()
                ray.move(to: CGPoint(x: r.center.x + CGFloat(cos(a)) * inner, y: r.center.y + CGFloat(sin(a)) * inner))
                ray.addLine(to: CGPoint(x: r.center.x + CGFloat(cos(a)) * outer, y: r.center.y + CGFloat(sin(a)) * outer))
                ctx.stroke(ray, with: .color(r.accent), style: StrokeStyle(lineWidth: 3.0))
            }
        }
        let coreR: CGFloat = 14
        ctx.fill(Path(ellipseIn: CGRect(x: r.center.x - coreR, y: r.center.y - coreR, width: coreR * 2, height: coreR * 2)),
                 with: .color(r.state.stage >= 1 ? r.accent : r.theme.ink))
    }

    // 6. Morse Dash: Dot - Dash - Dot telegraph blocks
    private static func drawMorseDash(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let locked = r.isSolved ? 3 : r.state.stage
        let shapes: [(CGFloat, CGFloat)] = [(-86, 26), (0, 74), (86, 26)]
        for (i, spec) in shapes.enumerated() {
            let rect = CGRect(x: r.center.x + spec.0 - spec.1 * 0.5, y: r.center.y - 16, width: spec.1, height: 32)
            if i < locked {
                ctx.fill(Path(rect), with: .color(r.accent))
            } else if i == locked && r.telemetry.isProximityCovered {
                let fillW = spec.1 * CGFloat(clamp01(r.state.phase))
                ctx.fill(Path(CGRect(x: rect.minX, y: rect.minY, width: fillW, height: rect.height)), with: .color(r.accent.opacity(0.6)))
            }
            ctx.stroke(Path(rect), with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 2.0))
        }
        // Live hold ruler below
        let barW = r.frame.width * 0.65
        let barRect = CGRect(x: r.center.x - barW * 0.5, y: r.center.y + 44, width: barW, height: 10)
        ctx.fill(Path(CGRect(x: barRect.minX, y: barRect.minY, width: barW * CGFloat(clamp01(r.state.phase)), height: 10)), with: .color(r.accent))
        ctx.stroke(Path(barRect), with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 1.0))
    }

    // 7. Coin Flip: Isometric card rotating across horizontal axis
    private static func drawCoinFlip(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let cardW = min(r.frame.width * 0.44, 150)
        let cosTilt = max(0.08, abs(r.telemetry.gravityZ))
        let cardH = cardW * 1.25 * CGFloat(cosTilt)
        let card = CGRect(x: r.center.x - cardW * 0.5, y: r.center.y - cardH * 0.5, width: cardW, height: cardH)

        if r.telemetry.isFaceDown {
            ctx.fill(Path(card), with: .color(r.theme.ink))
        } else {
            r.theme.drawDiagonalHatch(context: &ctx, rect: card, spacing: 8)
            ctx.fill(Path(card), with: .color(r.accent.opacity(0.18)))
        }
        ctx.stroke(Path(card), with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 2.0))

        // Horizon axis
        var axis = Path()
        axis.move(to: CGPoint(x: r.frame.minX + 20, y: r.center.y))
        axis.addLine(to: CGPoint(x: r.frame.maxX - 20, y: r.center.y))
        ctx.stroke(axis, with: .color(r.theme.mutedInk), style: StrokeStyle(lineWidth: 1.0, dash: [4, 4]))

        drawStageBlocks(&ctx, theme: r.theme, frame: r.frame, stage: r.isSolved ? 3 : r.state.stage, total: 3, accent: r.accent)
    }

    // 8. Shutter: Camera aperture blades snapping closed on screenshot
    private static func drawShutter(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let outerR = min(r.frame.width, r.frame.height) * 0.28
        let blades = 6
        let closed = r.isSolved ? 1.0 : (r.state.stage >= 1 ? 0.55 : r.state.phase * 0.35)
        let innerR = outerR * CGFloat(1.0 - closed * 0.85)

        ctx.stroke(Path(ellipseIn: CGRect(x: r.center.x - outerR, y: r.center.y - outerR, width: outerR * 2, height: outerR * 2)),
                   with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 2.0))

        for i in 0..<blades {
            let a1 = Double(i) * (2.0 * .pi / Double(blades))
            let a2 = a1 + 1.15
            let p1 = CGPoint(x: r.center.x + CGFloat(cos(a1)) * outerR, y: r.center.y + CGFloat(sin(a1)) * outerR)
            let p2 = CGPoint(x: r.center.x + CGFloat(cos(a2)) * innerR, y: r.center.y + CGFloat(sin(a2)) * innerR)
            var blade = Path()
            blade.move(to: p1)
            blade.addLine(to: p2)
            ctx.stroke(blade, with: .color(r.state.stage >= 1 ? r.accent : r.theme.ink), style: StrokeStyle(lineWidth: 2.0))
        }
        ctx.fill(Path(ellipseIn: CGRect(x: r.center.x - innerR, y: r.center.y - innerR, width: innerR * 2, height: innerR * 2)),
                 with: .color(r.isSolved ? r.accent : r.accent.opacity(0.15)))
        drawStageBlocks(&ctx, theme: r.theme, frame: r.frame, stage: r.isSolved ? 2 : r.state.stage, total: 2, accent: r.accent)
    }

    // 9. Dimmer Sweep: Tri-band optical aperture columns (low, high, mid)
    private static func drawDimmerSweep(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let colW = min(40, r.frame.width * 0.18)
        let colH = r.frame.height * 0.48
        let spacing = r.frame.width * 0.28
        let targets: [CGFloat] = [0.12, 0.88, 0.50]
        let locked = r.isSolved ? 3 : r.state.stage
        let live = CGFloat(clamp01(Double(r.telemetry.screenBrightness)))

        for i in 0..<3 {
            let cx = r.center.x + CGFloat(i - 1) * spacing
            let rect = CGRect(x: cx - colW * 0.5, y: r.center.y - colH * 0.5, width: colW, height: colH)
            let fillLevel = i < locked ? targets[i] : (i == locked ? live : 0)
            if fillLevel > 0.01 {
                let fh = colH * fillLevel
                ctx.fill(Path(CGRect(x: rect.minX, y: rect.maxY - fh, width: colW, height: fh)),
                         with: .color(i <= locked ? r.accent : r.theme.mutedInk))
            }
            ctx.stroke(Path(rect), with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 1.5))
            let ty = rect.maxY - colH * targets[i]
            var tick = Path()
            tick.move(to: CGPoint(x: rect.minX - 5, y: ty))
            tick.addLine(to: CGPoint(x: rect.maxX + 5, y: ty))
            ctx.stroke(tick, with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 2.0))
        }
    }

    // 10. Volume Ladder: Stepped attenuator dial with 3 rungs
    private static func drawVolumeLadder(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let locked = r.isSolved ? 3 : r.state.stage
        let vol = CGFloat(clamp01(Double(r.telemetry.outputVolume)))
        let w = r.frame.width * 0.68
        let left = r.center.x - w * 0.5

        for i in 0..<3 {
            let y = r.center.y + 60 - CGFloat(i) * 60
            let rw = w * CGFloat(0.45 + Double(i) * 0.25)
            let rect = CGRect(x: left, y: y - 16, width: rw, height: 32)
            if i < locked {
                ctx.fill(Path(rect), with: .color(r.accent))
            } else if i == locked {
                ctx.fill(Path(CGRect(x: rect.minX, y: rect.minY, width: rw * vol, height: 32)), with: .color(r.accent.opacity(0.45)))
            }
            ctx.stroke(Path(rect), with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 1.8))
        }
    }

    // 11. Kinetic Jolt: Seismograph trace spiking then clamping flat
    private static func drawKineticJolt(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let w = r.frame.width * 0.80
        let left = r.center.x - w * 0.5
        let accel = min(1.5, r.telemetry.userAccelerationMagnitude)
        let armed = r.state.stage >= 1

        // Calm calibration corridor
        let corridor = CGRect(x: left, y: r.center.y - 16, width: w, height: 32)
        if armed { ctx.fill(Path(corridor), with: .color(r.accent.opacity(0.18))) }
        ctx.stroke(Path(corridor), with: .color(armed ? r.accent : r.theme.mutedInk), style: StrokeStyle(lineWidth: 1.5))

        var trace = Path()
        for i in 0...60 {
            let t = Double(i) / 60.0
            let x = left + CGFloat(t) * w
            let amp = armed ? accel * 40.0 : max(8.0, accel * 75.0)
            let y = r.center.y + CGFloat(sin(t * 28.0 + r.time * 18.0) * amp)
            if i == 0 { trace.move(to: CGPoint(x: x, y: y)) } else { trace.addLine(to: CGPoint(x: x, y: y)) }
        }
        ctx.stroke(trace, with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 2.0))
        drawStageBlocks(&ctx, theme: r.theme, frame: r.frame, stage: r.isSolved ? 2 : r.state.stage, total: 2, accent: r.accent)
    }

    // 12. Metronome: Oscillating beat bar with live tilt needle
    private static func drawMetronome(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let base = CGPoint(x: r.center.x, y: r.center.y + 85)
        let len: CGFloat = min(r.frame.width * 0.42, 145)
        let wantLeft = r.state.flagA
        let beatAngle: Double = wantLeft ? -0.65 : 0.65

        // Target beat ghost rod
        let beatTip = CGPoint(x: base.x + CGFloat(sin(beatAngle)) * len, y: base.y - CGFloat(cos(beatAngle)) * len)
        var ghost = Path()
        ghost.move(to: base)
        ghost.addLine(to: beatTip)
        ctx.stroke(ghost, with: .color(r.accent), style: StrokeStyle(lineWidth: 4.0))
        ctx.fill(Path(ellipseIn: CGRect(x: beatTip.x - 10, y: beatTip.y - 10, width: 20, height: 20)), with: .color(r.accent.opacity(0.35)))

        // Live player tilt rod
        let liveAngle = max(-1.0, min(1.0, r.telemetry.roll))
        let liveTip = CGPoint(x: base.x + CGFloat(sin(liveAngle)) * len, y: base.y - CGFloat(cos(liveAngle)) * len)
        var rod = Path()
        rod.move(to: base)
        rod.addLine(to: liveTip)
        ctx.stroke(rod, with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 2.2))
        ctx.fill(Path(CGRect(x: liveTip.x - 6, y: liveTip.y - 6, width: 12, height: 12)), with: .color(r.theme.ink))

        drawStageBlocks(&ctx, theme: r.theme, frame: r.frame, stage: r.isSolved ? 4 : r.state.stage, total: 4, accent: r.accent)
    }

    // 13. Power Cycle: Circuit breaker schematic with capacitor & lamp
    private static func drawPowerCycle(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let w = r.frame.width * 0.72
        let left = r.center.x - w * 0.5
        let locked = r.isSolved ? 3 : r.state.stage

        // Busbar line
        var bus = Path()
        bus.move(to: CGPoint(x: left, y: r.center.y))
        bus.addLine(to: CGPoint(x: left + w, y: r.center.y))
        ctx.stroke(bus, with: .color(r.theme.mutedInk), style: StrokeStyle(lineWidth: 2.0))

        // 3 circuit nodes: Breaker (LPM ON) -> Release (LPM OFF) -> Lamp (Bright)
        for i in 0..<3 {
            let x = left + w * CGFloat(i) / 2.0
            let nodeRect = CGRect(x: x - 22, y: r.center.y - 22, width: 44, height: 44)
            if i < locked {
                ctx.fill(Path(nodeRect), with: .color(r.accent))
            } else if i == locked {
                ctx.fill(Path(nodeRect), with: .color(r.accent.opacity(0.22)))
            }
            ctx.stroke(Path(nodeRect), with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 2.0))
        }
    }

    // 14. Flux Sweep: Magnetic hysteresis curve + live field indicator
    private static func drawFluxSweep(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let radius = min(r.frame.width, r.frame.height) * 0.27
        let fieldNorm = clamp01((r.telemetry.magneticFieldMicroTesla - 40.0) / 110.0)

        for ring in 1...4 {
            let rr = radius * CGFloat(ring) / 4.0 * CGFloat(0.75 + fieldNorm * 0.45)
            ctx.stroke(Path(ellipseIn: CGRect(x: r.center.x - rr, y: r.center.y - rr, width: rr * 2, height: rr * 2)),
                       with: .color(r.state.stage >= 1 ? r.accent : r.theme.ink.opacity(0.55)), style: StrokeStyle(lineWidth: 1.5))
        }
        let core = CGFloat(12 + fieldNorm * 28)
        ctx.fill(Path(CGRect(x: r.center.x - core * 0.5, y: r.center.y - core * 0.5, width: core, height: core)),
                 with: .color(r.accent))
        drawStageBlocks(&ctx, theme: r.theme, frame: r.frame, stage: r.isSolved ? 3 : r.state.stage, total: 3, accent: r.accent)
    }

    // 15. Horizon Spin: Artificial horizon gimbal with 4 roll checkpoints
    private static func drawHorizonSpin(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let radius = min(r.frame.width, r.frame.height) * 0.27
        let roll = r.telemetry.roll
        let locked = r.isSolved ? 4 : r.state.stage

        ctx.stroke(Path(ellipseIn: CGRect(x: r.center.x - radius, y: r.center.y - radius, width: radius * 2, height: radius * 2)),
                   with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 2.0))

        // Rotating horizon line
        let dx = CGFloat(cos(roll)) * radius
        let dy = CGFloat(sin(roll)) * radius
        var horizon = Path()
        horizon.move(to: CGPoint(x: r.center.x - dx, y: r.center.y - dy))
        horizon.addLine(to: CGPoint(x: r.center.x + dx, y: r.center.y + dy))
        ctx.stroke(horizon, with: .color(r.accent), style: StrokeStyle(lineWidth: 3.0))

        // 4 quadrant ticks
        for i in 0..<4 {
            let a = Double(i) * (.pi * 0.5)
            let p = CGPoint(x: r.center.x + CGFloat(cos(a)) * (radius + 14), y: r.center.y + CGFloat(sin(a)) * (radius + 14))
            let sq = CGRect(x: p.x - 6, y: p.y - 6, width: 12, height: 12)
            if i < locked { ctx.fill(Path(sq), with: .color(r.accent)) }
            ctx.stroke(Path(sq), with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 1.5))
        }
    }

    // 16. Echo Clap: Dual-peak acoustic analyzer
    private static func drawEchoClap(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let w = r.frame.width * 0.74
        let left = r.center.x - w * 0.5
        let locked = r.isSolved ? 2 : r.state.stage
        let micNorm = clamp01((Double(r.telemetry.micDecibels) + 60.0) / 45.0)

        for i in 0..<2 {
            let cx = left + w * (i == 0 ? 0.28 : 0.72)
            let colH = r.frame.height * 0.42
            let rect = CGRect(x: cx - 28, y: r.center.y - colH * 0.5, width: 56, height: colH)
            let h = i < locked ? colH : (i == locked ? colH * CGFloat(micNorm) : 0)
            if h > 1 {
                ctx.fill(Path(CGRect(x: rect.minX, y: rect.maxY - h, width: 56, height: h)), with: .color(r.accent))
            }
            ctx.stroke(Path(rect), with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 2.0))
        }
    }

    // 17. Covert Ops: Venetian stealth louvers
    private static func drawCovertOps(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let side = min(r.frame.width * 0.72, r.frame.height * 0.44)
        let box = CGRect(x: r.center.x - side * 0.5, y: r.center.y - side * 0.5, width: side, height: side)
        let slats = 6
        let slatH = box.height / CGFloat(slats)
        let closedRatio: CGFloat = r.telemetry.isProximityCovered ? 0.92 : CGFloat(1.0 - clamp01(Double(r.telemetry.screenBrightness))) * 0.75

        for i in 0..<slats {
            let y = box.minY + CGFloat(i) * slatH
            let h = max(4, slatH * closedRatio)
            ctx.fill(Path(CGRect(x: box.minX + 4, y: y + (slatH - h) * 0.5, width: box.width - 8, height: h)),
                     with: .color(r.state.stage >= 1 ? r.accent : r.theme.ink))
        }
        ctx.stroke(Path(box), with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 2.0))
        drawStageBlocks(&ctx, theme: r.theme, frame: r.frame, stage: r.isSolved ? 2 : r.state.stage, total: 2, accent: r.accent)
    }

    // 18. Gravity Well: 3 orthogonal gimbal rings (Flat, Upright, Inverted)
    private static func drawGravityWell(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let baseR = min(r.frame.width, r.frame.height) * 0.27
        let locked = r.isSolved ? 3 : r.state.stage
        let scales: [(CGFloat, CGFloat)] = [(1.0, 0.38), (0.38, 1.0), (0.85, 0.85)]

        for (i, s) in scales.enumerated() {
            let rw = baseR * 2 * s.0
            let rh = baseR * 2 * s.1
            let rect = CGRect(x: r.center.x - rw * 0.5, y: r.center.y - rh * 0.5, width: rw, height: rh)
            ctx.stroke(Path(ellipseIn: rect),
                       with: .color(i < locked ? r.accent : (i == locked ? r.theme.ink : r.theme.mutedInk)),
                       style: StrokeStyle(lineWidth: i < locked ? 3.0 : 1.5))
        }
        drawStageBlocks(&ctx, theme: r.theme, frame: r.frame, stage: locked, total: 3, accent: r.accent)
    }

    // MARK: - Shared Architectural Stage Strip

    static func drawStageBlocks(
        _ ctx: inout GraphicsContext,
        theme: SwissTheme,
        frame: CGRect,
        stage: Int,
        total: Int,
        accent: Color
    ) {
        guard total > 1 else { return }
        let blockW: CGFloat = 22
        let spacing: CGFloat = 8
        let totalW = CGFloat(total) * blockW + CGFloat(total - 1) * spacing
        let startX = frame.midX - totalW * 0.5
        let y = frame.maxY - 28
        for i in 0..<total {
            let rect = CGRect(x: startX + CGFloat(i) * (blockW + spacing), y: y, width: blockW, height: 8)
            if i < stage {
                ctx.fill(Path(rect), with: .color(accent))
            }
            ctx.stroke(Path(rect), with: .color(theme.ink), style: StrokeStyle(lineWidth: 1.0))
        }
    }
}
