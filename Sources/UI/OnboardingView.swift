import SwiftUI

/// Silent first-launch tilt calibration screen in the Swiss Drafting Grid aesthetic.
/// Tilting the phone flat to center the floating ink ring for 1.0s (or holding the screen
/// for 3.0s as a Simulator fallback) snaps with a haptic click and enters GridView.
struct OnboardingView: View {
    let engine: PuzzleEngine

    @Environment(\.colorScheme) private var colorScheme
    @State private var calibrationProgress: Double = 0.0
    @State private var isPressingFallback = false
    @State private var fallbackElapsed: TimeInterval = 0.0
    @State private var tiltElapsed: TimeInterval = 0.0
    @State private var didComplete = false

    private let tiltHoldDuration: TimeInterval = 1.0
    private let fallbackHoldDuration: TimeInterval = 3.0
    private let flatThresholdRadians: Double = 0.14

    var body: some View {
        let theme = SwissTheme(colorScheme: colorScheme)

        TimelineView(.animation) { _ in
            let pitch = engine.localTelemetry.pitch
            let roll = engine.localTelemetry.roll
            let progress = calibrationProgress

            Canvas { context, size in
                let margin: CGFloat = 20
                let frameRect = CGRect(
                    x: margin,
                    y: margin + 24,
                    width: max(0, size.width - margin * 2),
                    height: max(0, size.height - margin * 2 - 48)
                )
                let center = CGPoint(x: frameRect.midX, y: frameRect.midY)

                // Drafting background grid and outer 1pt border
                theme.drawDraftingGrid(context: &context, rect: frameRect, step: 24)
                context.stroke(Path(frameRect), with: .color(theme.cellBorder), style: StrokeStyle(lineWidth: 1.0))
                theme.drawRegistrationCrosshairs(context: &context, rect: frameRect, arm: 7)

                // Stationary center target crosshair & calibration ticks
                let targetRadius: CGFloat = 34
                let axisLength = min(frameRect.width, frameRect.height) * 0.38
                var axes = Path()
                axes.move(to: CGPoint(x: center.x - axisLength, y: center.y))
                axes.addLine(to: CGPoint(x: center.x + axisLength, y: center.y))
                axes.move(to: CGPoint(x: center.x, y: center.y - axisLength))
                axes.addLine(to: CGPoint(x: center.x, y: center.y + axisLength))
                context.stroke(axes, with: .color(theme.hairline), style: StrokeStyle(lineWidth: 1.0))

                // Tick marks along horizontal & vertical axes
                var ticks = Path()
                let tickSpacing: CGFloat = 24
                for step in 1...4 {
                    let offset = CGFloat(step) * tickSpacing
                    let tickHalf: CGFloat = step == 2 ? 6 : 3.5
                    ticks.move(to: CGPoint(x: center.x + offset, y: center.y - tickHalf))
                    ticks.addLine(to: CGPoint(x: center.x + offset, y: center.y + tickHalf))
                    ticks.move(to: CGPoint(x: center.x - offset, y: center.y - tickHalf))
                    ticks.addLine(to: CGPoint(x: center.x - offset, y: center.y + tickHalf))
                    ticks.move(to: CGPoint(x: center.x - tickHalf, y: center.y + offset))
                    ticks.addLine(to: CGPoint(x: center.x + tickHalf, y: center.y + offset))
                    ticks.move(to: CGPoint(x: center.x - tickHalf, y: center.y - offset))
                    ticks.addLine(to: CGPoint(x: center.x + tickHalf, y: center.y - offset))
                }
                context.stroke(ticks, with: .color(theme.mutedInk), style: StrokeStyle(lineWidth: 1.0))

                // Center target square frame (sharp 0pt corners)
                let targetSquare = CGRect(
                    x: center.x - targetRadius,
                    y: center.y - targetRadius,
                    width: targetRadius * 2,
                    height: targetRadius * 2
                )
                context.stroke(
                    Path(targetSquare),
                    with: .color(theme.ink),
                    style: StrokeStyle(lineWidth: 1.0)
                )

                // Small solid vermilion corner index square
                let indexSize: CGFloat = 6
                let indexRect = CGRect(
                    x: frameRect.minX + 10,
                    y: frameRect.minY + 10,
                    width: indexSize,
                    height: indexSize
                )
                context.fill(Path(indexRect), with: .color(SwissTheme.vermilion))

                // Floating ink ring driven by live pitch & roll
                let maxTravel = min(frameRect.width, frameRect.height) * 0.34
                let normX = max(-1.0, min(1.0, roll / 0.85))
                let normY = max(-1.0, min(1.0, pitch / 0.85))
                let ringCenter = CGPoint(
                    x: center.x + CGFloat(normX) * maxTravel * CGFloat(1.0 - progress * 0.65),
                    y: center.y + CGFloat(normY) * maxTravel * CGFloat(1.0 - progress * 0.65)
                )
                let ringRadius: CGFloat = 24
                let ringRect = CGRect(
                    x: ringCenter.x - ringRadius,
                    y: ringCenter.y - ringRadius,
                    width: ringRadius * 2,
                    height: ringRadius * 2
                )
                context.stroke(
                    Path(ellipseIn: ringRect),
                    with: .color(progress > 0.05 ? SwissTheme.vermilion : theme.ink),
                    style: StrokeStyle(lineWidth: 2.0)
                )

                // Crisp center pip inside floating ring
                let pipRect = CGRect(x: ringCenter.x - 2.5, y: ringCenter.y - 2.5, width: 5, height: 5)
                context.fill(Path(pipRect), with: .color(progress > 0.05 ? SwissTheme.vermilion : theme.ink))

                // Calibration progress arc around center target
                if progress > 0.01 {
                    var progressArc = Path()
                    progressArc.addArc(
                        center: center,
                        radius: targetRadius + 10,
                        startAngle: .radians(-.pi * 0.5),
                        endAngle: .radians(-.pi * 0.5 + progress * 2.0 * .pi),
                        clockwise: false
                    )
                    context.stroke(
                        progressArc,
                        with: .color(SwissTheme.vermilion),
                        style: StrokeStyle(lineWidth: 3.0, lineCap: .butt)
                    )
                }
            }
            .background(theme.background)
            .ignoresSafeArea()
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        isPressingFallback = true
                    }
                    .onEnded { _ in
                        isPressingFallback = false
                    }
            )
        }
        .overlay(alignment: .bottom) {
            VStack(spacing: 6) {
                Text("Lay your phone flat").font(.headline)
                Text("Or hold the screen for three seconds.").font(.subheadline)
            }
            .multilineTextAlignment(.center)
            .padding().background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
            .padding(.bottom, 28).allowsHitTesting(false)
        }
        .onAppear {
            engine.beginOnboardingMotion()
        }
        .onDisappear {
            engine.endOnboardingMotion()
        }
        .task {
            let dt: TimeInterval = 1.0 / 30.0
            while !Task.isCancelled && !didComplete {
                try? await Task.sleep(nanoseconds: 33_333_333)
                guard !Task.isCancelled, !didComplete else { break }

                let pitch = engine.localTelemetry.pitch
                let roll = engine.localTelemetry.roll
                let isFlat = abs(pitch) <= flatThresholdRadians && abs(roll) <= flatThresholdRadians

                // Only count real motion flatness when non-zero motion or on physical hardware;
                // on Simulator (pitch == 0 && roll == 0 continuously), require tilt OR 3s hold.
                let hasRealTiltSignal = (pitch != 0.0 || roll != 0.0)
                if hasRealTiltSignal && isFlat {
                    tiltElapsed = min(tiltHoldDuration, tiltElapsed + dt)
                } else {
                    tiltElapsed = max(0.0, tiltElapsed - dt * 1.5)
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
                calibrationProgress = min(1.0, max(0.0, nextProgress))
                engine.updateOnboardingHaptic(calibrationProgress)

                if calibrationProgress >= 1.0 {
                    didComplete = true
                    engine.completeOnboarding()
                }
            }
        }
    }
}
