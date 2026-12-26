import SwiftUI

/// Reusable procedural completion choreography system with 7 family styles
/// and deterministic per-puzzle geometric variations. Zero confetti or victory banners.
enum CompletionFamily: String, CaseIterable, Sendable {
    case geometricTransformation
    case particleConvergence
    case energyPropagation
    case elasticMovement
    case orbitalMotion
    case waveInterference
    case fragmentationReconstruction

    static func family(for puzzleID: String) -> CompletionFamily {
        if let nova = NovaPuzzle.all.first(where: { $0.id == puzzleID }) {
            return allCases[nova.shape % allCases.count]
        }
        switch puzzleID {
        case "incline", "port", "keystone", "bookends", "right-angle", "prism-lock", "domino":
            return .geometricTransformation
        case "solo-stillness", "eclipse", "blackout", "night-watch", "gravity-well", "covert-ops":
            return .particleConvergence
        case "reserve", "anchor", "power-cycle", "switch-reserve", "equivalent-exchange", "power-handoff", "relay":
            return .energyPropagation
        case "pendulum", "metronome", "coin-flip", "kinetic-jolt", "flip-flop", "sync-pulse", "passing-baton":
            return .elasticMovement
        case "sundial", "compass-rose", "horizon-spin", "twins", "see-saw", "orbit", "accord", "tether", "equilibrium", "waltz", "counter-spin":
            return .orbitalMotion
        case "solo-contrast", "blind-and-loud", "whisper-shout", "echo-clap", "volume-ladder", "dimmer-sweep",
             "switch-hush", "switch-horizon", "duet-echo", "crescendo", "volume-chorus", "crossfade", "light-wave", "silent-march":
            return .waveInterference
        default:
            return .fragmentationReconstruction
        }
    }
}

struct CompletionAnimationView: View {
    let puzzleID: String
    let accent: Color
    var fixedPhase: Double? = nil
    var onFinished: (() -> Void)? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var startDate: Date = Date()
    @State private var didNotifyFinish = false

    private let duration: TimeInterval = 1.45

