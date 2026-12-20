import SwiftUI

struct PuzzleCanvasView: View {
    let engine: PuzzleEngine
    let puzzle: any CoopPuzzle

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let theme = SwissTheme(colorScheme: colorScheme)
        let accent = Orbit.tint(puzzle)

        TimelineView(.animation(
            minimumInterval: OrbitPerformance.frameInterval(reduceMotion: reduced, active: scenePhase == .active),
            paused: OrbitPerformance.shouldPause(scenePhase: scenePhase, reduceMotion: reduced)
        )) { timeline in
            let now = timeline.date
            let time = reduced ? 0.0 : now.timeIntervalSinceReferenceDate
            let progress = OrbitDraw.clamp01(engine.progress)
            let closeness = OrbitDraw.clamp01(engine.closeness)
            let isSolved = engine.isSolved
            let isOccluded = engine.isOccluded
            let alpha = engine.effectiveAlphaTelemetry
            let beta = engine.effectiveBetaTelemetry
            let soloTelemetry = engine.isSimulatorOverrideEnabled ? engine.simulatedAlphaTelemetry : engine.localTelemetry
            let uwb = engine.effectiveUWBState
            let role = engine.localRole

            Canvas { context, size in
                let margin: CGFloat = 18
                let frameRect = CGRect(
                    x: margin,
                    y: max(20, size.height * 0.04),
                    width: max(0, size.width - margin * 2),
                    height: max(0, size.height - max(40, size.height * 0.08))
                )
                let center = CGPoint(x: frameRect.midX, y: frameRect.midY)

                // Subtle reactive ambient field bloom
                OrbitDraw.radialBloom(
                    &context,
                    center: center,
                    radius: min(frameRect.width, frameRect.height) * 0.48,
                    color: accent,
                    intensity: 0.05 + closeness * 0.12
                )

                switch puzzle.id {
                case "tether":
                    drawTether(&context, frame: frameRect, center: center, time: time, uwb: uwb, progress: progress, isSolved: isSolved, isOccluded: isOccluded, accent: accent)
                case "equivalent-exchange":
                    drawEquivalentExchange(&context, frame: frameRect, center: center, time: time, role: role, alpha: alpha, beta: beta, progress: progress, isSolved: isSolved, accent: accent)
                case "blind-and-loud":
                    drawBlindAndLoud(&context, frame: frameRect, center: center, time: time, role: role, alpha: alpha, beta: beta, progress: progress, isSolved: isSolved, accent: accent)
                case "solo-contrast":
                    drawSoloContrast(&context, frame: frameRect, center: center, time: time, telemetry: soloTelemetry, progress: progress, isSolved: isSolved, accent: accent)
                case "solo-stillness":
                    drawSoloStillness(&context, frame: frameRect, center: center, time: time, telemetry: soloTelemetry, progress: progress, isSolved: isSolved, accent: accent)
                case "solo-polarity":
                    drawSoloPolarity(&context, frame: frameRect, center: center, time: time, telemetry: soloTelemetry, progress: progress, isSolved: isSolved, accent: accent)
                default:
                    if let kineticSolo = puzzle as? KineticSoloPuzzle {
                        SoloCanvasRenderers.draw(
                            mechanic: kineticSolo.mechanic,
                            context: &context,
                            input: SoloCanvasRenderers.RenderInput(
                                theme: theme,
                                frame: frameRect,
                                center: center,
                                time: time,
                                telemetry: soloTelemetry,
                                state: engine.sessionState,
                                progress: progress,
                                closeness: closeness,
                                isSolved: isSolved,
                                accent: accent
                            )
                        )
                    } else if let kineticCoop = puzzle as? KineticCoopPuzzle {
                        CoopCanvasRenderers.draw(
                            mechanic: kineticCoop.mechanic,
                            context: &context,
                            input: CoopCanvasRenderers.RenderInput(
                                theme: theme,
                                frame: frameRect,
                                center: center,
                                time: time,
                                role: role,
                                alpha: alpha,
                                beta: beta,
                                uwb: uwb,
                                state: engine.sessionState,
                                progress: progress,
                                closeness: closeness,
                                isSolved: isSolved,
                                isOccluded: isOccluded,
                                accent: accent
                            )
                        )
                    }
                }
            }
        }
        .modifier(TwoFingerLongPressModifier(minimumPressDuration: 0.75) {
            engine.exitPuzzle()
        })
        .onAppear {
            if !engine.hasShownExitHint {
                engine.markExitHintShown()
            }
        }
    }

    // MARK: - 1. Tether (UWB Spatial Tension Field)

    private func drawTether(
        _ ctx: inout GraphicsContext,
        frame: CGRect,
        center: CGPoint,
        time: TimeInterval,
        uwb: UWBState,
        progress: Double,
        isSolved: Bool,
        isOccluded: Bool,
        accent: Color
    ) {
        let lock = isSolved ? 1.0 : progress
        let dirX = max(-1.0, min(1.0, Double(uwb.direction?.x ?? 0)))
        let distance = Double(uwb.distanceMeters ?? 2.2)
        let distNorm = OrbitDraw.clamp01(distance / 2.6)
        let r = min(frame.width, frame.height) * 0.32

        let jitterX: CGFloat = isOccluded ? CGFloat(sin(time * 48) * 3.5) : 0
        let jitterY: CGFloat = isOccluded ? CGFloat(cos(time * 43) * 3.0) : 0

        // Target spatial equilibrium ring (1.5m)
        OrbitDraw.astrolabeRing(&ctx, center: center, radius: r * 0.62, color: OrbitPalette.starlight.opacity(0.16), ticks: 24, tickLength: 4)

        let pullX = CGFloat((1.0 - lock) * dirX * Double(frame.width) * 0.24)
        let sep = CGFloat(24 + distNorm * Double(r) * 0.72 * (1.0 - lock * 0.65))
        let nodeA = CGPoint(x: center.x + pullX - sep + jitterX, y: center.y + jitterY)
        let nodeB = CGPoint(x: center.x + pullX + sep + jitterX, y: center.y - jitterY)

        // Elastic tension field curves connecting the two UWB bodies
        for idx in -2...2 {
            let bow = CGFloat(idx) * CGFloat(14 + abs(distance - 1.5) * 18) * CGFloat(1.0 - lock * 0.75)
            var curve = Path()
            curve.move(to: nodeA)
            curve.addQuadCurve(to: nodeB, control: CGPoint(x: (nodeA.x + nodeB.x) * 0.5, y: center.y + bow))
            let col = isOccluded ? OrbitPalette.dimStarlight.opacity(0.35) : accent.opacity(idx == 0 ? 0.90 : 0.34)
            OrbitDraw.luminousStroke(&ctx, path: curve, color: col, lineWidth: idx == 0 ? 1.8 : 1.0, glowOpacity: idx == 0 ? 0.24 : 0.08, dash: isOccluded ? [4, 5] : [])
        }

        // Two orbital spatial bodies
        OrbitDraw.celestialBody(&ctx, center: nodeA, radius: 11, color: accent, bloomScale: 2.6)
        OrbitDraw.celestialBody(&ctx, center: nodeB, radius: 11, color: OrbitPalette.solarAmber, bloomScale: 2.6)

        if lock > 0.02 {
            OrbitDraw.harmonicProgressArc(&ctx, center: center, radius: r * 0.85, progress: lock, color: accent, lineWidth: 2.2)
        }
    }

    // MARK: - 2. Equivalent Exchange (Complementary Energy Transfer)

    private func drawEquivalentExchange(
        _ ctx: inout GraphicsContext,
        frame: CGRect,
        center: CGPoint,
        time: TimeInterval,
        role: PlayerRole,
        alpha: TelemetryPacket,
        beta: TelemetryPacket,
        progress: Double,
        isSolved: Bool,
        accent: Color
    ) {
        let lock = isSolved ? 1.0 : progress
        let r = min(frame.width, frame.height) * 0.32

        switch role {
        case .alpha:
            // Solar Capacitor: animated charging conduits feeding a miniature artificial sun
            let bright = OrbitDraw.clamp01(Double(alpha.screenBrightness))
            let charging = alpha.isCharging
            OrbitDraw.astrolabeRing(&ctx, center: center, radius: r, color: OrbitPalette.solarAmber.opacity(0.24), ticks: 24, tickLength: 4)

            // 6 radial charging conduits
            for i in 0..<6 {
                let ang = Double(i) * (.pi / 3.0)
                let pOut = CGPoint(x: center.x + CGFloat(cos(ang)) * r * 1.08, y: center.y + CGFloat(sin(ang)) * r * 1.08)
                let pIn = CGPoint(x: center.x + CGFloat(cos(ang)) * r * 0.35, y: center.y + CGFloat(sin(ang)) * r * 0.35)
                var wire = Path()
                wire.move(to: pOut)
                wire.addLine(to: pIn)
                OrbitDraw.luminousStroke(&ctx, path: wire, color: charging ? accent : OrbitPalette.starlight.opacity(0.20), lineWidth: charging ? 1.6 : 1.0, glowOpacity: charging ? 0.22 : 0.0)
                if charging {
                    let frac = (time * 0.85 + Double(i) * 0.16).truncatingRemainder(dividingBy: 1.0)
                    let px = pOut.x + (pIn.x - pOut.x) * CGFloat(frac)
                    let py = pOut.y + (pIn.y - pOut.y) * CGFloat(frac)
                    OrbitDraw.celestialBody(&ctx, center: CGPoint(x: px, y: py), radius: 3.0, color: OrbitPalette.solarAmber, bloomScale: 2.0)
                }
            }

            let sunR = r * CGFloat(0.18 + bright * 0.42)
            OrbitDraw.celestialBody(&ctx, center: center, radius: sunR, color: OrbitPalette.solarAmber, coreFraction: 0.56, bloomScale: 2.9, bloomIntensity: 0.18 + bright * 0.32)
            OrbitDraw.harmonicProgressArc(&ctx, center: center, radius: r * 1.08, progress: lock, color: accent)

        case .beta:
            // Thermal Sink: dimming core + crystallized low-power inverted prism
            let bright = OrbitDraw.clamp01(Double(beta.screenBrightness))
            let lowPower = beta.isLowPowerMode
            let col = lowPower ? OrbitPalette.solarAmber : accent

            let prism = OrbitDraw.polygonPath(center: center, radius: r * 0.88, sides: 3, rotation: .pi * 0.5)
            ctx.fill(prism, with: .color(col.opacity(lowPower ? 0.16 : 0.05)))
            OrbitDraw.luminousStroke(&ctx, path: prism, color: col, lineWidth: 1.8, glowOpacity: lowPower ? 0.25 : 0.12)

            let emberR = r * CGFloat(0.10 + bright * 0.46)
            OrbitDraw.celestialBody(&ctx, center: center, radius: emberR, color: OrbitPalette.starlight.opacity(0.25 + bright * 0.65), bloomScale: 2.2)
            OrbitDraw.harmonicProgressArc(&ctx, center: center, radius: r * 1.04, progress: lock, color: col)
        }
    }

    // MARK: - 3. Blind and Loud (Total Eclipse + Acoustic Interference Mandala)

    private func drawBlindAndLoud(
        _ ctx: inout GraphicsContext,
        frame: CGRect,
        center: CGPoint,
        time: TimeInterval,
        role: PlayerRole,
        alpha: TelemetryPacket,
        beta: TelemetryPacket,
        progress: Double,
        isSolved: Bool,
        accent: Color
    ) {
        let lock = isSolved ? 1.0 : progress
        let r = min(frame.width, frame.height) * 0.32

        switch role {
        case .alpha:
            let align = (alpha.isProximityCovered ? 0.5 : 0.0) + (alpha.isFaceDown ? 0.5 : 0.0)
            let coronaR = r * 0.72
            OrbitDraw.radialBloom(&ctx, center: center, radius: coronaR * 2.1, color: accent, intensity: 0.16 + max(align, lock) * 0.24)
            OrbitDraw.luminousStroke(&ctx, path: Path(ellipseIn: CGRect(x: center.x - coronaR, y: center.y - coronaR, width: coronaR * 2, height: coronaR * 2)),
                                     color: accent, lineWidth: 2.2, glowWidth: 10, glowOpacity: 0.30)

            let offset = CGFloat(1.0 - max(align, lock)) * coronaR * 0.78
            let occC = CGPoint(x: center.x + offset, y: center.y - offset * 0.42)
            let occR = coronaR * 0.93
            ctx.fill(Path(ellipseIn: CGRect(x: occC.x - occR, y: occC.y - occR, width: occR * 2, height: occR * 2)), with: .color(OrbitPalette.oledBlack))
            OrbitDraw.harmonicProgressArc(&ctx, center: center, radius: coronaR + 16, progress: lock, color: accent)

        case .beta:
            let mic = OrbitDraw.clamp01((Double(beta.micDecibels) + 60.0) / 60.0)
            // Standing acoustic interference mandala
            for ring in 0..<5 {
                let raw = (time * (0.32 + mic * 0.9) + Double(ring) / 5.0).truncatingRemainder(dividingBy: 1.0)
                let phase = raw < 0 ? raw + 1.0 : raw
                let rad = r * CGFloat(0.24 + phase * (0.45 + mic * 0.55))
                var wave = Path()
                for s in 0...64 {
                    let a = Double(s) * (2.0 * .pi / 64.0)
                    let mod = sin(a * 6.0 + time * 4.0) * mic * 10.0
                    let pt = CGPoint(x: center.x + CGFloat(cos(a)) * (rad + CGFloat(mod)), y: center.y + CGFloat(sin(a)) * (rad + CGFloat(mod)))
                    if s == 0 { wave.move(to: pt) } else { wave.addLine(to: pt) }
                }
                wave.closeSubpath()
                let alphaFade = (1.0 - phase) * (0.28 + mic * 0.68)
                OrbitDraw.luminousStroke(&ctx, path: wave, color: accent.opacity(alphaFade), lineWidth: 1.4, glowOpacity: 0.16 * alphaFade)
            }
            let core = OrbitDraw.polygonPath(center: center, radius: r * CGFloat(0.22 + lock * 0.08), sides: 4)
            ctx.fill(core, with: .color(accent.opacity(0.20 + lock * 0.65)))
            OrbitDraw.luminousStroke(&ctx, path: core, color: OrbitPalette.starlight, lineWidth: 1.5, glowOpacity: 0.22)
        }
    }

    // MARK: - 4. Solo Contrast (Artificial Sun Dimming + Acoustic Chamber Swelling)

    private func drawSoloContrast(
        _ ctx: inout GraphicsContext,
        frame: CGRect,
        center: CGPoint,
        time: TimeInterval,
        telemetry: TelemetryPacket,
        progress: Double,
        isSolved: Bool,
        accent: Color
    ) {
        let lock = isSolved ? 1.0 : progress
        let bright = OrbitDraw.clamp01(Double(telemetry.screenBrightness))
        let vol = OrbitDraw.clamp01(Double(telemetry.outputVolume))
        let r = min(frame.width, frame.height) * 0.24

        let upperC = CGPoint(x: center.x, y: center.y - r * 1.18)
        let lowerC = CGPoint(x: center.x, y: center.y + r * 1.18)

        // Equilibrium vertical spine connecting sun & sound chamber
        var spine = Path()
        spine.move(to: upperC)
        spine.addLine(to: lowerC)
        ctx.stroke(spine, with: .color(OrbitPalette.starlight.opacity(0.18)), style: StrokeStyle(lineWidth: 1.0))

        // Upper: Miniature artificial sun (target: dim <= 15% into inner ember ring)
        OrbitDraw.astrolabeRing(&ctx, center: upperC, radius: r * 0.34, color: (bright <= 0.15 ? accent : OrbitPalette.starlight.opacity(0.25)), ticks: 8, tickLength: 3)
        let sunR = r * CGFloat(0.16 + bright * 0.68)
        OrbitDraw.celestialBody(&ctx, center: upperC, radius: sunR, color: OrbitPalette.solarAmber, coreFraction: 0.48, bloomScale: 2.6, bloomIntensity: 0.12 + bright * 0.30)

        // Lower: Acoustic harmonic resonator (target: loud >= 85% expanding to outer ring)
        OrbitDraw.astrolabeRing(&ctx, center: lowerC, radius: r * 0.88, color: (vol >= 0.85 ? accent : OrbitPalette.starlight.opacity(0.25)), ticks: 16, tickLength: 4)
        for k in 1...3 {
            let rad = r * CGFloat((0.20 + vol * 0.68) * Double(k) / 3.0)
            var ring = Path()
            for s in 0...48 {
                let a = Double(s) * (2.0 * .pi / 48.0)
                let w = sin(a * Double(k * 3) + time * 3.2) * vol * 6.0
                let pt = CGPoint(x: lowerC.x + CGFloat(cos(a)) * (rad + CGFloat(w)), y: lowerC.y + CGFloat(sin(a)) * (rad + CGFloat(w)))
                if s == 0 { ring.move(to: pt) } else { ring.addLine(to: pt) }
            }
            ring.closeSubpath()
            OrbitDraw.luminousStroke(&ctx, path: ring, color: (vol >= 0.85 ? accent : OrbitPalette.celestialCyan).opacity(0.85), lineWidth: 1.4, glowOpacity: 0.18)
        }

        // Center lock diamond on the equilibrium spine
        if lock > 0.01 {
            let d = OrbitDraw.polygonPath(center: center, radius: CGFloat(8 + lock * 14), sides: 4)
            ctx.fill(d, with: .color(accent))
            OrbitDraw.radialBloom(&ctx, center: center, radius: 34, color: accent, intensity: 0.32 * lock)
        }
    }

    // MARK: - 5. Solo Stillness (Orbital Particles Settling into Eclipsed Singularity)

    private func drawSoloStillness(
        _ ctx: inout GraphicsContext,
        frame: CGRect,
        center: CGPoint,
        time: TimeInterval,
        telemetry: TelemetryPacket,
        progress: Double,
        isSolved: Bool,
        accent: Color
    ) {
        let lock = isSolved ? 1.0 : progress
        let r = min(frame.width, frame.height) * 0.28
        let accel = OrbitDraw.clamp01(telemetry.userAccelerationMagnitude / 0.30)
        let align = (telemetry.isProximityCovered ? 0.5 : 0.0) + (telemetry.isFaceDown ? 0.5 : 0.0)

        // 18 orbiting particles that scatter when moving and settle onto a crisp ring when still
        for i in 0..<18 {
            let ang = Double(i) * (2.0 * .pi / 18.0) + time * (0.25 + accel * 2.2)
            let scatter = CGFloat(accel * Double(r) * 0.52 * (0.4 + OrbitDraw.hash01(i * 17)))
            let dist = r * 1.05 + scatter
            let pt = CGPoint(x: center.x + CGFloat(cos(ang)) * dist, y: center.y + CGFloat(sin(ang)) * dist)
            OrbitDraw.celestialBody(&ctx, center: pt, radius: i % 3 == 0 ? 3.2 : 2.0, color: accel < 0.15 ? accent : OrbitPalette.starlight.opacity(0.6), bloomScale: 2.0, bloomIntensity: 0.18)
        }

        // Core eclipse
        OrbitDraw.luminousStroke(&ctx, path: Path(ellipseIn: CGRect(x: center.x - r * 0.72, y: center.y - r * 0.72, width: r * 1.44, height: r * 1.44)), color: accent, lineWidth: 2.0, glowOpacity: 0.25)
        let shift = CGFloat(1.0 - max(align, lock)) * r * 0.55
        let occR = r * 0.67
        ctx.fill(Path(ellipseIn: CGRect(x: center.x + shift - occR, y: center.y - shift * 0.4 - occR, width: occR * 2, height: occR * 2)), with: .color(OrbitPalette.oledBlack))

        OrbitDraw.harmonicProgressArc(&ctx, center: center, radius: r * 1.18, progress: lock, color: accent)
    }

    // MARK: - 6. Solo Polarity (Magnetic Dipole with Live Particle Trajectories)

    private func drawSoloPolarity(
        _ ctx: inout GraphicsContext,
        frame: CGRect,
        center: CGPoint,
        time: TimeInterval,
        telemetry: TelemetryPacket,
        progress: Double,
        isSolved: Bool,
        accent: Color
    ) {
        let lock = isSolved ? 1.0 : progress
        let field = OrbitDraw.clamp01((telemetry.magneticFieldMicroTesla - 50.0) / 70.0)
        let intensity = max(field, lock)
        let poleY = min(frame.height * 0.28, 155) * CGFloat(1.0 - intensity * 0.22)
        let topPole = CGPoint(x: center.x, y: center.y - poleY)
        let botPole = CGPoint(x: center.x, y: center.y + poleY)

        // Luminous dipole flux curves + animated particles riding the field lines
        for side in [-1.0, 1.0] {
            for idx in 1...5 {
                let spread = CGFloat(idx) * min(frame.width * 0.10, 34) * CGFloat(1.0 - intensity * 0.52)
                let wave = CGFloat(sin(time * (1.6 + intensity * 2.5) + Double(idx)) * (1.0 - lock) * 3.5)
                let cx = center.x + CGFloat(side) * (spread + wave)

                var curve = Path()
                curve.move(to: topPole)
                curve.addCurve(to: botPole,
                               control1: CGPoint(x: cx, y: center.y - poleY * 0.55),
                               control2: CGPoint(x: cx, y: center.y + poleY * 0.55))
                let col = intensity > 0.7 ? accent : OrbitPalette.starlight.opacity(0.38 + intensity * 0.45)
                OrbitDraw.luminousStroke(&ctx, path: curve, color: col, lineWidth: idx == 1 ? 1.6 : 1.0, glowOpacity: idx == 1 ? 0.20 : 0.08)

                // Charged particle gliding along flux line
                let t = (time * (0.35 + intensity * 0.5) + Double(idx) * 0.21).truncatingRemainder(dividingBy: 1.0)
                let mt = 1.0 - t
                let px = mt * mt * mt * topPole.x + 3 * mt * mt * t * cx + 3 * mt * t * t * cx + t * t * t * botPole.x
                let py = mt * mt * mt * topPole.y + 3 * mt * mt * t * (center.y - poleY * 0.55) + 3 * mt * t * t * (center.y + poleY * 0.55) + t * t * t * botPole.y
                ctx.fill(Path(ellipseIn: CGRect(x: px - 2, y: py - 2, width: 4, height: 4)), with: .color(accent.opacity(0.85)))
            }
        }

        // Dipole stars
        OrbitDraw.celestialBody(&ctx, center: topPole, radius: 5.5, color: OrbitPalette.starlight, bloomScale: 2.2)
        OrbitDraw.celestialBody(&ctx, center: botPole, radius: 5.5, color: OrbitPalette.starlight, bloomScale: 2.2)

        // Central crystallizing core diamond
        let coreR = min(frame.width, frame.height) * CGFloat(0.10 + lock * 0.04)
        let poly = OrbitDraw.polygonPath(center: center, radius: coreR, sides: 4)
        ctx.fill(poly, with: .color(accent.opacity(0.20 + lock * 0.65)))
        OrbitDraw.luminousStroke(&ctx, path: poly, color: accent, lineWidth: 1.8, glowOpacity: 0.25)
    }
}
