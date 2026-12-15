import SwiftUI

struct PairingView: View {
    let engine: PuzzleEngine
    var onDismiss: (() -> Void)? = nil

    var body: some View {
        TimelineView(.animation) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            let state = engine.connectionState

            Canvas { context, size in
                let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                let maxRadius = hypot(size.width, size.height) * 0.62

                switch state {
                case .idle, .searching:
                    drawBreathingDot(context: &context, center: center, time: time, intensity: 1.0)
                case .peerDetected:
                    drawSonarArcs(
                        context: &context,
                        center: center,
                        maxRadius: maxRadius,
                        time: time,
                        speed: 0.42,
                        ringCount: 4,
                        opacityScale: 0.85
                    )
                    drawBreathingDot(context: &context, center: center, time: time * 1.5, intensity: 1.15)
                case .connecting, .connected:
                    drawSonarArcs(
                        context: &context,
                        center: center,
                        maxRadius: maxRadius,
                        time: time,
                        speed: 0.72,
                        ringCount: 5,
                        opacityScale: 1.0
                    )
                    drawBreathingDot(context: &context, center: center, time: time * 2.2, intensity: 1.35)
                }
            }
            .background(Color.black)
            .ignoresSafeArea()
            .contentShape(Rectangle())
            .onTapGesture {
                onDismiss?()
            }
        }
        .modifier(TwoFingerLongPressModifier(minimumPressDuration: 0.75) {
            onDismiss?()
        })
    }

    private func drawBreathingDot(
        context: inout GraphicsContext,
        center: CGPoint,
        time: TimeInterval,
        intensity: Double
    ) {
        let wave = 0.5 + 0.5 * sin(time * 2.1)
        let coreRadius = CGFloat(7.0 + wave * 5.0) * CGFloat(min(intensity, 1.3))
        let haloRadius = coreRadius * CGFloat(3.4 + wave * 1.2)

        let haloRect = CGRect(
            x: center.x - haloRadius,
            y: center.y - haloRadius,
            width: haloRadius * 2,
            height: haloRadius * 2
        )
        let haloGradient = Gradient(stops: [
            .init(color: Color.white.opacity(0.28 * intensity), location: 0.0),
            .init(color: Color.white.opacity(0.08 * intensity), location: 0.45),
            .init(color: Color.white.opacity(0.0), location: 1.0)
        ])
        context.fill(
            Path(ellipseIn: haloRect),
            with: .radialGradient(
                haloGradient,
                center: center,
                startRadius: 0,
                endRadius: haloRadius
            )
        )

        let coreRect = CGRect(
            x: center.x - coreRadius,
            y: center.y - coreRadius,
            width: coreRadius * 2,
            height: coreRadius * 2
        )
        context.fill(
            Path(ellipseIn: coreRect),
            with: .color(Color.white.opacity(min(1.0, 0.78 + wave * 0.22)))
        )
    }

    private func drawSonarArcs(
        context: inout GraphicsContext,
        center: CGPoint,
        maxRadius: CGFloat,
        time: TimeInterval,
        speed: Double,
        ringCount: Int,
        opacityScale: Double
    ) {
        for index in 0..<ringCount {
            let phaseOffset = Double(index) / Double(ringCount)
            let rawPhase = (time * speed + phaseOffset).truncatingRemainder(dividingBy: 1.0)
            let phase = rawPhase < 0 ? rawPhase + 1.0 : rawPhase

            let eased = 1.0 - pow(1.0 - phase, 2.2)
            let radius = CGFloat(14.0) + maxRadius * CGFloat(eased)

            let fadeIn = min(1.0, phase * 5.0)
            let fadeOut = pow(1.0 - phase, 1.4)
            let alpha = fadeIn * fadeOut * 0.72 * opacityScale
            guard alpha > 0.005 else { continue }

            let lineWidth = CGFloat(2.4 - phase * 1.4)

            let ringRect = CGRect(
                x: center.x - radius,
                y: center.y - radius,
                width: radius * 2,
                height: radius * 2
            )
            context.stroke(
                Path(ellipseIn: ringRect),
                with: .color(Color.white.opacity(alpha * 0.55)),
                style: StrokeStyle(lineWidth: max(0.8, lineWidth * 0.75))
            )

            let arcSpin = time * 0.35 * (index.isMultiple(of: 2) ? 1.0 : -1.0)
            for arcIndex in 0..<2 {
                let startAngle = Angle.radians(arcSpin + Double(arcIndex) * .pi - 0.55)
                let endAngle = Angle.radians(arcSpin + Double(arcIndex) * .pi + 0.55)
                var arcPath = Path()
                arcPath.addArc(
                    center: center,
                    radius: radius,
                    startAngle: startAngle,
                    endAngle: endAngle,
                    clockwise: false
                )
                context.stroke(
                    arcPath,
                    with: .color(Color.white.opacity(alpha)),
                    style: StrokeStyle(lineWidth: max(1.0, lineWidth), lineCap: .round)
                )
            }
        }
    }
}