    var body: some View {
        let family = CompletionFamily.family(for: puzzleID)
        let seed = OrbitDraw.puzzleSeed(puzzleID)

        Group {
            if let fixedPhase {
                canvas(phase: OrbitDraw.clamp01(fixedPhase), family: family, seed: seed)
            } else if reduceMotion {
                canvas(phase: 0.92, family: family, seed: seed)
                    .task {
                        do { try await Task.sleep(for: .milliseconds(700)) } catch { return }
                        notifyOnce()
                    }
            } else {
                TimelineView(.animation(minimumInterval: OrbitPerformance.frameInterval(reduceMotion: false, active: scenePhase == .active), paused: scenePhase != .active)) { timeline in
                    let elapsed = timeline.date.timeIntervalSince(startDate)
                    let phase = OrbitDraw.clamp01(elapsed / duration)
                    canvas(phase: phase, family: family, seed: seed)
                        .onChange(of: phase >= 1.0, initial: true) { _, done in
                            if done { notifyOnce() }
                        }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func notifyOnce() {
        guard !didNotifyFinish else { return }
        didNotifyFinish = true
        onFinished?()
    }

    private func canvas(phase: Double, family: CompletionFamily, seed: Int) -> some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
            let maxR = min(size.width, size.height) * 0.42
            let easeOut = 1.0 - pow(1.0 - phase, 3.0)
            let envelope = sin(min(1.0, phase) * .pi)
            let sides = 3 + abs(seed) % 5

            // Central calm flash that resolves into a crisp star emblem
            OrbitDraw.radialBloom(
                &context,
                center: center,
                radius: maxR * CGFloat(0.45 + easeOut * 0.55),
                color: accent,
                intensity: 0.24 * (0.35 + envelope * 0.65)
            )

            switch family {
            case .geometricTransformation:
                drawGeometricTransformation(&context, center: center, maxR: maxR, t: easeOut, sides: sides)
            case .particleConvergence:
                drawParticleConvergence(&context, center: center, maxR: maxR, t: phase, seed: seed)
            case .energyPropagation:
                drawEnergyPropagation(&context, center: center, maxR: maxR, t: easeOut, seed: seed)
            case .elasticMovement:
                drawElasticMovement(&context, center: center, maxR: maxR, t: phase, seed: seed)
            case .orbitalMotion:
                drawOrbitalMotion(&context, center: center, maxR: maxR, t: easeOut, seed: seed)
            case .waveInterference:
                drawWaveInterference(&context, center: center, maxR: maxR, t: phase, seed: seed)
            case .fragmentationReconstruction:
                drawFragmentation(&context, center: center, maxR: maxR, t: phase, sides: sides)
            }

            // Final perfected star core emerging in the closing third
            if phase > 0.55 {
                let lockT = OrbitDraw.clamp01((phase - 0.55) / 0.45)
                let coreR = CGFloat(6.0 + lockT * 12.0)
                OrbitDraw.celestialBody(&context, center: center, radius: coreR, color: accent, coreFraction: 0.55, bloomScale: 2.8, bloomIntensity: 0.34 * lockT)
            }
        }
    }

    // 1. Nested rotating polygons morphing into symmetry lock
    private func drawGeometricTransformation(_ ctx: inout GraphicsContext, center: CGPoint, maxR: CGFloat, t: Double, sides: Int) {
        for layer in 0..<4 {
            let frac = Double(layer + 1) / 4.0
            let r = maxR * CGFloat(0.28 + frac * 0.68) * CGFloat(1.18 - t * 0.22)
            let rot = -.pi * 0.5 + (1.0 - t) * Double(layer % 2 == 0 ? 1 : -1) * (.pi * 0.65)
            let poly = OrbitDraw.polygonPath(center: center, radius: r, sides: sides + (layer % 2), rotation: rot)
            OrbitDraw.luminousStroke(&ctx, path: poly, color: accent.opacity(0.35 + (1.0 - frac * 0.4) * 0.65), lineWidth: layer == 0 ? 2.0 : 1.2, glowOpacity: 0.16)
        }
    }

    // 2. Luminous particles spiraling inward into a crisp singularity
    private func drawParticleConvergence(_ ctx: inout GraphicsContext, center: CGPoint, maxR: CGFloat, t: Double, seed: Int) {
        let count = 28
        let inward = pow(1.0 - t, 1.7)
        for i in 0..<count {
            let baseAngle = Double(i) * (2.0 * .pi / Double(count)) + OrbitDraw.hash01(seed + i) * 0.4
            let spiral = baseAngle + t * 2.6 * (i.isMultiple(of: 2) ? 1.0 : -0.8)
            let dist = maxR * CGFloat(0.25 + OrbitDraw.hash01(seed + i * 7) * 0.85) * CGFloat(inward)
            let pt = CGPoint(x: center.x + CGFloat(cos(spiral)) * dist, y: center.y + CGFloat(sin(spiral)) * dist)
            let dotR: CGFloat = i % 4 == 0 ? 3.2 : 1.8
            ctx.fill(Path(ellipseIn: CGRect(x: pt.x - dotR, y: pt.y - dotR, width: dotR * 2, height: dotR * 2)),
                     with: .color((i % 3 == 0 ? OrbitPalette.starlight : accent).opacity(0.35 + (1.0 - inward) * 0.65)))
        }
        let horizonR = maxR * CGFloat(0.18 + 0.35 * (1.0 - inward))
        OrbitDraw.astrolabeRing(&ctx, center: center, radius: horizonR, color: accent.opacity(0.55), ticks: 12)
    }

    // 3. Concentric energy pulses propagating outward along radial conduits
    private func drawEnergyPropagation(_ ctx: inout GraphicsContext, center: CGPoint, maxR: CGFloat, t: Double, seed: Int) {
        let spokes = 6 + abs(seed) % 4
        var conduit = Path()
        for i in 0..<spokes {
            let a = Double(i) * (2.0 * .pi / Double(spokes))
            let len = maxR * CGFloat(0.18 + t * 0.82)
            conduit.move(to: CGPoint(x: center.x + CGFloat(cos(a)) * 12, y: center.y + CGFloat(sin(a)) * 12))
            conduit.addLine(to: CGPoint(x: center.x + CGFloat(cos(a)) * len, y: center.y + CGFloat(sin(a)) * len))
        }
        OrbitDraw.luminousStroke(&ctx, path: conduit, color: accent.opacity(0.75 * (1.0 - t * 0.35)), lineWidth: 1.4, glowOpacity: 0.22)

        for wave in 0..<3 {
            let wT = OrbitDraw.clamp01(t * 1.25 - Double(wave) * 0.18)
            guard wT > 0 else { continue }
            let r = maxR * CGFloat(0.15 + wT * 0.90)
            let ring = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
            OrbitDraw.luminousStroke(&ctx, path: ring, color: accent.opacity((1.0 - wT * 0.78) * 0.9), lineWidth: 1.8, glowOpacity: 0.18)
        }
    }

    // 4. Spring-damped elastic rings snapping into precision alignment
    private func drawElasticMovement(_ ctx: inout GraphicsContext, center: CGPoint, maxR: CGFloat, t: Double, seed: Int) {
        let damped = 1.0 - exp(-t * 5.2) * cos(t * 15.0)
        for i in 0..<4 {
            let baseR = maxR * CGFloat(0.24 + Double(i) * 0.20)
            let sign: Double = i.isMultiple(of: 2) ? 1.0 : -1.0
            let stretch = 1.0 + sign * (1.0 - damped) * 0.28
            let rx = baseR * CGFloat(stretch)
            let ry = baseR / CGFloat(max(0.55, stretch))
            let rect = CGRect(x: center.x - rx, y: center.y - ry, width: rx * 2, height: ry * 2)
            OrbitDraw.luminousStroke(&ctx, path: Path(ellipseIn: rect), color: accent.opacity(0.45 + Double(3 - i) * 0.14), lineWidth: 1.5, glowOpacity: 0.16)
        }
        let satAngle = Double(seed % 6) + damped * .pi * 2.0
        let satR = maxR * 0.64
        let sat = CGPoint(x: center.x + CGFloat(cos(satAngle)) * satR, y: center.y + CGFloat(sin(satAngle)) * satR)
        OrbitDraw.celestialBody(&ctx, center: sat, radius: 5, color: OrbitPalette.starlight, bloomScale: 2.2)
    }

    // 5. Planetary syzygy alignment along an inclined orbital plane
    private func drawOrbitalMotion(_ ctx: inout GraphicsContext, center: CGPoint, maxR: CGFloat, t: Double, seed: Int) {
        let tilt = Double(seed % 3 - 1) * 0.28
        for i in 1...4 {
            let r = maxR * CGFloat(Double(i) * 0.23)
            let ring = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
            ctx.stroke(ring, with: .color(accent.opacity(0.22 + Double(i) * 0.08)), style: StrokeStyle(lineWidth: 1.0))
            let startAngle = Double(i) * 1.45 + tilt
            let angle = startAngle + (tilt - startAngle) * t
            let pt = CGPoint(x: center.x + CGFloat(cos(angle)) * r, y: center.y + CGFloat(sin(angle)) * r)
            OrbitDraw.celestialBody(&ctx, center: pt, radius: CGFloat(3.5 + Double(4 - i) * 0.9), color: i == 1 ? OrbitPalette.starlight : accent, bloomScale: 2.2)
        }
        // Syzygy alignment axis emerging as planets align
        if t > 0.45 {
            let a = OrbitDraw.clamp01((t - 0.45) / 0.55)
            var axis = Path()
            axis.move(to: CGPoint(x: center.x - CGFloat(cos(tilt)) * maxR, y: center.y - CGFloat(sin(tilt)) * maxR))
            axis.addLine(to: CGPoint(x: center.x + CGFloat(cos(tilt)) * maxR, y: center.y + CGFloat(sin(tilt)) * maxR))
            OrbitDraw.luminousStroke(&ctx, path: axis, color: OrbitPalette.starlight.opacity(0.55 * a), lineWidth: 1.0, glowOpacity: 0.14)
        }
    }

    // 6. Standing sinusoidal wave interference lattice crystallizing
    private func drawWaveInterference(_ ctx: inout GraphicsContext, center: CGPoint, maxR: CGFloat, t: Double, seed: Int) {
        let harmonics = 3 + abs(seed) % 3
        let steps = 72
        for ring in 0..<3 {
            let baseR = maxR * CGFloat(0.38 + Double(ring) * 0.24)
            let amp = maxR * 0.10 * CGFloat(sin(t * .pi)) * CGFloat(1.0 - Double(ring) * 0.2)
            var wave = Path()
            for s in 0...steps {
                let theta = Double(s) * (2.0 * .pi / Double(steps))
                let modulation = sin(theta * Double(harmonics + ring) + t * 5.0 * (ring.isMultiple(of: 2) ? 1 : -1))
                let r = baseR + amp * CGFloat(modulation)
                let pt = CGPoint(x: center.x + CGFloat(cos(theta)) * r, y: center.y + CGFloat(sin(theta)) * r)
                if s == 0 { wave.move(to: pt) } else { wave.addLine(to: pt) }
            }
            wave.closeSubpath()
            OrbitDraw.luminousStroke(&ctx, path: wave, color: accent.opacity(0.45 + Double(2 - ring) * 0.22), lineWidth: 1.5, glowOpacity: 0.18)
        }
    }

    // 7. Controlled geometric fragmentation & precision reassembly
    private func drawFragmentation(_ ctx: inout GraphicsContext, center: CGPoint, maxR: CGFloat, t: Double, sides: Int) {
        let shardCount = max(6, sides * 2)
        let burst = sin(t * .pi)
        let r = maxR * 0.56
        for i in 0..<shardCount {
            let a0 = Double(i) * (2.0 * .pi / Double(shardCount))
            let a1 = Double(i + 1) * (2.0 * .pi / Double(shardCount))
            let mid = (a0 + a1) * 0.5
            let drift = CGFloat(burst * 34.0)
            let ox = CGFloat(cos(mid)) * drift
            let oy = CGFloat(sin(mid)) * drift

            var shard = Path()
            shard.move(to: CGPoint(x: center.x + ox, y: center.y + oy))
            shard.addLine(to: CGPoint(x: center.x + ox + CGFloat(cos(a0)) * r, y: center.y + oy + CGFloat(sin(a0)) * r))
            shard.addLine(to: CGPoint(x: center.x + ox + CGFloat(cos(a1)) * r, y: center.y + oy + CGFloat(sin(a1)) * r))
            shard.closeSubpath()

            ctx.fill(shard, with: .color(accent.opacity(0.08 + (1.0 - burst) * 0.14)))
            OrbitDraw.luminousStroke(&ctx, path: shard, color: accent.opacity(0.85), lineWidth: 1.2, glowOpacity: 0.15)
        }
    }
}
