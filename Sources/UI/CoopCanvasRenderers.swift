import SwiftUI

/// Dedicated role-aware Swiss-Drafting / Bauhaus Canvas animations for all 18 `KineticCoopPuzzle` levels.
enum CoopCanvasRenderers {
    struct RenderInput {
        let theme: SwissTheme
        let frame: CGRect
        let center: CGPoint
        let time: TimeInterval
        let role: PlayerRole
        let alpha: TelemetryPacket
        let beta: TelemetryPacket
        let uwb: UWBState
        let state: PuzzleSessionState
        let progress: Double
        let closeness: Double
        let isSolved: Bool
        let isOccluded: Bool
        let accent: Color
    }

    static func draw(
        mechanic: KineticCoopPuzzle.Mechanic,
        context: inout GraphicsContext,
        input: RenderInput
    ) {
        switch mechanic {
        case .syncPulse: drawSyncPulse(&context, input)
        case .passingBaton: drawPassingBaton(&context, input)
        case .duetEcho: drawDuetEcho(&context, input)
        case .waltz: drawWaltz(&context, input)
        case .counterSpin: drawCounterSpin(&context, input)
        case .lightWave: drawLightWave(&context, input)
        case .accord: drawAccord(&context, input)
        case .orbit: drawOrbit(&context, input)
        case .domino: drawDomino(&context, input)
        case .volumeChorus: drawVolumeChorus(&context, input)
        case .flipFlop: drawFlipFlop(&context, input)
        case .powerHandoff: drawPowerHandoff(&context, input)
        case .elevator: drawElevator(&context, input)
        case .magneticBridge: drawMagneticBridge(&context, input)
        case .shutterDuo: drawShutterDuo(&context, input)
        case .silentMarch: drawSilentMarch(&context, input)
        case .prismLock: drawPrismLock(&context, input)
        case .crescendo: drawCrescendo(&context, input)
        }
    }

    // 1. Sync Pulse: Twin converging shockwave rings for A & B shakes
    private static func drawSyncPulse(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let locked = r.isSolved ? 3 : r.state.stage
        let aAmp = clamp01(r.alpha.userAccelerationMagnitude / 0.85)
        let bAmp = clamp01(r.beta.userAccelerationMagnitude / 0.85)
        let maxR = min(r.frame.width, r.frame.height) * 0.28

        for (offsetY, amp, isLocal) in [(-48.0, aAmp, r.role == .alpha), (48.0, bAmp, r.role == .beta)] {
            let cy = r.center.y + CGFloat(offsetY)
            let rr = CGFloat(22 + amp * Double(maxR * 0.65))
            ctx.stroke(Path(ellipseIn: CGRect(x: r.center.x - rr, y: cy - rr, width: rr * 2, height: rr * 2)),
                       with: .color(isLocal ? r.accent : r.theme.ink), style: StrokeStyle(lineWidth: isLocal ? 2.5 : 1.5))
        }
        // Center lock diamond
        let dR = CGFloat(10 + Double(locked) * 8)
        var d = Path()
        d.move(to: CGPoint(x: r.center.x, y: r.center.y - dR))
        d.addLine(to: CGPoint(x: r.center.x + dR, y: r.center.y))
        d.addLine(to: CGPoint(x: r.center.x, y: r.center.y + dR))
        d.addLine(to: CGPoint(x: r.center.x - dR, y: r.center.y))
        d.closeSubpath()
        ctx.fill(d, with: .color(r.accent.opacity(0.35 + Double(locked) * 0.2)))
        ctx.stroke(d, with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 1.5))

