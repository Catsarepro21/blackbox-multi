import SwiftUI

/// Purpose-built geometric artwork for all 18 `FieldPuzzle` levels (9 Solo + 9 Co-op).
/// Every puzzle visualizes its physical mechanic directly through live mathematical geometry.
struct FieldPuzzleRendererView: View {
    let engine: PuzzleEngine
    let puzzle: FieldPuzzle
    let accent: Color

    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let a = puzzle.mode == .solo && !engine.isSimulatorOverrideEnabled ? engine.localTelemetry : engine.effectiveAlphaTelemetry
        let b = engine.effectiveBetaTelemetry
        let state = engine.sessionState
        let role = engine.localRole
        let progress = OrbitDraw.clamp01(engine.isSolved ? 1.0 : engine.progress)
        let closeness = OrbitDraw.clamp01(engine.isSolved ? 1.0 : engine.closeness)

        TimelineView(.animation(
            minimumInterval: OrbitPerformance.frameInterval(reduceMotion: reduced, active: scenePhase == .active),
            paused: OrbitPerformance.shouldPause(scenePhase: scenePhase, reduceMotion: reduced)
        )) { clock in
            let time = reduced ? 0.0 : clock.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                let center = CGPoint(x: size.width * 0.5, y: size.height * 0.49)
                let R = min(size.width, size.height) * 0.34

                // Subtle harmonic ambient halo responding to closeness
                OrbitDraw.radialBloom(&context, center: center, radius: R * 1.4, color: accent, intensity: 0.06 + closeness * 0.14)

                switch puzzle.id {
                // 9 Solo Field Puzzles
                case "incline": drawIncline(&context, c: center, r: R, a: a, p: progress)
                case "port": drawPort(&context, c: center, r: R, a: a, state: state)
                case "blackout": drawBlackout(&context, c: center, r: R, a: a, p: progress, t: time)
                case "sundial": drawSundial(&context, c: center, r: R, a: a, p: progress)
                case "eclipse": drawEclipse(&context, c: center, r: R, a: a, p: progress)
                case "reserve": drawReserve(&context, c: center, r: R, a: a, p: progress)
                case "anchor": drawAnchor(&context, c: center, r: R, a: a, p: progress, t: time)
                case "keystone": drawKeystone(&context, c: center, r: R, a: a, mask: state.counter)
                case "north-star": drawNorthStar(&context, c: center, r: R, a: a, p: progress, t: time)

                // 9 Co-Op Field Puzzles (complementary dual-device structures)
                case "twins": drawTwins(&context, c: center, r: R, a: a, b: b, role: role, p: progress)
                case "see-saw": drawSeeSaw(&context, c: center, r: R, a: a, b: b, role: role, p: progress)
                case "mirror": drawMirror(&context, c: center, r: R, a: a, b: b, role: role, p: progress)
                case "bookends": drawBookends(&context, c: center, r: R, a: a, b: b, role: role, p: progress)
                case "right-angle": drawRightAngle(&context, c: center, r: R, a: a, b: b, role: role, p: progress)
                case "night-watch": drawNightWatch(&context, c: center, r: R, a: a, b: b, role: role, p: progress)
                case "crossfade": drawCrossfade(&context, c: center, r: R, a: a, b: b, role: role, p: progress, t: time)
                case "relay": drawRelay(&context, c: center, r: R, a: a, b: b, role: role, p: progress, t: time)
                case "equilibrium": drawEquilibrium(&context, c: center, r: R, a: a, b: b, role: role, p: progress, t: time)
                default:
                    OrbitDraw.astrolabeRing(&context, center: center, radius: R, color: accent.opacity(0.6), ticks: 12)
                }

                // Integrated outer progress ring only when actively locking
                if progress > 0.01 {
                    OrbitDraw.harmonicProgressArc(&context, center: center, radius: R * 1.15, progress: progress, color: accent, lineWidth: 2.0)
                }
            }
        }
        .modifier(TwoFingerLongPressModifier(minimumPressDuration: 0.75) { engine.exitPuzzle() })
    }

    // MARK: - 9 Solo Field Puzzles

    // 1. Incline: Rising inclinometer beam locking into a 45° celestial cradle
    private func drawIncline(_ ctx: inout GraphicsContext, c: CGPoint, r: CGFloat, a: TelemetryPacket, p: Double) {
        let pivot = CGPoint(x: c.x - r * 0.62, y: c.y + r * 0.42)
        let arm = r * 1.32

        // Protractor quadrant arc
        var arc = Path()
        arc.addArc(center: pivot, radius: arm, startAngle: .radians(-.pi * 0.5), endAngle: .radians(0), clockwise: false)
        ctx.stroke(arc, with: .color(OrbitPalette.starlight.opacity(0.18)), style: StrokeStyle(lineWidth: 1.0))

        // Target angular cradle (0.65...0.90 rad)
        var zone = Path()
        zone.addArc(center: pivot, radius: arm, startAngle: .radians(-0.90), endAngle: .radians(-0.65), clockwise: false)
        OrbitDraw.luminousStroke(&ctx, path: zone, color: accent.opacity(0.65), lineWidth: 5.0, glowOpacity: 0.20)

        // Baseline
        var base = Path()
        base.move(to: pivot)
        base.addLine(to: CGPoint(x: pivot.x + arm, y: pivot.y))
        ctx.stroke(base, with: .color(OrbitPalette.starlight.opacity(0.28)), style: StrokeStyle(lineWidth: 1.0))

        // Live pitch beam
        let angle = max(-0.15, min(1.55, a.pitch))
        let tip = CGPoint(x: pivot.x + CGFloat(cos(angle)) * arm, y: pivot.y - CGFloat(sin(angle)) * arm)
        var beam = Path()
        beam.move(to: pivot)
        beam.addLine(to: tip)
        OrbitDraw.luminousStroke(&ctx, path: beam, color: accent, lineWidth: 2.2, glowOpacity: 0.24)
        OrbitDraw.celestialBody(&ctx, center: tip, radius: 7.5 + CGFloat(p) * 3, color: accent, bloomScale: 2.5)
        ctx.fill(Path(ellipseIn: CGRect(x: pivot.x - 4, y: pivot.y - 4, width: 8, height: 8)), with: .color(OrbitPalette.starlight))
    }

    private func drawPort(_ ctx: inout GraphicsContext, c: CGPoint, r: CGFloat, a: TelemetryPacket, state: PuzzleSessionState) {
        func point(_ u: Double) -> CGPoint {
            CGPoint(x: c.x + r * (2 * u - 1), y: c.y + r * (0.25 - 0.85 * sin(.pi * u)))
        }
        let armed = state.stage > 0
        let target = point(armed ? 1 : 0)
        var rail = Path()
        rail.move(to: point(0))
        for i in 1...60 { rail.addLine(to: point(Double(i)/60)) }
        ctx.stroke(rail, with: .color(accent.opacity(armed ? 0.6 : 0.23)),
                   style: StrokeStyle(lineWidth: 1.5, dash: [3, 7]))
        for radius in [13.0, 19.0] {
            ctx.stroke(Path(ellipseIn: CGRect(x: target.x-radius, y: target.y-radius, width: radius*2, height: radius*2)),
                       with: .color(accent.opacity(radius == 13 ? 0.95 : 0.4)), lineWidth: 1.5)
        }
        let pull = max(0, min(1, (a.roll + 0.52) / 0.94))
        let u = state.flagA ? state.phase : (armed ? pull * 0.22 : pull * 0.8)
        if state.flagA {
            for i in 1...14 {
                let t = Double(i) / 14
                OrbitDraw.celestialBody(&ctx, center: point(max(0, u - t * 0.36)), radius: 6*(1-t)+0.3, color: accent.opacity(1-t))
            }
        } else if armed {
            var sling = Path()
            sling.move(to: CGPoint(x: c.x-r, y: c.y-r*0.25))
            sling.addLine(to: point(u))
            sling.addLine(to: CGPoint(x: c.x-r*0.5, y: c.y+r*0.45))
            ctx.stroke(sling, with: .color(accent), lineWidth: 2)
        }
        OrbitDraw.celestialBody(&ctx, center: point(u), radius: armed ? 11 : 8, color: accent)
    }

    // 3. Blackout: Collapsing light aperture & silencing acoustic ripples fading into lunar void
    private func drawBlackout(_ ctx: inout GraphicsContext, c: CGPoint, r: CGFloat, a: TelemetryPacket, p: Double, t: TimeInterval) {
        let light = OrbitDraw.clamp01(Double(a.screenBrightness))
        let vol = OrbitDraw.clamp01(Double(a.outputVolume))

        // Outer acoustic ring shrinks to silence as volume -> 0
        let waveR = r * CGFloat(0.42 + vol * 0.62)
        var wave = Path()
        for i in 0...64 {
            let ang = Double(i) * (2.0 * .pi / 64.0)
            let ripple = sin(ang * 6.0 + t * 3.0) * vol * 10.0
            let rr = waveR + CGFloat(ripple)
            let pt = CGPoint(x: c.x + CGFloat(cos(ang)) * rr, y: c.y + CGFloat(sin(ang)) * rr)
            if i == 0 { wave.move(to: pt) } else { wave.addLine(to: pt) }
        }
        wave.closeSubpath()
        OrbitDraw.luminousStroke(&ctx, path: wave, color: accent.opacity(0.35 + vol * 0.55), lineWidth: 1.5, glowOpacity: 0.16)

        // Inner solar aperture contracts as brightness -> 0, revealing calm lunar crescent
        let sunR = r * CGFloat(0.14 + light * 0.52)
        OrbitDraw.radialBloom(&ctx, center: c, radius: sunR * 1.9, color: OrbitPalette.solarAmber, intensity: 0.08 + light * 0.34)
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - sunR, y: c.y - sunR, width: sunR * 2, height: sunR * 2)),
                 with: .color(OrbitPalette.solarAmber.opacity(0.18 + light * 0.72)))

        if engine.sessionState.stage == 1 {
            let dawn = r * 0.348
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x-dawn, y: c.y-dawn, width: dawn*2, height: dawn*2)),
                       with: .color(OrbitPalette.solarAmber), style: StrokeStyle(lineWidth: 2, dash: [2,5]))
        }
        // Calm void ring at center (target stillness)
        let coreR = r * 0.24
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - coreR, y: c.y - coreR, width: coreR * 2, height: coreR * 2)), with: .color(OrbitPalette.oledBlack))
        OrbitDraw.luminousStroke(&ctx, path: Path(ellipseIn: CGRect(x: c.x - coreR, y: c.y - coreR, width: coreR * 2, height: coreR * 2)),
                                 color: accent.opacity(0.55 + p * 0.45), lineWidth: 1.4, glowOpacity: 0.20)
    }

    // 4. Sundial: Overhead astronomical dial whose shadow dissolves into pure zenith radiance
    private func drawSundial(_ ctx: inout GraphicsContext, c: CGPoint, r: CGFloat, a: TelemetryPacket, p: Double) {
        let light = OrbitDraw.clamp01(Double(a.screenBrightness))
        let flatness = OrbitDraw.clamp01((-a.gravityZ - 0.3) / 0.7)

        OrbitDraw.astrolabeRing(&ctx, center: c, radius: r, color: accent.opacity(0.28 + light * 0.35), ticks: 24, tickLength: 5)
        OrbitDraw.astrolabeRing(&ctx, center: c, radius: r * 0.62, color: OrbitPalette.starlight.opacity(0.16), ticks: 12, tickLength: 3)

        // Gnomon shadow shrinks into the center as phone becomes flat face-up
        let shadowLen = r * CGFloat(1.0 - flatness) * 0.85
        let shadowAngle = atan2(a.pitch, a.roll)
        let shadowTip = CGPoint(x: c.x + CGFloat(cos(shadowAngle)) * shadowLen, y: c.y + CGFloat(sin(shadowAngle)) * shadowLen)
        if shadowLen > 3 {
            var shadow = Path()
            shadow.move(to: c)
            shadow.addLine(to: shadowTip)
            ctx.stroke(shadow, with: .color(OrbitPalette.starlight.opacity(0.32)), style: StrokeStyle(lineWidth: 3.0, lineCap: .round))
        }

        // A luminous minute hand paints the arc from its starting orientation.
        let dial = engine.sessionState
        let sweep = (dial.markerB < 0 ? 1.0 : -1.0) * dial.phase * .pi / 2
        let theta = -Double.pi / 2 + sweep
        let tip = CGPoint(x: c.x + CGFloat(cos(theta))*r, y: c.y + CGFloat(sin(theta))*r)
        var track = Path()
        track.addArc(center: c, radius: r, startAngle: .degrees(-90),
                     endAngle: .radians(theta), clockwise: sweep < 0)
        ctx.stroke(track, with: .color(accent), style: StrokeStyle(lineWidth: 4, lineCap: .round))
        for side in [CGFloat(-1), CGFloat(1)] {
            let x = c.x + side*r
            ctx.stroke(Path(ellipseIn: CGRect(x: x-9, y: c.y-9, width: 18, height: 18)),
                       with: .color(accent.opacity(0.8)), lineWidth: 2)
        }
        OrbitDraw.celestialBody(&ctx, center: tip, radius: 8, color: dial.flagA ? accent : .gray)

        // Miniature artificial sun expanding with brightness
        let sunR = CGFloat(14 + light * Double(r) * 0.34)
        OrbitDraw.celestialBody(&ctx, center: c, radius: sunR, color: OrbitPalette.solarAmber, coreFraction: 0.55, bloomScale: 3.1, bloomIntensity: 0.16 + light * 0.32)
    }

    // 5. Eclipse: Vertical monolith & occulting moon creating a diamond-ring corona
    private func drawEclipse(_ ctx: inout GraphicsContext, c: CGPoint, r: CGFloat, a: TelemetryPacket, p: Double) {
        let upright = OrbitDraw.clamp01((a.pitch - 0.2) / 1.1)
        let covered = a.isProximityCovered ? 1.0 : 0.0

        // Corona sun ring
        let sunR = r * 0.62
        OrbitDraw.radialBloom(&ctx, center: c, radius: sunR * 2.1, color: accent, intensity: 0.16 + covered * 0.22)
        OrbitDraw.luminousStroke(&ctx, path: Path(ellipseIn: CGRect(x: c.x - sunR, y: c.y - sunR, width: sunR * 2, height: sunR * 2)),
                                 color: accent, lineWidth: 2.0, glowWidth: 9.0, glowOpacity: 0.28)

        // Occulting moon glides vertically with uprightness and locks on proximity cover
        let yShift = CGFloat((1.0 - upright) * Double(r) * 0.78)
        let xShift = CGFloat((1.0 - covered) * Double(r) * 0.42)
        let moonCenter = CGPoint(x: c.x + xShift, y: c.y + yShift)
        let moonR = sunR * 0.94
        ctx.fill(Path(ellipseIn: CGRect(x: moonCenter.x - moonR, y: moonCenter.y - moonR, width: moonR * 2, height: moonR * 2)),
                 with: .color(OrbitPalette.oledBlack))
        ctx.stroke(Path(ellipseIn: CGRect(x: moonCenter.x - moonR, y: moonCenter.y - moonR, width: moonR * 2, height: moonR * 2)),
                   with: .color(OrbitPalette.starlight.opacity(0.28)), style: StrokeStyle(lineWidth: 1.0))

        // Diamond-ring flare when aligned
        if engine.sessionState.stage == 1 || (upright > 0.7 && covered > 0.5) {
            let flare = CGPoint(x: c.x + sunR * 0.72, y: c.y - sunR * 0.72)
            OrbitDraw.celestialBody(&ctx, center: flare, radius: 5.5, color: OrbitPalette.starlight, bloomScale: 3.2, bloomIntensity: 0.45)
        }
    }

    // 6. Reserve: Geometric power-cell prism conserving a battery-matched ember
    private func drawReserve(_ ctx: inout GraphicsContext, c: CGPoint, r: CGFloat, a: TelemetryPacket, p: Double) {
        let light = OrbitDraw.clamp01(Double(a.screenBrightness))
        let lowPower = a.isLowPowerMode
        let cellColor = lowPower ? OrbitPalette.solarAmber : accent

        // Crystalline hexagonal vessel
        let hex = OrbitDraw.polygonPath(center: c, radius: r * 0.88, sides: 6)
        ctx.fill(hex, with: .color(OrbitPalette.obsidian))
        OrbitDraw.luminousStroke(&ctx, path: hex, color: cellColor.opacity(lowPower ? 0.95 : 0.48), lineWidth: 1.8, glowOpacity: lowPower ? 0.24 : 0.10)

        // Live brightness ember
        let emberR = r * CGFloat(0.10 + light * 0.65)
        OrbitDraw.celestialBody(&ctx, center: c, radius: emberR, color: cellColor.opacity(0.85), coreFraction: 0.4, bloomScale: 2.2, bloomIntensity: 0.22)
        let target = r * CGFloat(0.10 + 0.65 * Double(a.batteryLevel))
        let rim = Path(ellipseIn: CGRect(x: c.x-target, y: c.y-target, width: 2*target, height: 2*target))
        ctx.stroke(rim, with: .color(.white.opacity(0.83)), style: StrokeStyle(lineWidth: 2, dash: [3, 4]))
    }

    // 7. Anchor: Vertical charging conduit feeding a motionless stabilized plumb-bob
    private func drawAnchor(_ ctx: inout GraphicsContext, c: CGPoint, r: CGFloat, a: TelemetryPacket, p: Double, t: TimeInterval) {
        let charging = a.isCharging
        let state = engine.sessionState
        let upright = state.stage == 2 ? OrbitDraw.clamp01(-a.gravityZ) : (state.stage == 1 ? 1 : state.stageElapsed / 0.6)
        let tremor = OrbitDraw.clamp01(a.userAccelerationMagnitude / 0.25)

        // Vertical energy conduit spine
        var spine = Path()
        spine.move(to: CGPoint(x: c.x, y: c.y - r * 1.05))
        spine.addLine(to: CGPoint(x: c.x, y: c.y + r * 1.05))
        OrbitDraw.luminousStroke(&ctx, path: spine, color: charging ? accent : OrbitPalette.starlight.opacity(0.24), lineWidth: charging ? 2.0 : 1.0, glowOpacity: charging ? 0.26 : 0.0)

        // Animated charging energy pulses traveling upward along conduit
        if charging && state.stage == 0 {
            for i in 0..<3 {
                let frac = (t * 0.75 + Double(i) / 3.0).truncatingRemainder(dividingBy: 1.0)
                let y = c.y + r * 1.0 - CGFloat(frac) * r * 2.0
                OrbitDraw.celestialBody(&ctx, center: CGPoint(x: c.x, y: y), radius: 3.5, color: OrbitPalette.solarAmber, bloomScale: 2.2)
            }
        }

        // Stabilized plumb-bob diamond settling into center socket
        let dx = CGFloat(sin(t * 20.0) * tremor * 12.0)
        let dy = CGFloat((1.0 - upright) * Double(r) * 0.55)
        let bob = CGPoint(x: c.x + dx, y: c.y + dy)
        let diamond = OrbitDraw.polygonPath(center: bob, radius: 18, sides: 4)
        ctx.fill(diamond, with: .color(accent.opacity(0.25 + p * 0.55)))
        OrbitDraw.luminousStroke(&ctx, path: diamond, color: accent, lineWidth: 1.8, glowOpacity: 0.22)

        if state.stage == 1 {
            let gap = CGRect(x: c.x-8, y: c.y+r*0.47, width: 16, height: 20)
            ctx.fill(Path(gap), with: .color(.black))
            for end in [gap.minY, gap.maxY] {
                OrbitDraw.celestialBody(&ctx, center: CGPoint(x: c.x, y: end), radius: 4, color: .white)
            }
        }

        // Target socket frame
        let socket = OrbitDraw.polygonPath(center: c, radius: 24, sides: 4)
        ctx.stroke(socket, with: .color(OrbitPalette.starlight.opacity(0.32)), style: StrokeStyle(lineWidth: 1.0, dash: [4, 4]))
    }

    private func drawKeystone(_ ctx: inout GraphicsContext, c: CGPoint, r: CGFloat, a: TelemetryPacket, mask: Int) {
        let scale = r * 1.42
        func position(_ roll: CGFloat, _ pitch: CGFloat) -> CGPoint {
            CGPoint(x: c.x + scale * roll, y: c.y + scale * (0.12 - pitch))
        }
        let sites = FieldPuzzle.stars.map { position($0.x, $0.y) }
        let cursor = position(max(-0.82, min(0.82, a.roll)), max(-0.67, min(0.91, a.pitch)))
        for i in sites.indices {
            let pt = sites[i], j = (i+1)%sites.count
            let lit = mask & (1 << i) != 0
            let joined = lit && mask & (1 << j) != 0
            var line = Path()
            line.move(to: pt)
            line.addLine(to: sites[j])
            ctx.stroke(line, with: .color(accent.opacity(joined ? 0.9 : 0.16)), lineWidth: joined ? 2 : 1)
            let d = scale * FieldPuzzle.captureRadius
            let ring = Path(ellipseIn: CGRect(x: pt.x-d, y: pt.y-d, width: d*2, height: d*2))
            ctx.stroke(ring, with: .color(accent.opacity(lit ? 0.32 : 0.85)),
                       style: StrokeStyle(lineWidth: 1.5, dash: lit ? [] : [3, 5]))
            if lit { OrbitDraw.celestialBody(&ctx, center: pt, radius: 9, color: accent) }
        }
        OrbitDraw.celestialBody(&ctx, center: cursor, radius: 7, color: .white)
    }

    // 9. North Star: Flat astrolabe compass with magnetic particle streams converging on polar star
    private func drawNorthStar(_ ctx: inout GraphicsContext, c: CGPoint, r: CGFloat, a: TelemetryPacket, p: Double, t: TimeInterval) {
        let field = OrbitDraw.clamp01((a.magneticFieldMicroTesla - 45.0) / 75.0)
        let flatness = OrbitDraw.clamp01((-a.gravityZ - 0.3) / 0.7)

        OrbitDraw.astrolabeRing(&ctx, center: c, radius: r, color: OrbitPalette.starlight.opacity(0.18 + flatness * 0.22), ticks: 32, tickLength: 4)

        // Magnetic particle trajectories converging inward as field rises
        for i in 0..<16 {
            let ang = Double(i) * (2.0 * .pi / 16.0) + t * (0.2 + field * 0.6)
            let dist = r * CGFloat(0.95 - field * 0.58)
            let pt = CGPoint(x: c.x + CGFloat(cos(ang)) * dist, y: c.y + CGFloat(sin(ang)) * dist)
            var trail = Path()
            trail.move(to: pt)
            trail.addLine(to: CGPoint(x: c.x + CGFloat(cos(ang)) * (dist * 0.68), y: c.y + CGFloat(sin(ang)) * (dist * 0.68)))
            ctx.stroke(trail, with: .color(accent.opacity(0.28 + field * 0.52)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
        }

        // 8-point Polar Star expanding with magnetic strength
        let starR = r * CGFloat(0.22 + field * 0.32)
        var star = Path()
        for i in 0..<16 {
            let ang = Double(i) * (.pi / 8.0) - .pi * 0.5
            let rr = i.isMultiple(of: 2) ? starR : starR * 0.34
            let pt = CGPoint(x: c.x + CGFloat(cos(ang)) * rr, y: c.y + CGFloat(sin(ang)) * rr)
            if i == 0 { star.move(to: pt) } else { star.addLine(to: pt) }
        }
        star.closeSubpath()
        ctx.fill(star, with: .color(accent.opacity(0.24 + field * 0.52)))
        OrbitDraw.luminousStroke(&ctx, path: star, color: accent, lineWidth: 1.5, glowOpacity: 0.25)
    }

    // MARK: - 9 Co-Op Field Puzzles

    // 10. Twins: Dual luminous suns harmonizing to a second brightness match
    private func drawTwins(_ ctx: inout GraphicsContext, c: CGPoint, r: CGFloat, a: TelemetryPacket, b: TelemetryPacket, role: PlayerRole, p: Double) {
        let la = OrbitDraw.clamp01(Double(a.screenBrightness))
        let lb = OrbitDraw.clamp01(Double(b.screenBrightness))
        let leftC = CGPoint(x: c.x - r * 0.52, y: c.y)
        let rightC = CGPoint(x: c.x + r * 0.52, y: c.y)

        let memory = engine.sessionState
        let goal = memory.stage == 0 ? (la+lb)/2 : (memory.markerA > 0.5 ? memory.markerA-0.32 : memory.markerA+0.32)
        let targetR = r * CGFloat(0.14 + 0.38 * goal)
        for pt in [leftC, rightC] {
            OrbitDraw.astrolabeRing(&ctx, center: pt, radius: targetR, color: OrbitPalette.starlight.opacity(0.24), ticks: 12, tickLength: 3)
        }
        // Harmonic bridge when brightness matches
        let diff = abs(la - lb)
        var link = Path()
        link.move(to: leftC)
        link.addLine(to: rightC)
        OrbitDraw.luminousStroke(&ctx, path: link, color: accent.opacity(max(0.15, 1.0 - diff * 3.0)), lineWidth: 1.4, glowOpacity: 0.20)

        OrbitDraw.celestialBody(&ctx, center: leftC, radius: r * CGFloat(0.14 + la * 0.38), color: role == .alpha ? accent : OrbitPalette.solarAmber, bloomScale: 2.5)
        OrbitDraw.celestialBody(&ctx, center: rightC, radius: r * CGFloat(0.14 + lb * 0.38), color: role == .beta ? accent : OrbitPalette.solarAmber, bloomScale: 2.5)
    }

    // 11. See-Saw: Complementary light vessels summing to 1.0 across a fulcrum
    private func drawSeeSaw(_ ctx: inout GraphicsContext, c: CGPoint, r: CGFloat, a: TelemetryPacket, b: TelemetryPacket, role: PlayerRole, p: Double) {
        let la = OrbitDraw.clamp01(Double(a.screenBrightness))
        let lb = OrbitDraw.clamp01(Double(b.screenBrightness))
        let balanceErr = (la + lb) - 1.0

        // Tilted fulcrum beam reflecting sum balance
        let tilt = max(-0.5, min(0.5, balanceErr * 0.85))
        var layer = ctx
        layer.translateBy(x: c.x, y: c.y)
        layer.rotate(by: .radians(tilt))

        var beam = Path()
        beam.move(to: CGPoint(x: -r * 0.92, y: 0))
        beam.addLine(to: CGPoint(x: r * 0.92, y: 0))
        OrbitDraw.luminousStroke(&layer, path: beam, color: OrbitPalette.starlight.opacity(0.75), lineWidth: 1.8, glowOpacity: 0.14)

        OrbitDraw.celestialBody(&layer, center: CGPoint(x: -r * 0.78, y: -16), radius: CGFloat(10 + la * 22), color: role == .alpha ? accent : OrbitPalette.solarAmber, bloomScale: 2.3)
        OrbitDraw.celestialBody(&layer, center: CGPoint(x: r * 0.78, y: -16), radius: CGFloat(10 + lb * 22), color: role == .beta ? accent : OrbitPalette.solarAmber, bloomScale: 2.3)

        // Fulcrum triangle
        let tri = OrbitDraw.polygonPath(center: CGPoint(x: c.x, y: c.y + 18), radius: 14, sides: 3)
        ctx.stroke(tri, with: .color(accent.opacity(0.8)), style: StrokeStyle(lineWidth: 1.5))
    }

    // 12. Mirror: Bilateral crystalline wings reflecting opposite roll across symmetry axis
    private func drawMirror(_ ctx: inout GraphicsContext, c: CGPoint, r: CGFloat, a: TelemetryPacket, b: TelemetryPacket, role: PlayerRole, p: Double) {
        // Central vertical mirror plane
        var axis = Path()
        axis.move(to: CGPoint(x: c.x, y: c.y - r * 1.05))
        axis.addLine(to: CGPoint(x: c.x, y: c.y + r * 1.05))
        OrbitDraw.luminousStroke(&ctx, path: axis, color: OrbitPalette.starlight.opacity(0.45), lineWidth: 1.0, glowOpacity: 0.14, dash: [4, 5])

        let wings: [(Double, CGFloat, Color)] = [
            (a.roll, -1, role == .alpha ? accent : OrbitPalette.starlight.opacity(0.75)),
            (-b.roll, 1, role == .beta ? accent : OrbitPalette.starlight.opacity(0.75))
        ]
        let goal: CGFloat = engine.sessionState.stage == 1 ? -0.6 : 0.6
        for (angle, side, col) in wings {
            let landing = CGPoint(x: c.x + side*cos(goal)*r*0.95, y: c.y - sin(goal)*r*0.95)
            ctx.stroke(Path(ellipseIn: CGRect(x: landing.x-12, y: landing.y-12, width: 24, height: 24)),
                       with: .color(col.opacity(0.65)), lineWidth: 1.5)
            let tip = CGPoint(x: c.x + side * CGFloat(cos(angle)) * r * 0.95, y: c.y - CGFloat(sin(angle)) * r * 0.95)
            var w = Path()
            w.move(to: c)
            w.addLine(to: tip)
            OrbitDraw.luminousStroke(&ctx, path: w, color: col, lineWidth: 2.4, glowOpacity: 0.24)
            OrbitDraw.celestialBody(&ctx, center: tip, radius: 6.5, color: col, bloomScale: 2.4)
        }
    }

    // 13. Bookends: Twin parallel tilted monoliths framing a levitating orb
    private func drawBookends(_ ctx: inout GraphicsContext, c: CGPoint, r: CGFloat, a: TelemetryPacket, b: TelemetryPacket, role: PlayerRole, p: Double) {
        let monoliths: [(CGFloat, Double, Color)] = [
            (-r * 0.56, a.pitch, role == .alpha ? accent : OrbitPalette.starlight.opacity(0.75)),
            (r * 0.56, b.pitch, role == .beta ? accent : OrbitPalette.starlight.opacity(0.75))
        ]
        for (xOffset, pitch, col) in monoliths {
            let closed = xOffset < 0 ? a.gravityZ : b.gravityZ
            let folding = engine.sessionState.stage > 0
            let fraction = min(1, max(0, (closed + 0.7) / 1.45))
            var layer = ctx
            layer.translateBy(x: c.x + xOffset, y: c.y)
            let angle = folding ? (xOffset < 0 ? 1 : -1) * fraction * .pi / 2 : max(-1.2, min(1.2, pitch)) - 0.78
            layer.rotate(by: .radians(angle))
            let rect = CGRect(x: -7, y: -r * 0.65, width: 14, height: r * 1.30)
            layer.fill(Path(roundedRect: rect, cornerRadius: 7), with: .color(col.opacity(0.24)))
            OrbitDraw.luminousStroke(&layer, path: Path(roundedRect: rect, cornerRadius: 7), color: col, lineWidth: 1.6, glowOpacity: 0.22)
        }
        OrbitDraw.celestialBody(&ctx, center: c, radius: CGFloat(10 + p * 8), color: accent, bloomScale: 2.6)
    }

    // 14. Right-Angle: Orthogonal L-frame (A flat horizontal, B upright vertical) meeting at 90°
    private func drawRightAngle(_ ctx: inout GraphicsContext, c: CGPoint, r: CGFloat, a: TelemetryPacket, b: TelemetryPacket, role: PlayerRole, p: Double) {
        let corner = CGPoint(x: c.x - r * 0.55, y: c.y + r * 0.55)
        let len = r * 1.25

        // Alpha baseline beam
        let aAngle = max(0.0, min(1.6, a.pitch))
        let aTip = CGPoint(x: corner.x + CGFloat(cos(aAngle)) * len, y: corner.y - CGFloat(sin(aAngle)) * len)
        var aPath = Path()
        aPath.move(to: corner)
        aPath.addLine(to: aTip)
        OrbitDraw.luminousStroke(&ctx, path: aPath, color: role == .alpha ? accent : OrbitPalette.starlight.opacity(0.78), lineWidth: 2.4, glowOpacity: 0.22)

        // Beta vertical beam
        let bAngle = max(0.0, min(1.6, b.pitch))
        let bTip = CGPoint(x: corner.x + CGFloat(cos(bAngle)) * len, y: corner.y - CGFloat(sin(bAngle)) * len)
        var bPath = Path()
        bPath.move(to: corner)
        bPath.addLine(to: bTip)
        OrbitDraw.luminousStroke(&ctx, path: bPath, color: role == .beta ? accent : OrbitPalette.starlight.opacity(0.78), lineWidth: 2.4, glowOpacity: 0.22)

        let myTurn = (engine.sessionState.stage == 0) == (role == .beta)
        let end = CGPoint(x: corner.x + (myTurn ? 0 : len), y: corner.y - (myTurn ? len : 0))
        ctx.stroke(Path(ellipseIn: CGRect(x: end.x-11, y: end.y-11, width: 22, height: 22)),
                   with: .color(accent), lineWidth: 2)

        // Precision 90° right-angle registration square
        let sq: CGFloat = 22
        var mark = Path()
        mark.move(to: CGPoint(x: corner.x + sq, y: corner.y))
        mark.addLine(to: CGPoint(x: corner.x + sq, y: corner.y - sq))
        mark.addLine(to: CGPoint(x: corner.x, y: corner.y - sq))
        ctx.stroke(mark, with: .color(accent.opacity(0.45 + p * 0.55)), style: StrokeStyle(lineWidth: 1.4))
    }

    // 15. Night Watch: Split nocturnal watch (A lunar eclipse shield + B dimmed low-power lantern)
    private func drawNightWatch(_ ctx: inout GraphicsContext, c: CGPoint, r: CGFloat, a: TelemetryPacket, b: TelemetryPacket, role: PlayerRole, p: Double) {
        let leftC = CGPoint(x: c.x - r * 0.45, y: c.y)
        let rightC = CGPoint(x: c.x + r * 0.45, y: c.y)

        // Alpha: Eclipsed moon
        let aCol = role == .alpha ? accent : OrbitPalette.lunarViolet
        OrbitDraw.luminousStroke(&ctx, path: Path(ellipseIn: CGRect(x: leftC.x - 32, y: leftC.y - 32, width: 64, height: 64)), color: aCol, lineWidth: 1.6, glowOpacity: 0.20)
        let occShift: CGFloat = a.isProximityCovered ? 0 : 18
        ctx.fill(Path(ellipseIn: CGRect(x: leftC.x - 29 + occShift, y: leftC.y - 29, width: 58, height: 58)), with: .color(OrbitPalette.oledBlack))

        // Beta: Low-power dimmed lantern diamond
        let bCol = b.isLowPowerMode ? OrbitPalette.solarAmber : (role == .beta ? accent : OrbitPalette.starlight.opacity(0.65))
        let dim = OrbitDraw.clamp01(Double(b.screenBrightness))
        let lantern = OrbitDraw.polygonPath(center: rightC, radius: 30, sides: 4)
        ctx.fill(lantern, with: .color(bCol.opacity(0.12 + dim * 0.45)))
        OrbitDraw.luminousStroke(&ctx, path: lantern, color: bCol, lineWidth: 1.6, glowOpacity: 0.20)
    }

    // 16. Crossfade: Dual harmonic equalizer (A dim + half-vol wave, B bright + silent beam)
    private func drawCrossfade(_ ctx: inout GraphicsContext, c: CGPoint, r: CGFloat, a: TelemetryPacket, b: TelemetryPacket, role: PlayerRole, p: Double, t: TimeInterval) {
        let la = OrbitDraw.clamp01(Double(a.screenBrightness))
        let va = OrbitDraw.clamp01(Double(a.outputVolume))
        let lb = OrbitDraw.clamp01(Double(b.screenBrightness))
        let vb = OrbitDraw.clamp01(Double(b.outputVolume))

        // Upper channel (Alpha) & lower channel (Beta)
        for (idx, light, vol, isLocal) in [(0, la, va, role == .alpha), (1, lb, vb, role == .beta)] {
            let yBase = c.y + (idx == 0 ? -r * 0.42 : r * 0.42)
            let col = isLocal ? accent : OrbitPalette.starlight.opacity(0.72)
            var wave = Path()
            for s in 0...40 {
                let frac = Double(s) / 40.0
                let x = c.x - r * 0.92 + CGFloat(frac) * r * 1.84
                let y = yBase + CGFloat(sin(frac * .pi * 4.0 + t * 3.0) * sin(frac * .pi) * vol * 26.0)
                if s == 0 { wave.move(to: CGPoint(x: x, y: y)) } else { wave.addLine(to: CGPoint(x: x, y: y)) }
            }
            OrbitDraw.luminousStroke(&ctx, path: wave, color: col, lineWidth: 1.8, glowOpacity: 0.20)
            OrbitDraw.celestialBody(&ctx, center: CGPoint(x: c.x - r * 0.92 + CGFloat(light) * r * 1.84, y: yBase), radius: 7, color: col, bloomScale: 2.3)
        }
    }

    // 17. Relay: Upright charging transmitter tower (A) beaming particles to flat still receiver (B)
    private func drawRelay(_ ctx: inout GraphicsContext, c: CGPoint, r: CGFloat, a: TelemetryPacket, b: TelemetryPacket, role: PlayerRole, p: Double, t: TimeInterval) {
        let tx = CGPoint(x: c.x - r * 0.62, y: c.y)
        let rx = CGPoint(x: c.x + r * 0.62, y: c.y)

        // Transmitter spire (A)
        let aCol = a.isCharging ? OrbitPalette.solarAmber : (role == .alpha ? accent : OrbitPalette.starlight.opacity(0.6))
        var spire = Path()
        spire.move(to: CGPoint(x: tx.x, y: tx.y + 42))
        spire.addLine(to: CGPoint(x: tx.x, y: tx.y - 42))
        OrbitDraw.luminousStroke(&ctx, path: spire, color: aCol, lineWidth: 2.4, glowOpacity: 0.24)
        OrbitDraw.celestialBody(&ctx, center: CGPoint(x: tx.x, y: tx.y - 42), radius: 6, color: aCol, bloomScale: 2.4)

        // Receiver dish (B)
        let bCol = role == .beta ? accent : OrbitPalette.celestialCyan
        var dish = Path()
        dish.move(to: CGPoint(x: rx.x - 28, y: rx.y + 12))
        dish.addLine(to: CGPoint(x: rx.x + 28, y: rx.y + 12))
        OrbitDraw.luminousStroke(&ctx, path: dish, color: bCol, lineWidth: 2.2, glowOpacity: 0.22)

        // Energy particles arcing from A to B
        for i in 0..<5 {
            let f = (t * 0.65 + Double(i) / 5.0).truncatingRemainder(dividingBy: 1.0)
            let px = tx.x + (rx.x - tx.x) * CGFloat(f)
            let py = tx.y - 42 * CGFloat(1.0 - f) - CGFloat(sin(f * .pi)) * 34
            OrbitDraw.celestialBody(&ctx, center: CGPoint(x: px, y: py), radius: 3.2, color: accent, bloomScale: 2.0)
        }
    }

    // 18. Equilibrium: Intricate 3-ring gyroscopic armillary sphere balancing mirrored roll & parallel pitch
    private func drawEquilibrium(_ ctx: inout GraphicsContext, c: CGPoint, r: CGFloat, a: TelemetryPacket, b: TelemetryPacket, role: PlayerRole, p: Double, t: TimeInterval) {
        OrbitDraw.astrolabeRing(&ctx, center: c, radius: r, color: OrbitPalette.starlight.opacity(0.18), ticks: 24, tickLength: 4)

        let rings: [(Double, Color, CGFloat)] = [
            (a.roll, role == .alpha ? accent : OrbitPalette.celestialCyan, 0.88),
            (-b.roll, role == .beta ? accent : OrbitPalette.solarAmber, 0.72),
            ((a.pitch - b.pitch) * 1.4, OrbitPalette.starlight.opacity(0.65), 0.54)
        ]
        for (angle, col, frac) in rings {
            var layer = ctx
            layer.translateBy(x: c.x, y: c.y)
            layer.rotate(by: .radians(angle))
            let rx = r * frac
            let ry = r * frac * 0.42
            OrbitDraw.luminousStroke(&layer, path: Path(ellipseIn: CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2)),
                                     color: col, lineWidth: 1.6, glowOpacity: 0.20)
        }
        OrbitDraw.celestialBody(&ctx, center: c, radius: CGFloat(7 + p * 6), color: accent, bloomScale: 2.6)
    }
}
