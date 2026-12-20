import SwiftUI

/// First-30-seconds wordless physical discovery experience.
/// Teaches Orbit's visual language through tilt and luminous orbital alignment on true OLED black,
/// preserving touch-and-hold and accessibility skip fallbacks.
struct OnboardingView: View {
    let engine: PuzzleEngine
    var previewProgress: Double? = nil

    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var scenePhase

    @State private var calibrationProgress: Double = 0.0
    @State private var isPressingFallback = false
    @State private var fallbackElapsed: TimeInterval = 0.0
    @State private var tiltElapsed: TimeInterval = 0.0
    @State private var didComplete = false

    private let tiltHoldDuration: TimeInterval = 1.1
    private let fallbackHoldDuration: TimeInterval = 2.4
    private let flatThresholdRadians: Double = 0.15

    var body: some View {
        let effectiveProgress = previewProgress ?? calibrationProgress

        TimelineView(.animation(
            minimumInterval: OrbitPerformance.frameInterval(reduceMotion: reduced, active: scenePhase == .active),
            paused: OrbitPerformance.shouldPause(scenePhase: scenePhase, reduceMotion: reduced) && previewProgress == nil
        )) { timeline in
            let time = reduced ? 0.0 : timeline.date.timeIntervalSinceReferenceDate
            let pitch = engine.localTelemetry.pitch
            let roll = engine.localTelemetry.roll

            ZStack {
                OrbitStarfield(
                    parallaxOffset: CGSize(width: CGFloat(-roll * 44), height: CGFloat(-pitch * 44)),
                    tint: OrbitPalette.celestialCyan
                )
                .ignoresSafeArea()

                Canvas { context, size in
                    let center = CGPoint(x: size.width * 0.5, y: size.height * 0.48)
                    let minDim = min(size.width, size.height)
                    let outerRadius = minDim * 0.36
                    let coreRadius = minDim * 0.105
                    let accent = OrbitPalette.celestialCyan
                    let warm = OrbitPalette.solarAmber

                    // Ambient central nebula bloom growing with alignment progress
                    OrbitDraw.radialBloom(
                        &context,
                        center: center,
                        radius: outerRadius * CGFloat(0.75 + effectiveProgress * 0.45),
                        color: effectiveProgress > 0.35 ? warm : accent,
                        intensity: 0.10 + effectiveProgress * 0.18
                    )

                    // Outer astrolabe reference rings
                    OrbitDraw.astrolabeRing(
                        &context,
                        center: center,
                        radius: outerRadius,
                        color: OrbitPalette.starlight.opacity(0.11 + effectiveProgress * 0.14),
                        ticks: 24,
                        tickLength: 4.5,
                        lineWidth: 0.85
                    )

                    // Inclined golden-ratio ellipses breathing gently and locking upright as progress rises
                    let tiltDelta = (1.0 - effectiveProgress) * 0.38
                    for sign in [-1.0, 1.0] {
                        var layer = context
                        layer.translateBy(x: center.x, y: center.y)
                        layer.rotate(by: .radians(sign * (0.46 + tiltDelta) + (reduced ? 0 : sin(time * 0.4) * 0.04)))
                        let rx = outerRadius * 0.84
                        let ry = outerRadius * CGFloat(0.32 + effectiveProgress * 0.22)
                        let rect = CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2)
                        OrbitDraw.luminousStroke(
                            &layer,
                            path: Path(ellipseIn: rect),
                            color: (sign < 0 ? accent : warm).opacity(0.24 + effectiveProgress * 0.52),
                            lineWidth: 1.2,
                            glowWidth: 5.5,
                            glowOpacity: 0.14 + effectiveProgress * 0.12
                        )
                    }

                    // Target central cradle ring
                    let cradleRect = CGRect(x: center.x - coreRadius, y: center.y - coreRadius, width: coreRadius * 2, height: coreRadius * 2)
                    OrbitDraw.luminousStroke(
                        &context,
                        path: Path(ellipseIn: cradleRect),
                        color: OrbitPalette.starlight.opacity(0.35 + effectiveProgress * 0.55),
                        lineWidth: 1.4,
                        glowOpacity: 0.16
                    )

                    // Floating satellite orb driven by live tilt (or subtle inviting drift when flat on simulator)
                    let maxTravel = outerRadius * 0.82
                    let hasMotion = (abs(pitch) > 0.002 || abs(roll) > 0.002)
                    let rawX = hasMotion ? max(-1.0, min(1.0, roll / 0.82)) : sin(time * 0.85) * 0.42
                    let rawY = hasMotion ? max(-1.0, min(1.0, pitch / 0.82)) : cos(time * 0.65) * 0.36
                    let pull = 1.0 - effectiveProgress
                    let orbCenter = CGPoint(
                        x: center.x + CGFloat(rawX) * maxTravel * CGFloat(pull),
                        y: center.y + CGFloat(rawY) * maxTravel * CGFloat(pull)
                    )

                    // Subtle gravitational tether line between floating orb and target center
                    if pull > 0.04 {
                        var tether = Path()
                        tether.move(to: center)
                        tether.addLine(to: orbCenter)
                        context.stroke(
                            tether,
                            with: .color(accent.opacity(0.25 + effectiveProgress * 0.45)),
                            style: StrokeStyle(lineWidth: 1.0, dash: [3, 5])
                        )
                    }

                    // Floating luminous celestial orb
                    let orbColor = effectiveProgress > 0.25 ? warm : accent
                    OrbitDraw.celestialBody(
                        &context,
                        center: orbCenter,
                        radius: CGFloat(13.0 + effectiveProgress * 5.0),
                        color: orbColor,
                        coreFraction: 0.52,
                        bloomScale: 2.9,
                        bloomIntensity: 0.34
                    )

                    // Integrated harmonic progress arc around cradle
                    OrbitDraw.harmonicProgressArc(
                        &context,
                        center: center,
                        radius: coreRadius + 14,
                        progress: effectiveProgress,
                        color: warm,
                        lineWidth: 2.4
                    )

                    // Emerging miniature constellation nodes around perimeter as alignment completes
                    if effectiveProgress > 0.15 {
                        let reveal = OrbitDraw.clamp01((effectiveProgress - 0.15) / 0.85)
                        for i in 0..<6 {
                            let a = Double(i) * (.pi / 3.0) - .pi * 0.5
                            let dist = outerRadius * CGFloat(0.68 + reveal * 0.22)
                            let pt = CGPoint(x: center.x + CGFloat(cos(a)) * dist, y: center.y + CGFloat(sin(a)) * dist)
                            OrbitDraw.celestialBody(
                                &context,
                                center: pt,
                                radius: CGFloat(2.0 + reveal * 2.4),
                                color: OrbitPalette.ordered[i % OrbitPalette.ordered.count].opacity(reveal),
                                bloomScale: 2.0,
                                bloomIntensity: 0.22 * reveal
                            )
                        }
                    }
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in isPressingFallback = true }
                    .onEnded { _ in isPressingFallback = false }
            )
        }
        .overlay(alignment: .bottom) {
            // Subtle, discoverable accessibility fallback to enter Orbit directly
            Button {
                didComplete = true
                engine.completeOnboarding()
            } label: {
                Image(systemName: "arrow.right")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(OrbitPalette.starlight.opacity(0.65))
                    .frame(width: 48, height: 48)
                    .background(OrbitPalette.obsidian.opacity(0.85), in: Circle())
                    .overlay(Circle().stroke(OrbitPalette.starlight.opacity(0.16), lineWidth: 0.9))
            }
            .accessibilityLabel("Enter Orbit constellation")
            .padding(.bottom, 28)
        }
        .onAppear {
            guard previewProgress == nil else { return }
            engine.beginOnboardingMotion()
        }
        .onDisappear {
            guard previewProgress == nil else { return }
            engine.endOnboardingMotion()
        }
        .task {
            guard previewProgress == nil else { return }
            let dt: TimeInterval = 1.0 / 30.0
            while !Task.isCancelled && !didComplete {
                try? await Task.sleep(nanoseconds: 33_333_333)
                guard !Task.isCancelled, !didComplete else { break }

                let pitch = engine.localTelemetry.pitch
                let roll = engine.localTelemetry.roll
                let isFlat = abs(pitch) <= flatThresholdRadians && abs(roll) <= flatThresholdRadians
                let hasRealTiltSignal = (pitch != 0.0 || roll != 0.0)

                if hasRealTiltSignal && isFlat {
                    tiltElapsed = min(tiltHoldDuration, tiltElapsed + dt)
                } else {
                    tiltElapsed = max(0.0, tiltElapsed - dt * 1.4)
                }

                if isPressingFallback {
                    fallbackElapsed = min(fallbackHoldDuration, fallbackElapsed + dt)
                } else {
                    fallbackElapsed = max(0.0, fallbackElapsed - dt * 2.0)
                }

                let nextProgress = max(
                    tiltElapsed / tiltHoldDuration,
                    fallbackElapsed / fallbackHoldDuration
                )
                calibrationProgress = OrbitDraw.clamp01(nextProgress)
                engine.updateOnboardingHaptic(calibrationProgress)

                if calibrationProgress >= 1.0 {
                    didComplete = true
                    engine.completeOnboarding()
                }
            }
        }
    }
}
