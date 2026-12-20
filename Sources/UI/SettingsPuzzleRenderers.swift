import SwiftUI

/// Purpose-built geometric artwork for all 6 `SettingsPuzzle` levels.
/// Replaces generic SF symbols with expressive astronomical & optical instruments.
struct SettingsPuzzleRendererView: View {
    let engine: PuzzleEngine
    let puzzle: SettingsPuzzle
    let accent: Color

    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let step = engine.localTelemetry.settingsStep
        let total = puzzle.symbols.count
        let progress = OrbitDraw.clamp01(engine.isSolved ? 1.0 : Double(step) / Double(max(1, total)))
        let tel = engine.isSimulatorOverrideEnabled ? engine.simulatedAlphaTelemetry : engine.localTelemetry

        TimelineView(.animation(
            minimumInterval: OrbitPerformance.frameInterval(reduceMotion: reduced, active: scenePhase == .active, idle: true),
            paused: OrbitPerformance.shouldPause(scenePhase: scenePhase, reduceMotion: reduced)
        )) { clock in
            let time = reduced ? 0.0 : clock.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                let center = CGPoint(x: size.width * 0.5, y: size.height * 0.48)
                let radius = min(size.width, size.height) * 0.30

                // Subtle background radial aura
                OrbitDraw.radialBloom(&context, center: center, radius: radius * 1.45, color: accent, intensity: 0.10 + progress * 0.12)

                switch puzzle {
                case .phase:
                    drawPhase(&context, center: center, radius: radius, step: step, time: time, progress: progress)
                case .scale:
                    drawScale(&context, center: center, radius: radius, step: step, time: time, progress: progress)
                case .reserve:
                    drawReserve(&context, center: center, radius: radius, step: step, isLowPower: tel.isLowPowerMode, time: time, progress: progress)
                case .horizon:
                    drawHorizon(&context, center: center, radius: radius, step: step, brightness: Double(tel.screenBrightness), time: time, progress: progress)
                case .hush:
                    drawHush(&context, center: center, radius: radius, step: step, volume: Double(tel.outputVolume), time: time, progress: progress)
                case .twilight:
                    drawTwilight(&context, center: center, radius: radius, step: step, brightness: Double(tel.screenBrightness), time: time, progress: progress)
                }

                // Step milestone orbital pips below artwork
                drawStepOrbit(&context, center: CGPoint(x: center.x, y: center.y + radius + 42), step: step, total: total)
            }
        }
        .modifier(TwoFingerLongPressModifier(minimumPressDuration: 0.75) { engine.exitPuzzle() })
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Settings puzzle, \(step) of \(total) steps complete")
    }

    // 1. Phase (Light/Dark toggle): Dichromatic celestial inversion disc
    private func drawPhase(_ ctx: inout GraphicsContext, center: CGPoint, radius: CGFloat, step: Int, time: TimeInterval, progress: Double) {
        let rot = Double(step) * .pi + (reduced ? 0 : sin(time * 0.6) * 0.04)
        OrbitDraw.astrolabeRing(&ctx, center: center, radius: radius * 1.16, color: accent.opacity(0.24), ticks: 16, tickLength: 4)

        var layer = ctx
        layer.translateBy(x: center.x, y: center.y)
        layer.rotate(by: .radians(rot))

        // Luminous hemisphere
        var lightHalf = Path()
        lightHalf.addArc(center: .zero, radius: radius * 0.86, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false)
        lightHalf.closeSubpath()
        layer.fill(lightHalf, with: .color(OrbitPalette.starlight.opacity(0.92)))

        // Shadowed obsidian hemisphere with luminous accent rim
        var darkHalf = Path()
        darkHalf.addArc(center: .zero, radius: radius * 0.86, startAngle: .degrees(90), endAngle: .degrees(270), clockwise: false)
        darkHalf.closeSubpath()
        layer.fill(darkHalf, with: .color(OrbitPalette.obsidian))

        OrbitDraw.luminousStroke(
            &layer,
            path: Path(ellipseIn: CGRect(x: -radius * 0.86, y: -radius * 0.86, width: radius * 1.72, height: radius * 1.72)),
            color: accent,
            lineWidth: 1.8,
            glowOpacity: 0.24
        )

        // Opposite polarity inner pips
        layer.fill(Path(ellipseIn: CGRect(x: radius * 0.28, y: -7, width: 14, height: 14)), with: .color(OrbitPalette.oledBlack))
        OrbitDraw.celestialBody(&layer, center: CGPoint(x: -radius * 0.35, y: 0), radius: 7, color: accent, bloomScale: 2.2)

        OrbitDraw.harmonicProgressArc(&ctx, center: center, radius: radius * 1.02, progress: progress, color: accent)
    }

    // 2. Scale (Dynamic Type): Golden-ratio expanding proportion reticles
    private func drawScale(_ ctx: inout GraphicsContext, center: CGPoint, radius: CGFloat, step: Int, time: TimeInterval, progress: Double) {
        let pulse = reduced ? 0.0 : sin(time * 1.4) * 0.04
        let ratios: [CGFloat] = [0.32, 0.52, 0.78, 1.06]
        for (i, rFrac) in ratios.enumerated() {
            let expand: CGFloat = step == 1 ? 1.14 : 1.0
            let r = radius * rFrac * expand * CGFloat(1.0 + pulse * Double(i + 1) * 0.3)
            let isFocus = (step == 0 && i == 2) || (step == 1 && i == 1) || (step >= 2 && i == 3)
            let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
            OrbitDraw.luminousStroke(
                &ctx,
                path: Path(ellipseIn: rect),
                color: isFocus ? accent : OrbitPalette.starlight.opacity(0.22),
                lineWidth: isFocus ? 1.9 : 0.9,
                glowOpacity: isFocus ? 0.24 : 0.0
            )
        }
        // Precision proportion crosshairs
        var cross = Path()
        cross.move(to: CGPoint(x: center.x - radius * 1.2, y: center.y))
        cross.addLine(to: CGPoint(x: center.x + radius * 1.2, y: center.y))
        cross.move(to: CGPoint(x: center.x, y: center.y - radius * 1.2))
        cross.addLine(to: CGPoint(x: center.x, y: center.y + radius * 1.2))
        ctx.stroke(cross, with: .color(OrbitPalette.starlight.opacity(0.14)), style: StrokeStyle(lineWidth: 0.8))

        // Nested geometric diamond core scaling with step
        let coreR = radius * (step == 1 ? 0.44 : 0.26)
        let poly = OrbitDraw.polygonPath(center: center, radius: coreR, sides: 4)
        ctx.fill(poly, with: .color(accent.opacity(0.18)))
        OrbitDraw.luminousStroke(&ctx, path: poly, color: accent, lineWidth: 1.6, glowOpacity: 0.22)
    }

    // 3. Reserve (Low Power Mode toggle): Crystalline energy lattice
    private func drawReserve(_ ctx: inout GraphicsContext, center: CGPoint, radius: CGFloat, step: Int, isLowPower: Bool, time: TimeInterval, progress: Double) {
        let cellColor = isLowPower ? OrbitPalette.solarAmber : accent
        let hex = OrbitDraw.polygonPath(center: center, radius: radius * 0.86, sides: 6)
        ctx.fill(hex, with: .color(cellColor.opacity(isLowPower ? 0.14 : 0.06)))
        OrbitDraw.luminousStroke(&ctx, path: hex, color: cellColor, lineWidth: 1.8, glowOpacity: 0.22)

        // Inner hexagonal energy bars
        for i in 0..<3 {
            let y = center.y + CGFloat(1 - i) * (radius * 0.34)
            let w = radius * (i == 1 ? 0.92 : 0.62)
            let active = isLowPower ? (i == 0) : (i <= step)
            let bar = CGRect(x: center.x - w * 0.5, y: y - 5, width: w, height: 10)
            ctx.fill(Path(roundedRect: bar, cornerRadius: 5), with: .color(active ? cellColor : OrbitPalette.starlight.opacity(0.12)))
        }
        OrbitDraw.harmonicProgressArc(&ctx, center: center, radius: radius * 1.08, progress: progress, color: cellColor)
    }

    // 4. Horizon (Brightness dip -> peak -> restore): Artificial solar horizon
    private func drawHorizon(_ ctx: inout GraphicsContext, center: CGPoint, radius: CGFloat, step: Int, brightness: Double, time: TimeInterval, progress: Double) {
        let b = OrbitDraw.clamp01(brightness)
        // Horizon line
        var line = Path()
        line.move(to: CGPoint(x: center.x - radius * 1.25, y: center.y))
        line.addLine(to: CGPoint(x: center.x + radius * 1.25, y: center.y))
        ctx.stroke(line, with: .color(OrbitPalette.starlight.opacity(0.28)), style: StrokeStyle(lineWidth: 1.0))

        // Target altitude marker depending on step (0: low, 1: high, 2: mid)
        let targetNorm: Double = step == 0 ? 0.12 : (step == 1 ? 0.85 : 0.50)
        let targetY = center.y + radius * 0.85 - CGFloat(targetNorm) * radius * 1.70
        var marker = Path()
        marker.move(to: CGPoint(x: center.x - radius * 0.55, y: targetY))
        marker.addLine(to: CGPoint(x: center.x + radius * 0.55, y: targetY))
        ctx.stroke(marker, with: .color(accent.opacity(0.55)), style: StrokeStyle(lineWidth: 1.2, dash: [4, 4]))

        // Miniature artificial sun riding brightness elevation
        let sunY = center.y + radius * 0.85 - CGFloat(b) * radius * 1.70
        let sunPos = CGPoint(x: center.x, y: sunY)
        let sunR = CGFloat(16 + b * 18)
        OrbitDraw.celestialBody(&ctx, center: sunPos, radius: sunR, color: OrbitPalette.solarAmber, coreFraction: 0.55, bloomScale: 3.0, bloomIntensity: 0.20 + b * 0.25)

        OrbitDraw.astrolabeRing(&ctx, center: center, radius: radius * 1.12, color: accent.opacity(0.20), ticks: 12)
        OrbitDraw.harmonicProgressArc(&ctx, center: center, radius: radius * 1.12, progress: progress, color: accent)
    }

    // 5. Hush (Volume 0 -> gentle click -> 0): Plucked acoustic string
    private func drawHush(_ ctx: inout GraphicsContext, center: CGPoint, radius: CGFloat, step: Int, volume: Double, time: TimeInterval, progress: Double) {
        let v = OrbitDraw.clamp01(volume)
        let span = radius * 1.25
        let amp = CGFloat(v * Double(radius) * 0.72)

        for harmonic in 1...3 {
            var wave = Path()
            let steps = 48
            for i in 0...steps {
                let frac = Double(i) / Double(steps)
                let x = center.x - span + CGFloat(frac) * span * 2.0
                let env = sin(frac * .pi)
                let y = center.y + CGFloat(sin(frac * .pi * Double(harmonic * 2) + time * Double(harmonic) * 3.0) * env) * amp / CGFloat(harmonic)
                if i == 0 { wave.move(to: CGPoint(x: x, y: y)) } else { wave.addLine(to: CGPoint(x: x, y: y)) }
            }
            OrbitDraw.luminousStroke(&ctx, path: wave, color: accent.opacity(harmonic == 1 ? 0.92 : 0.35), lineWidth: harmonic == 1 ? 1.9 : 1.0, glowOpacity: harmonic == 1 ? 0.22 : 0.08)
        }

        // End anchor nodes
        for s in [-1.0, 1.0] {
            OrbitDraw.celestialBody(&ctx, center: CGPoint(x: center.x + CGFloat(s) * span, y: center.y), radius: 4.5, color: OrbitPalette.starlight, bloomScale: 2.0)
        }
        OrbitDraw.harmonicProgressArc(&ctx, center: center, radius: radius * 1.05, progress: progress, color: accent)
    }

    // 6. Twilight (Dark -> Dim -> Bright Light): Celestial dusk-to-dawn hemisphere
    private func drawTwilight(_ ctx: inout GraphicsContext, center: CGPoint, radius: CGFloat, step: Int, brightness: Double, time: TimeInterval, progress: Double) {
        let b = OrbitDraw.clamp01(brightness)
        OrbitDraw.astrolabeRing(&ctx, center: center, radius: radius * 1.12, color: accent.opacity(0.28), ticks: 24, tickLength: 4)

        // Outer celestial sphere
        let sphereRect = CGRect(x: center.x - radius * 0.84, y: center.y - radius * 0.84, width: radius * 1.68, height: radius * 1.68)
        ctx.fill(Path(ellipseIn: sphereRect), with: .color(OrbitPalette.obsidian))
        OrbitDraw.luminousStroke(&ctx, path: Path(ellipseIn: sphereRect), color: accent.opacity(0.85), lineWidth: 1.5, glowOpacity: 0.20)

        // Crescent moon (left) & rising dawn sun (right) transitioning across steps
        let moonAlpha = step < 2 ? 0.95 : 0.25
        let sunAlpha = step >= 2 ? 0.95 : (0.20 + b * 0.45)

        let moonPos = CGPoint(x: center.x - radius * 0.28, y: center.y - radius * 0.14)
        OrbitDraw.celestialBody(&ctx, center: moonPos, radius: 14, color: OrbitPalette.lunarViolet.opacity(moonAlpha), bloomScale: 2.2)
        ctx.fill(Path(ellipseIn: CGRect(x: moonPos.x - 6, y: moonPos.y - 16, width: 22, height: 22)), with: .color(OrbitPalette.obsidian))

        let sunPos = CGPoint(x: center.x + radius * 0.28, y: center.y + radius * (0.28 - CGFloat(b) * 0.45))
        OrbitDraw.celestialBody(&ctx, center: sunPos, radius: CGFloat(10 + b * 10), color: OrbitPalette.solarAmber.opacity(sunAlpha), bloomScale: 2.8)

        OrbitDraw.harmonicProgressArc(&ctx, center: center, radius: radius * 1.12, progress: progress, color: accent)
    }

    private func drawStepOrbit(_ ctx: inout GraphicsContext, center: CGPoint, step: Int, total: Int) {
        let spacing: CGFloat = 24
        let startX = center.x - CGFloat(total - 1) * spacing * 0.5
        for i in 0..<total {
            let pt = CGPoint(x: startX + CGFloat(i) * spacing, y: center.y)
            let done = i < step
            let current = i == step
            if done {
                OrbitDraw.celestialBody(&ctx, center: pt, radius: 4.5, color: accent, bloomScale: 2.2)
            } else {
                let r: CGFloat = current ? 5.0 : 3.5
                ctx.stroke(Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)),
                           with: .color(current ? accent : OrbitPalette.starlight.opacity(0.28)),
                           style: StrokeStyle(lineWidth: current ? 1.5 : 1.0))
            }
        }
    }
}
