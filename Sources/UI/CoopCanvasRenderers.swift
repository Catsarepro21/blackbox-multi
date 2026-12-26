import SwiftUI

/// Purpose-built complementary luminous OLED-black geometric instruments for all 18 `KineticCoopPuzzle` levels.
/// Designed so both connected devices feel like paired halves of a single physical object.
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

    // 1. Sync Pulse: Twin converging seismic rings locking a central diamond
    private static func drawSyncPulse(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let locked = r.isSolved ? 3 : r.state.stage
        let aAmp = OrbitDraw.clamp01(r.alpha.userAccelerationMagnitude / 0.85)
        let bAmp = OrbitDraw.clamp01(r.beta.userAccelerationMagnitude / 0.85)
        let maxR = min(r.frame.width, r.frame.height) * 0.28

        for (offsetY, amp, isLocal) in [(-54.0, aAmp, r.role == .alpha), (54.0, bAmp, r.role == .beta)] {
            let cy = r.center.y + CGFloat(offsetY)
            let rr = CGFloat(24 + amp * Double(maxR * 0.72))
            OrbitDraw.luminousStroke(&ctx, path: Path(ellipseIn: CGRect(x: r.center.x - rr, y: cy - rr, width: rr * 2, height: rr * 2)),
                                     color: isLocal ? r.accent : OrbitPalette.starlight.opacity(0.65), lineWidth: isLocal ? 2.0 : 1.3, glowOpacity: isLocal ? 0.24 : 0.10)
        }
        let dR = CGFloat(12 + Double(locked) * 7)
        let poly = OrbitDraw.polygonPath(center: r.center, radius: dR, sides: 4)
        ctx.fill(poly, with: .color(r.accent.opacity(0.28 + Double(locked) * 0.20)))
        OrbitDraw.luminousStroke(&ctx, path: poly, color: OrbitPalette.starlight, lineWidth: 1.5, glowOpacity: 0.20)
    }

    // 2. Passing Baton: Luminous shuttle arcing back & forth between A and B portals
    private static func drawPassingBaton(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let span = r.frame.width * 0.74
        let leftX = r.center.x - span * 0.5
        let rightX = r.center.x + span * 0.5
        let locked = r.isSolved ? 4 : r.state.stage
        let wantA = locked.isMultiple(of: 2)

        var track = Path(); track.move(to: CGPoint(x: leftX, y: r.center.y)); track.addLine(to: CGPoint(x: rightX, y: r.center.y))
        ctx.stroke(track, with: .color(OrbitPalette.starlight.opacity(0.20)), style: StrokeStyle(lineWidth: 1.2, dash: [4, 5]))

        for (x, isWant, isLocal) in [(leftX, wantA, r.role == .alpha), (rightX, !wantA, r.role == .beta)] {
            let gate = OrbitDraw.polygonPath(center: CGPoint(x: x, y: r.center.y), radius: 22, sides: 6)
            if isWant && !r.isSolved { ctx.fill(gate, with: .color(r.accent.opacity(0.22))) }
            OrbitDraw.luminousStroke(&ctx, path: gate, color: isLocal ? r.accent : OrbitPalette.starlight.opacity(0.6), lineWidth: isWant ? 2.0 : 1.1, glowOpacity: isWant ? 0.24 : 0.08)
        }

        let posFrac: CGFloat = r.isSolved ? 0.5 : (wantA ? 0.22 : 0.78)
        let baton = CGPoint(x: leftX + span * posFrac, y: r.center.y)
        OrbitDraw.celestialBody(&ctx, center: baton, radius: 10, color: r.accent, bloomScale: 2.7)
    }

    // 3. Duet Echo: Interlocking acoustic call-and-response rings
    private static func drawDuetEcho(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let aMic = OrbitDraw.clamp01((Double(r.alpha.micDecibels) + 60.0) / 60.0)
        let bMic = OrbitDraw.clamp01((Double(r.beta.micDecibels) + 60.0) / 60.0)
        let sep = r.frame.width * 0.20

        for (dx, mic, isLocal) in [(-sep, aMic, r.role == .alpha), (sep, bMic, r.role == .beta)] {
            let cx = r.center.x + dx
            let col = isLocal ? r.accent : OrbitPalette.starlight.opacity(0.65)
            for k in 1...3 {
                let rad = CGFloat(18 + Double(k) * 18 + mic * 24)
                OrbitDraw.luminousStroke(&ctx, path: Path(ellipseIn: CGRect(x: cx - rad, y: r.center.y - rad, width: rad * 2, height: rad * 2)),
                                         color: col.opacity(0.85 - Double(k) * 0.22), lineWidth: 1.4, glowOpacity: 0.16)
            }
            OrbitDraw.celestialBody(&ctx, center: CGPoint(x: cx, y: r.center.y), radius: 6, color: col, bloomScale: 2.2)
        }
    }

    // 4. Waltz: Synchronized twin orbital dials tilting in unison
    private static func drawWaltz(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let scene = Ink(ctx:ctx,color:r.accent).at(r.center.x,r.center.y,0,min(r.frame.width,r.frame.height)/310)
        for first in [true,false] {
            let side = first ? -1.0 : 1.0
            let t = first ? r.alpha : r.beta
            let ink = (r.role == .alpha) == first ? r.accent : Color.white
            let body = scene.at(side*54,17,max(-0.55,min(0.55,t.roll)))
            body.light(0,-81,12,ink)
            body.line([0,-62,-33,27,33,27],ink,2,fill:0.32)
            body.line([0,27,0,72,side*17,72],ink,3)
            body.line([side*56,-80,0,-42,-side*54,-46],ink,2)
        }
    }

    // 5. Counter-Spin: Meshed counter-rotating luminous celestial gears
    private static func drawCounterSpin(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let rad = min(r.frame.width * 0.21, 62)
        let sep = rad * 0.88

        for (dx, yaw, isLocal) in [(-sep, r.alpha.yaw, r.role == .alpha), (sep, r.beta.yaw, r.role == .beta)] {
            let c = CGPoint(x: r.center.x + dx, y: r.center.y)
            let col = isLocal ? r.accent : OrbitPalette.starlight.opacity(0.72)
            OrbitDraw.luminousStroke(&ctx, path: Path(ellipseIn: CGRect(x: c.x - rad, y: c.y - rad, width: rad * 2, height: rad * 2)), color: col, lineWidth: 1.6, glowOpacity: 0.20)
            var teeth = Path()
            for i in 0..<10 {
                let a = yaw + Double(i) * (2.0 * .pi / 10.0)
                teeth.move(to: CGPoint(x: c.x + CGFloat(cos(a)) * (rad - 6), y: c.y + CGFloat(sin(a)) * (rad - 6)))
                teeth.addLine(to: CGPoint(x: c.x + CGFloat(cos(a)) * (rad + 7), y: c.y + CGFloat(sin(a)) * (rad + 7)))
            }
            OrbitDraw.luminousStroke(&ctx, path: teeth, color: col, lineWidth: 1.5, glowOpacity: 0.16)
        }
    }

    // 6. Light Wave: Paired luminous vessels transferring solar radiance from A to B
    private static func drawLightWave(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let scene = Ink(ctx:ctx,color:r.accent).at(r.center.x,r.center.y,0,min(r.frame.width,r.frame.height)/310)
        for first in [true,false] {
            let side = first ? -1.0 : 1.0
            let t = first ? r.alpha : r.beta
            let ink = (r.role == .alpha) == first ? r.accent : Color.white
            let level = Double(t.screenBrightness)
            let cup = scene.at(side*76,0)
            cup.line([-43,-47,-36,58,36,58,43,-47],ink,2)
            let y = 55-98*level
            let w = 33+level*6
            cup.line([-w,y,w,y,33,55,-33,55],ink,0.8,fill:0.44)
            cup.thread(-w,y,0,y+6*sin(r.time*2),w,y,ink,2)
        }
        let f = r.time.truncatingRemainder(dividingBy:1)
        scene.thread(-76,-61,0,-141,76,-61,r.accent.opacity(0.28))
        scene.light(152*f-76,-61-160*f*(1-f),5)
    }

    // 7. Accord: UWB distance tension scale breathing in and out between two monoliths
    private static func drawAccord(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let dist = Double(r.uwb.distanceMeters ?? 1.5)
        let norm = OrbitDraw.clamp01(dist / 2.4)
        let sep = CGFloat(24 + norm * Double(r.frame.width * 0.34))

        var axis = Path()
        axis.move(to: CGPoint(x: r.center.x - r.frame.width * 0.42, y: r.center.y))
        axis.addLine(to: CGPoint(x: r.center.x + r.frame.width * 0.42, y: r.center.y))
        ctx.stroke(axis, with: .color(OrbitPalette.starlight.opacity(0.20)), style: StrokeStyle(lineWidth: 1.0))

        let pA = CGPoint(x: r.center.x - sep, y: r.center.y)
        let pB = CGPoint(x: r.center.x + sep, y: r.center.y)
        var beam = Path(); beam.move(to: pA); beam.addLine(to: pB)
        OrbitDraw.luminousStroke(&ctx, path: beam, color: r.accent.opacity(0.7), lineWidth: 1.6, glowOpacity: 0.22)

        for pt in [pA, pB] {
            let pillar = CGRect(x: pt.x - 5, y: pt.y - 44, width: 10, height: 88)
            ctx.fill(Path(roundedRect: pillar, cornerRadius: 5), with: .color(r.accent))
            OrbitDraw.radialBloom(&ctx, center: pt, radius: 34, color: r.accent, intensity: 0.24)
        }
    }

    // 8. Orbit: Celestial partner sweeping around an azimuth ring via UWB bearing
    private static func drawOrbit(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let rad = min(r.frame.width, r.frame.height) * 0.30
        let dirX = Double(r.uwb.direction?.x ?? 0)
        let angle = -.pi * 0.5 + max(-1.2, min(1.2, dirX * 1.15))

        OrbitDraw.astrolabeRing(&ctx, center: r.center, radius: rad, color: OrbitPalette.starlight.opacity(0.24), ticks: 24, tickLength: 4)
        OrbitDraw.celestialBody(&ctx, center: r.center, radius: 9, color: OrbitPalette.starlight, bloomScale: 2.2)

        let sat = CGPoint(x: r.center.x + CGFloat(cos(angle)) * rad, y: r.center.y + CGFloat(sin(angle)) * rad)
        var tether = Path(); tether.move(to: r.center); tether.addLine(to: sat)
        OrbitDraw.luminousStroke(&ctx, path: tether, color: r.accent.opacity(0.75), lineWidth: 1.6, glowOpacity: 0.20)
        OrbitDraw.celestialBody(&ctx, center: sat, radius: 11, color: r.accent, bloomScale: 2.7)
    }

    // 9. Domino: Paired upright monoliths tipping sequentially across a horizon
    private static func drawDomino(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let baseY = r.center.y + 46
        var floor = Path()
        floor.move(to: CGPoint(x: r.center.x - r.frame.width * 0.38, y: baseY))
        floor.addLine(to: CGPoint(x: r.center.x + r.frame.width * 0.38, y: baseY))
        ctx.stroke(floor, with: .color(OrbitPalette.starlight.opacity(0.24)), style: StrokeStyle(lineWidth: 1.0))

        let len: CGFloat = 96
        for (dx, pitch, isLocal) in [(-44.0, r.alpha.pitch, r.role == .alpha), (44.0, r.beta.pitch, r.role == .beta)] {
            let pivot = CGPoint(x: r.center.x + CGFloat(dx), y: baseY)
            let ang = max(0.05, min(1.55, pitch))
            let tip = CGPoint(x: pivot.x + CGFloat(cos(ang)) * len, y: pivot.y - CGFloat(sin(ang)) * len)
            var rod = Path(); rod.move(to: pivot); rod.addLine(to: tip)
            let col = isLocal ? r.accent : OrbitPalette.starlight.opacity(0.72)
            OrbitDraw.luminousStroke(&ctx, path: rod, color: col, lineWidth: 6.0, glowOpacity: 0.22)
        }
    }

    // 10. Volume Chorus: Two horns opening with volume
    private static func drawVolumeChorus(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let scene = Ink(ctx:ctx,color:r.accent).at(r.center.x,r.center.y,0,min(r.frame.width,r.frame.height)/310)
        for first in [true,false] {
            let side = first ? -1.0 : 1.0
            let t = first ? r.alpha : r.beta
            let tone = (r.role == .alpha) == first ? r.accent : Color.white.opacity(0.78)
            let horn = scene.at(side*62,28,side*0.36)
            let flare = 14 + 38*Double(t.outputVolume)
            horn.thread(-7,45,-8,-10,-flare,-51,tone,3)
            horn.thread(7,45,8,-10,flare,-51,tone,3)
            horn.oval(0,-51,flare,12,tone,0.16+Double(t.outputVolume)*0.8)
            horn.line([-7,45,-7,58,7,58,7,45],tone,2)
            for i in -1...1 {
                let ray = horn.at(0,-61,Double(i)*0.52)
                ray.line([0,-6,0,-10-36*Double(t.outputVolume)],tone,2)
            }
        }
    }

    // 11. Flip-Flop: Twin rotating polarity plates swapping face-up & face-down
    private static func drawFlipFlop(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let sep = r.frame.width * 0.24
        for (dx, gz, isLocal) in [(-sep, r.alpha.gravityZ, r.role == .alpha), (sep, r.beta.gravityZ, r.role == .beta)] {
            let c = CGPoint(x: r.center.x + dx, y: r.center.y)
            let h = max(14, 72 * CGFloat(abs(gz)))
            let isDown = gz > 0.15
            let col = isLocal ? r.accent : OrbitPalette.starlight.opacity(0.72)
            let rect = CGRect(x: c.x - 36, y: c.y - h, width: 72, height: h * 2)
            ctx.fill(Path(roundedRect: rect, cornerRadius: 10), with: .color(isDown ? col.opacity(0.26) : OrbitPalette.obsidian))
            OrbitDraw.luminousStroke(&ctx, path: Path(roundedRect: rect, cornerRadius: 10), color: col, lineWidth: 1.6, glowOpacity: 0.22)
        }
    }

    // 12. Power Handoff: Crystalline Low-Power relay across two connected hexagons
    private static func drawPowerHandoff(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let sep = r.frame.width * 0.26
        let pA = CGPoint(x: r.center.x - sep, y: r.center.y)
        let pB = CGPoint(x: r.center.x + sep, y: r.center.y)

        var link = Path(); link.move(to: pA); link.addLine(to: pB)
        OrbitDraw.luminousStroke(&ctx, path: link, color: r.accent.opacity(0.55), lineWidth: 1.4, glowOpacity: 0.18)

        for (pt, lp, isLocal) in [(pA, r.alpha.isLowPowerMode, r.role == .alpha), (pB, r.beta.isLowPowerMode, r.role == .beta)] {
            let col = lp ? OrbitPalette.solarAmber : (isLocal ? r.accent : OrbitPalette.starlight.opacity(0.5))
            let hex = OrbitDraw.polygonPath(center: pt, radius: 34, sides: 6)
            ctx.fill(hex, with: .color(lp ? col.opacity(0.28) : OrbitPalette.obsidian))
            OrbitDraw.luminousStroke(&ctx, path: hex, color: col, lineWidth: 1.8, glowOpacity: lp ? 0.26 : 0.10)
        }
    }

    // 13. Elevator: Lift the cars together to open their doors
    private static func drawElevator(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let scene = Ink(ctx:ctx,color:r.accent).at(r.center.x,r.center.y,0,min(r.frame.width,r.frame.height)/310)
        for first in [true,false] {
            let side = first ? -1.0 : 1.0
            let t = first ? r.alpha : r.beta
            let tone = (r.role == .alpha) == first ? r.accent : Color.white.opacity(0.78)
            let baseline = first ? r.state.markerA : r.state.markerB
            let height = OrbitDraw.clamp01((t.relativeAltitudeMeters-baseline)/0.55)
            let car = scene.at(side*50,78-height*138)
            car.box(0,0,77,74,6,tone,0.12)
            car.line([-30,-37,0,-58,30,-37],tone,2)
            car.line([0,-58,0,-211+height*138],tone.opacity(0.42))
            let gap = 4+26*r.state.phase
            car.line([-gap,36,-gap,-35,gap,-35,gap,36],tone)
            car.light(0,-46,3+height*3,tone)
        }
        scene.line([-110,-99,110,-99],r.accent.opacity(0.38),2)
    }

    // 14. Magnetic Bridge: Curved Lorentz flux arc transferring magnetic peak from A to B
    private static func drawMagneticBridge(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let aF = OrbitDraw.clamp01((r.alpha.magneticFieldMicroTesla - 40) / 100)
        let bF = OrbitDraw.clamp01((r.beta.magneticFieldMicroTesla - 40) / 100)
        let sep = r.frame.width * 0.30
        let pA = CGPoint(x: r.center.x - sep, y: r.center.y + 18)
        let pB = CGPoint(x: r.center.x + sep, y: r.center.y + 18)

        for k in 1...4 {
            var arc = Path(); arc.move(to: pA)
            arc.addQuadCurve(to: pB, control: CGPoint(x: r.center.x, y: r.center.y - CGFloat(k) * 26))
            OrbitDraw.luminousStroke(&ctx, path: arc, color: r.accent.opacity(0.25 + max(aF, bF) * 0.55), lineWidth: 1.4, glowOpacity: 0.16)
        }
        OrbitDraw.celestialBody(&ctx, center: pA, radius: CGFloat(8 + aF * 10), color: r.role == .alpha ? r.accent : OrbitPalette.solarAmber, bloomScale: 2.5)
        OrbitDraw.celestialBody(&ctx, center: pB, radius: CGFloat(8 + bF * 10), color: r.role == .beta ? r.accent : OrbitPalette.solarAmber, bloomScale: 2.5)
    }

    // 15. Shutter Duo: Twin synchronized geometric viewfinders flashing together
    private static func drawShutterDuo(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let scene = Ink(ctx:ctx,color:r.accent).at(r.center.x,r.center.y,0,min(r.frame.width,r.frame.height)/310)
        for first in [true,false] {
            let side = first ? -1.0 : 1.0
            let t = first ? r.alpha : r.beta
            let tone = (r.role == .alpha) == first ? r.accent : Color.white.opacity(0.78)
            let snapped = t.didTakeScreenshot || (first ? r.state.flagA : r.state.flagB)
            let plate = scene.at(side*(snapped ? 27 : 60),0,side*(snapped ? 0 : 0.16))
            plate.box(0,0,81,124,3,tone,snapped ? 0.52 : 0.07)
            for i in -3...3 {
                plate.box(side*31,Double(i)*16,6,8,1,tone,0.6)
            }
            plate.line([0,-32,side*21,0,0,32,-side*19,0],tone,1.6,fill:0.27)
            if snapped { plate.light(0,0,8,tone) }
        }
    }

    // 16. Silent March: Footprints reveal noise as ripples
    private static func drawSilentMarch(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let scene = Ink(ctx:ctx,color:r.accent).at(r.center.x,r.center.y,0,min(r.frame.width,r.frame.height)/310)
        for first in [true,false] {
            let side = first ? -1.0 : 1.0
            let t = first ? r.alpha : r.beta
            let tone = (r.role == .alpha) == first ? r.accent : Color.white.opacity(0.78)
            let motion = OrbitDraw.clamp01(t.userAccelerationMagnitude*4)
            let noise = OrbitDraw.clamp01((Double(t.micDecibels)+55)/40)
            for i in 0..<3 {
                let step = (Double(i)+r.time*motion).truncatingRemainder(dividingBy:3)
                let foot = scene.at(side*30,99-step*75+side*16,side*0.16)
                foot.oval(0,-8,12,17,tone,0.2+0.6*motion)
                foot.oval(0,16,9,6,tone,0.55)
                if noise > 0.1 { foot.oval(0,0,16+23*noise,26+25*noise,.orange.opacity(noise)) }
            }
        }
    }

    // 17. Prism Lock: Illuminated equilateral triangle locking tilt, light, and stillness
    private static func drawPrismLock(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let rad = min(r.frame.width, r.frame.height) * 0.30
        let locked = r.isSolved ? 3 : r.state.stage
        let tri = OrbitDraw.polygonPath(center: r.center, radius: rad, sides: 3)
        ctx.fill(tri, with: .color(r.accent.opacity(0.08 + Double(locked) * 0.08)))
        OrbitDraw.luminousStroke(&ctx, path: tri, color: r.accent, lineWidth: 1.8, glowOpacity: 0.24)

        for i in 0..<3 {
            let a = -.pi * 0.5 + Double(i) * (2.0 * .pi / 3.0)
            let pt = CGPoint(x: r.center.x + CGFloat(cos(a)) * rad, y: r.center.y + CGFloat(sin(a)) * rad)
            if i < locked {
                OrbitDraw.celestialBody(&ctx, center: pt, radius: 7, color: r.accent, bloomScale: 2.4)
            } else {
                ctx.stroke(Path(ellipseIn: CGRect(x: pt.x - 6, y: pt.y - 6, width: 12, height: 12)),
                           with: .color(OrbitPalette.starlight.opacity(0.4)), style: StrokeStyle(lineWidth: 1.2))
            }
        }
    }

    // 18. Crescendo: Sound opens a pair of flowers
    private static func drawCrescendo(_ ctx: inout GraphicsContext, _ r: RenderInput) {
        let scene = Ink(ctx:ctx,color:r.accent).at(r.center.x,r.center.y,0,min(r.frame.width,r.frame.height)/310)
        for first in [true,false] {
            let side = first ? -1.0 : 1.0
            let t = first ? r.alpha : r.beta
            let tone = (r.role == .alpha) == first ? r.accent : Color.white.opacity(0.78)
            let energy = OrbitDraw.clamp01((Double(t.micDecibels)+60)/52)
            let flower = scene.at(side*66,0)
            flower.thread(0,0,side*21,65,-side*17,112,tone,2)
            for i in 0..<7 {
                let petal = flower.at(0,0,(Double(i)-3)*(0.12+energy*0.78))
                let reach = 32+energy*23
                petal.oval(0,-reach/2,7+energy*4,reach/2,tone,0.25)
            }
            flower.light(0,0,5+Double(r.state.stage)*3,tone)
        }
    }
}