        SoloCanvasRenderers.drawStageBlocks(&ctx, theme: r.theme, frame: r.frame, stage: locked, total: 3, accent: r.accent)
    }

    // 2. Passing Baton: Luminous baton shuttling between A and B gates
    private static func drawPassingBaton(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let trackW = r.frame.width * 0.72
        let left = r.center.x - trackW * 0.5
        let locked = r.isSolved ? 4 : r.state.stage
        let wantA = locked.isMultiple(of: 2)

        var track = Path()
        track.move(to: CGPoint(x: left, y: r.center.y))
        track.addLine(to: CGPoint(x: left + trackW, y: r.center.y))
        ctx.stroke(track, with: .color(r.theme.mutedInk), style: StrokeStyle(lineWidth: 2.0))

        // Gate A (left) and Gate B (right)
        let gateA = CGRect(x: left - 14, y: r.center.y - 36, width: 28, height: 72)
        let gateB = CGRect(x: left + trackW - 14, y: r.center.y - 36, width: 28, height: 72)
        if r.state.flagA { ctx.fill(Path(gateA), with: .color(r.accent)) }
        if r.state.flagB { ctx.fill(Path(gateB), with: .color(r.accent)) }
        ctx.stroke(Path(gateA), with: .color(wantA ? r.accent : r.theme.ink), style: StrokeStyle(lineWidth: 2.0))
        ctx.stroke(Path(gateB), with: .color(!wantA ? r.accent : r.theme.ink), style: StrokeStyle(lineWidth: 2.0))

        // Shuttling baton square
        let batonX = wantA ? left + trackW * 0.22 : left + trackW * 0.78
        ctx.fill(Path(CGRect(x: batonX - 14, y: r.center.y - 14, width: 28, height: 28)), with: .color(r.accent))
        SoloCanvasRenderers.drawStageBlocks(&ctx, theme: r.theme, frame: r.frame, stage: locked, total: 4, accent: r.accent)
    }

    // 3. Duet Echo: Alternating call-and-response acoustic arcs
    private static func drawDuetEcho(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let locked = r.isSolved ? 3 : r.state.stage
        let aX = r.center.x - r.frame.width * 0.20
        let bX = r.center.x + r.frame.width * 0.20
        let maxRingR = min(r.frame.width * 0.24, r.frame.height * 0.22)
        let aNorm = clamp01((Double(r.alpha.micDecibels) + 55.0) / 35.0)
        let bNorm = clamp01((Double(r.beta.micDecibels) + 55.0) / 35.0)

        for ring in 1...3 {
            let ra = maxRingR * CGFloat(ring) / 3.0 * CGFloat(0.45 + aNorm * 0.55)
            let rb = maxRingR * CGFloat(ring) / 3.0 * CGFloat(0.45 + bNorm * 0.55)
            ctx.stroke(Path(ellipseIn: CGRect(x: aX - ra, y: r.center.y - ra, width: ra * 2, height: ra * 2)),
                       with: .color(r.state.flagA ? r.accent : r.theme.mutedInk), style: StrokeStyle(lineWidth: 1.5))
            ctx.stroke(Path(ellipseIn: CGRect(x: bX - rb, y: r.center.y - rb, width: rb * 2, height: rb * 2)),
                       with: .color(r.state.flagB ? r.accent : r.theme.mutedInk), style: StrokeStyle(lineWidth: 1.5))
        }
        ctx.fill(Path(CGRect(x: aX - 6, y: r.center.y - 6, width: 12, height: 12)), with: .color(r.role == .alpha ? r.accent : r.theme.ink))
        ctx.fill(Path(CGRect(x: bX - 6, y: r.center.y - 6, width: 12, height: 12)), with: .color(r.role == .beta ? r.accent : r.theme.ink))
        SoloCanvasRenderers.drawStageBlocks(&ctx, theme: r.theme, frame: r.frame, stage: locked, total: 3, accent: r.accent)
    }

    // 4. Waltz: Paired protractors tilting in unison with parallel bar
    private static func drawWaltz(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let locked = r.isSolved ? 3 : r.state.stage
        let barLen: CGFloat = min(r.frame.width * 0.26, 84)
        let pts = [
            (CGPoint(x: r.center.x - 56, y: r.center.y), r.alpha.roll, r.role == .alpha),
            (CGPoint(x: r.center.x + 56, y: r.center.y), r.beta.roll, r.role == .beta)
        ]
        for (c, roll, isLocal) in pts {
            let dx = CGFloat(cos(roll)) * barLen * 0.5
            let dy = CGFloat(sin(roll)) * barLen * 0.5
            var line = Path()
            line.move(to: CGPoint(x: c.x - dx, y: c.y - dy))
            line.addLine(to: CGPoint(x: c.x + dx, y: c.y + dy))
            ctx.stroke(line, with: .color(isLocal ? r.accent : r.theme.ink), style: StrokeStyle(lineWidth: 3.0))
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - barLen * 0.5, y: c.y - barLen * 0.5, width: barLen, height: barLen)),
                       with: .color(r.theme.hairline), style: StrokeStyle(lineWidth: 1.0))
        }
        SoloCanvasRenderers.drawStageBlocks(&ctx, theme: r.theme, frame: r.frame, stage: locked, total: 3, accent: r.accent)
    }

    // 5. Counter Spin: Interlocking twin drafting gears spinning opposite
    private static func drawCounterSpin(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let gearR = min(r.frame.width * 0.19, 64)
        let leftC = CGPoint(x: r.center.x - gearR * 0.92, y: r.center.y)
        let rightC = CGPoint(x: r.center.x + gearR * 0.92, y: r.center.y)
        drawGear(&ctx, center: leftC, radius: gearR, angle: r.alpha.yaw, color: r.role == .alpha ? r.accent : r.theme.ink)
        drawGear(&ctx, center: rightC, radius: gearR, angle: r.beta.yaw, color: r.role == .beta ? r.accent : r.theme.ink)
        SoloCanvasRenderers.drawStageBlocks(&ctx, theme: r.theme, frame: r.frame, stage: r.isSolved ? 2 : r.state.stage, total: 2, accent: r.accent)
    }

    private static func drawGear(_ ctx: inout GraphicsContext, center: CGPoint, radius: CGFloat, angle: Double, color: Color) {
        ctx.stroke(Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)),
                   with: .color(color), style: StrokeStyle(lineWidth: 2.0))
        for i in 0..<8 {
            let a = angle + Double(i) * (.pi / 4.0)
            var tooth = Path()
            tooth.move(to: CGPoint(x: center.x + CGFloat(cos(a)) * (radius - 6), y: center.y + CGFloat(sin(a)) * (radius - 6)))
            tooth.addLine(to: CGPoint(x: center.x + CGFloat(cos(a)) * (radius + 8), y: center.y + CGFloat(sin(a)) * (radius + 8)))
            ctx.stroke(tooth, with: .color(color), style: StrokeStyle(lineWidth: 2.5))
        }
    }

    // 6. Light Wave: Photometric beam passing from A column to B column
    private static func drawLightWave(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let colW: CGFloat = 52
        let colH = r.frame.height * 0.48
        let aRect = CGRect(x: r.center.x - 86, y: r.center.y - colH * 0.5, width: colW, height: colH)
        let bRect = CGRect(x: r.center.x + 34, y: r.center.y - colH * 0.5, width: colW, height: colH)

        let aH = colH * CGFloat(clamp01(Double(r.alpha.screenBrightness)))
        let bH = colH * CGFloat(clamp01(Double(r.beta.screenBrightness)))
        ctx.fill(Path(CGRect(x: aRect.minX, y: aRect.maxY - aH, width: colW, height: aH)), with: .color(r.role == .alpha ? r.accent : r.theme.ink.opacity(0.6)))
        ctx.fill(Path(CGRect(x: bRect.minX, y: bRect.maxY - bH, width: colW, height: bH)), with: .color(r.role == .beta ? r.accent : r.theme.ink.opacity(0.6)))
        ctx.stroke(Path(aRect), with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 1.8))
        ctx.stroke(Path(bRect), with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 1.8))

        // Photometric connecting bridge
        var beam = Path()
        beam.move(to: CGPoint(x: aRect.maxX, y: aRect.maxY - aH))
        beam.addLine(to: CGPoint(x: bRect.minX, y: bRect.maxY - bH))
        ctx.stroke(beam, with: .color(r.accent), style: StrokeStyle(lineWidth: 2.5))
        SoloCanvasRenderers.drawStageBlocks(&ctx, theme: r.theme, frame: r.frame, stage: r.isSolved ? 3 : r.state.stage, total: 3, accent: r.accent)
    }

    // 7. Accord: UWB sliding calipers across 3 distance bands
    private static func drawAccord(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let railW = r.frame.width * 0.76
        let left = r.center.x - railW * 0.5
        let dist = Double(r.uwb.distanceMeters ?? 1.5)
        let norm = clamp01(dist / 2.4)
        let spread = CGFloat(norm) * (railW * 0.45)

        var rail = Path()
        rail.move(to: CGPoint(x: left, y: r.center.y))
        rail.addLine(to: CGPoint(x: left + railW, y: r.center.y))
        ctx.stroke(rail, with: .color(r.theme.mutedInk), style: StrokeStyle(lineWidth: 1.5))

        let calA = CGRect(x: r.center.x - spread - 10, y: r.center.y - 42, width: 10, height: 84)
        let calB = CGRect(x: r.center.x + spread, y: r.center.y - 42, width: 10, height: 84)
        let color = r.isOccluded ? r.theme.mutedInk : r.accent
        ctx.fill(Path(calA), with: .color(color))
        ctx.fill(Path(calB), with: .color(color))
        SoloCanvasRenderers.drawStageBlocks(&ctx, theme: r.theme, frame: r.frame, stage: r.isSolved ? 3 : r.state.stage, total: 3, accent: r.accent)
    }

    // 8. Orbit: Polar radar plot sweeping left -> center -> right
    private static func drawOrbit(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let radius = min(r.frame.width, r.frame.height) * 0.28
        let locked = r.isSolved ? 3 : r.state.stage
        ctx.stroke(Path(ellipseIn: CGRect(x: r.center.x - radius, y: r.center.y - radius, width: radius * 2, height: radius * 2)),
                   with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 1.5))

        let dirX = Double(r.uwb.direction?.x ?? 0)
        let angle = -.pi * 0.5 + max(-1.0, min(1.0, dirX)) * 1.1
        let pt = CGPoint(x: r.center.x + CGFloat(cos(angle)) * radius, y: r.center.y + CGFloat(sin(angle)) * radius)
        var ray = Path()
        ray.move(to: r.center)
        ray.addLine(to: pt)
        ctx.stroke(ray, with: .color(r.isOccluded ? r.theme.mutedInk : r.accent), style: StrokeStyle(lineWidth: 2.5))
        ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 8, y: pt.y - 8, width: 16, height: 16)), with: .color(r.accent))
        SoloCanvasRenderers.drawStageBlocks(&ctx, theme: r.theme, frame: r.frame, stage: locked, total: 3, accent: r.accent)
    }

    // 9. Domino: Two vertical slabs hinging down sequentially
    private static func drawDomino(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let baseY = r.center.y + 56
        let slabH = min(r.frame.width * 0.32, r.frame.height * 0.26)
        let aAngle = max(0, min(.pi * 0.5, (.pi * 0.5) - r.alpha.pitch))
        let bAngle = max(0, min(.pi * 0.5, (.pi * 0.5) - r.beta.pitch))

        var floorLine = Path()
        floorLine.move(to: CGPoint(x: r.frame.minX + 24, y: baseY))
        floorLine.addLine(to: CGPoint(x: r.frame.maxX - 24, y: baseY))
        ctx.stroke(floorLine, with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 2.0))

        for (x, ang, isLocal) in [(r.center.x - r.frame.width * 0.26, aAngle, r.role == .alpha), (r.center.x + r.frame.width * 0.06, bAngle, r.role == .beta)] {
            let tip = CGPoint(x: x + CGFloat(sin(ang)) * slabH, y: baseY - CGFloat(cos(ang)) * slabH)
            var slab = Path()
            slab.move(to: CGPoint(x: x, y: baseY))
            slab.addLine(to: tip)
            ctx.stroke(slab, with: .color(isLocal ? r.accent : r.theme.ink), style: StrokeStyle(lineWidth: 14.0, lineCap: .butt))
        }
        SoloCanvasRenderers.drawStageBlocks(&ctx, theme: r.theme, frame: r.frame, stage: r.isSolved ? 3 : r.state.stage, total: 3, accent: r.accent)
    }

    // 10. Volume Chorus: Dual graphic equalizer columns
    private static func drawVolumeChorus(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let colH = r.frame.height * 0.48
        let bars = 6
        let aV = Double(r.alpha.outputVolume)
        let bV = Double(r.beta.outputVolume)
        for (cx, val, isLocal) in [(r.center.x - 56, aV, r.role == .alpha), (r.center.x + 56, bV, r.role == .beta)] {
            for i in 0..<bars {
                let threshold = Double(i + 1) / Double(bars)
                let y = r.center.y + colH * 0.5 - CGFloat(i + 1) * (colH / CGFloat(bars))
                let rect = CGRect(x: cx - 32, y: y + 3, width: 64, height: (colH / CGFloat(bars)) - 6)
                if val >= threshold - 0.1 {
                    ctx.fill(Path(rect), with: .color(isLocal ? r.accent : r.theme.ink))
                }
                ctx.stroke(Path(rect), with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 1.2))
            }
        }
        SoloCanvasRenderers.drawStageBlocks(&ctx, theme: r.theme, frame: r.frame, stage: r.isSolved ? 3 : r.state.stage, total: 3, accent: r.accent)
    }

    // 11. Flip Flop: Twin split-flap tiles flipping between ink & paper
    private static func drawFlipFlop(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let tileW = min(76, r.frame.width * 0.34)
        let tileH = min(120, r.frame.height * 0.34)
        let dx = tileW * 0.5 + r.frame.width * 0.05
        for (cx, down, isLocal) in [(r.center.x - dx, r.alpha.isFaceDown, r.role == .alpha), (r.center.x + dx, r.beta.isFaceDown, r.role == .beta)] {
            let rect = CGRect(x: cx - tileW * 0.5, y: r.center.y - tileH * 0.5, width: tileW, height: tileH)
            if down {
                ctx.fill(Path(rect), with: .color(isLocal ? r.accent : r.theme.ink))
            } else {
                r.theme.drawDiagonalHatch(context: &ctx, rect: rect, spacing: 8)
            }
            ctx.stroke(Path(rect), with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 2.0))
        }
        SoloCanvasRenderers.drawStageBlocks(&ctx, theme: r.theme, frame: r.frame, stage: r.isSolved ? 3 : r.state.stage, total: 3, accent: r.accent)
    }

    // 12. Power Handoff: Dual-bus electrical transfer diagram
    private static func drawPowerHandoff(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let boxW = min(64, r.frame.width * 0.30)
        let boxH = min(104, r.frame.height * 0.30)
        let dx = boxW * 0.5 + r.frame.width * 0.08
        for (cx, on, isLocal) in [(r.center.x - dx, r.alpha.isLowPowerMode, r.role == .alpha), (r.center.x + dx, r.beta.isLowPowerMode, r.role == .beta)] {
            let box = CGRect(x: cx - boxW * 0.5, y: r.center.y - boxH * 0.5, width: boxW, height: boxH)
            if on { ctx.fill(Path(box), with: .color(isLocal ? r.accent : r.theme.ink.opacity(0.75))) }
            ctx.stroke(Path(box), with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 2.0))
        }
        let gapHalf = dx - boxW * 0.5
        var link = Path()
        link.move(to: CGPoint(x: r.center.x - gapHalf, y: r.center.y))
        link.addLine(to: CGPoint(x: r.center.x + gapHalf, y: r.center.y))
        ctx.stroke(link, with: .color(r.accent), style: StrokeStyle(lineWidth: 3.0))
        SoloCanvasRenderers.drawStageBlocks(&ctx, theme: r.theme, frame: r.frame, stage: r.isSolved ? 3 : r.state.stage, total: 3, accent: r.accent)
    }

    // 13. Elevator: Twin counterweight cars ascending an elevation shaft
    private static func drawElevator(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let shaftH = r.frame.height * 0.56
        let topY = r.center.y - shaftH * 0.5
        let climbA = clamp01((r.alpha.relativeAltitudeMeters - r.state.markerA) / 0.55)
        let climbB = clamp01((r.beta.relativeAltitudeMeters - r.state.markerB) / 0.55)

        for (cx, climb, isLocal) in [(r.center.x - 46, climbA, r.role == .alpha), (r.center.x + 46, climbB, r.role == .beta)] {
            let shaft = CGRect(x: cx - 24, y: topY, width: 48, height: shaftH)
            ctx.stroke(Path(shaft), with: .color(r.theme.mutedInk), style: StrokeStyle(lineWidth: 1.5))
            let carY = shaft.maxY - 26 - CGFloat(climb) * (shaftH - 26)
            let car = CGRect(x: cx - 20, y: carY, width: 40, height: 24)
            ctx.fill(Path(car), with: .color(isLocal ? r.accent : r.theme.ink))
        }
    }

    // 14. Magnetic Bridge: Arching dipole flux lines transferring A -> B
    private static func drawMagneticBridge(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let leftC = CGPoint(x: r.center.x - 68, y: r.center.y)
        let rightC = CGPoint(x: r.center.x + 68, y: r.center.y)
        let aNorm = clamp01((r.alpha.magneticFieldMicroTesla - 50) / 80)
        let bNorm = clamp01((r.beta.magneticFieldMicroTesla - 50) / 80)

        for arch in 1...4 {
            let lift = CGFloat(arch) * 26.0 * CGFloat(0.6 + max(aNorm, bNorm) * 0.6)
            var p = Path()
            p.move(to: leftC)
            p.addQuadCurve(to: rightC, control: CGPoint(x: r.center.x, y: r.center.y - lift))
            ctx.stroke(p, with: .color(r.state.stage >= 1 ? r.accent : r.theme.ink.opacity(0.65)), style: StrokeStyle(lineWidth: 1.5))
        }
        ctx.fill(Path(ellipseIn: CGRect(x: leftC.x - 14, y: leftC.y - 14, width: 28, height: 28)), with: .color(aNorm > 0.6 ? r.accent : r.theme.ink))
        ctx.fill(Path(ellipseIn: CGRect(x: rightC.x - 14, y: rightC.y - 14, width: 28, height: 28)), with: .color(bNorm > 0.6 ? r.accent : r.theme.ink))
        SoloCanvasRenderers.drawStageBlocks(&ctx, theme: r.theme, frame: r.frame, stage: r.isSolved ? 2 : r.state.stage, total: 2, accent: r.accent)
    }

    // 15. Shutter Duo: Stereoscopic twin viewfinder frames
    private static func drawShutterDuo(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let frameW = min(76, r.frame.width * 0.34)
        let frameH = min(104, r.frame.height * 0.30)
        let dx = frameW * 0.5 + r.frame.width * 0.05
        for (cx, snapped) in [(r.center.x - dx, r.state.flagA || r.isSolved), (r.center.x + dx, r.state.flagB || r.isSolved)] {
            let f = CGRect(x: cx - frameW * 0.5, y: r.center.y - frameH * 0.5, width: frameW, height: frameH)
            if snapped { ctx.fill(Path(f), with: .color(r.accent.opacity(0.35))) }
            ctx.stroke(Path(f), with: .color(snapped ? r.accent : r.theme.ink), style: StrokeStyle(lineWidth: 2.0))
        }
    }

    // 16. Silent March: Twin stride meters below quiet ceiling
    private static func drawSilentMarch(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let w = r.frame.width * 0.74
        let left = r.center.x - w * 0.5
        let strideOffset = CGFloat((r.time * 40.0).truncatingRemainder(dividingBy: 24.0))

        // Quiet ceiling line
        let ceilingY = r.center.y - 44
        var ceil = Path()
        ceil.move(to: CGPoint(x: left, y: ceilingY))
        ceil.addLine(to: CGPoint(x: left + w, y: ceilingY))
        ctx.stroke(ceil, with: .color(r.accent), style: StrokeStyle(lineWidth: 2.0, dash: [6, 4]))

        // Advancing cadence ticks
        for i in 0..<8 {
            let x = left + CGFloat(i) * (w / 8.0) + strideOffset * 0.3
            if x <= left + w {
                var tick = Path()
                tick.move(to: CGPoint(x: x, y: r.center.y + 10))
                tick.addLine(to: CGPoint(x: x, y: r.center.y + 42))
                ctx.stroke(tick, with: .color(r.state.flagA && r.state.flagB ? r.accent : r.theme.ink), style: StrokeStyle(lineWidth: 2.0))
            }
        }
    }

    // 17. Prism Lock: Geometric Bauhaus triangle locking vertex by vertex
    private static func drawPrismLock(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let radius = min(r.frame.width, r.frame.height) * 0.27
        let locked = r.isSolved ? 3 : r.state.stage
        let pts = (0..<3).map { i -> CGPoint in
            let a = -.pi * 0.5 + Double(i) * (2.0 * .pi / 3.0)
            return CGPoint(x: r.center.x + CGFloat(cos(a)) * radius, y: r.center.y + CGFloat(sin(a)) * radius)
        }
        var tri = Path()
        tri.move(to: pts[0])
        tri.addLine(to: pts[1])
        tri.addLine(to: pts[2])
        tri.closeSubpath()
        if locked >= 3 { ctx.fill(tri, with: .color(r.accent.opacity(0.28))) }
        ctx.stroke(tri, with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 2.0))

        for (i, p) in pts.enumerated() {
            let sq = CGRect(x: p.x - 10, y: p.y - 10, width: 20, height: 20)
            if i < locked { ctx.fill(Path(sq), with: .color(r.accent)) }
            ctx.stroke(Path(sq), with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 1.5))
        }
    }

    // 18. Crescendo: 3-tier stepped acoustic pyramid
    private static func drawCrescendo(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let locked = r.isSolved ? 3 : r.state.stage
        let tiers: [(CGFloat, CGFloat)] = [(180, 36), (126, 36), (72, 36)]
        for (i, spec) in tiers.enumerated() {
            let y = r.center.y + 44 - CGFloat(i) * 46
            let rect = CGRect(x: r.center.x - spec.0 * 0.5, y: y, width: spec.0, height: spec.1)
            if i < locked {
                ctx.fill(Path(rect), with: .color(r.accent))
            } else if i == locked {
                ctx.fill(Path(CGRect(x: rect.minX, y: rect.minY, width: spec.0 * CGFloat(clamp01(r.state.phase)), height: spec.1)),
                         with: .color(r.accent.opacity(0.45)))
            }
            ctx.stroke(Path(rect), with: .color(r.theme.ink), style: StrokeStyle(lineWidth: 1.8))
        }
    }
}
