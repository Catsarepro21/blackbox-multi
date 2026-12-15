import SwiftUI

struct PairingView: View {
    let engine: PuzzleEngine
    var onDismiss: (() -> Void)? = nil

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let theme = SwissTheme(colorScheme: colorScheme)

        TimelineView(.animation) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            let state = engine.connectionState

            Canvas { context, size in
                let margin: CGFloat = 20
                let frameRect = CGRect(
                    x: margin,
                    y: margin + 24,
                    width: max(0, size.width - margin * 2),
                    height: max(0, size.height - margin * 2 - 48)
                )
                let center = CGPoint(x: frameRect.midX, y: frameRect.midY)
                let maxRadius = hypot(frameRect.width, frameRect.height) * 0.52

                // Drafting grid & outer 1pt border
                theme.drawDraftingGrid(context: &context, rect: frameRect, step: 24)
                context.stroke(Path(frameRect), with: .color(theme.cellBorder), style: StrokeStyle(lineWidth: 1.0))
                theme.drawRegistrationCrosshairs(context: &context, rect: frameRect, arm: 7)

                // Central calibration crosshair
                var crosshair = Path()
                let arm: CGFloat = 28
                crosshair.move(to: CGPoint(x: center.x - arm, y: center.y))
                crosshair.addLine(to: CGPoint(x: center.x + arm, y: center.y))
                crosshair.move(to: CGPoint(x: center.x, y: center.y - arm))
                crosshair.addLine(to: CGPoint(x: center.x, y: center.y + arm))
                context.stroke(crosshair, with: .color(theme.ink), style: StrokeStyle(lineWidth: 1.0))

                // Clip expanding registration arcs to the drafting sheet
                context.drawLayer { layer in
                    layer.clip(to: Path(frameRect))

                    let ringCount: Int
                    let speed: Double
                    switch state {
                    case .idle, .searching:
                        ringCount = 3
                        speed = 0.28
                    case .peerDetected:
                        ringCount = 4
                        speed = 0.45
                    case .connecting, .connected:
                        ringCount = 5
                        speed = 0.72
                    }

                    for index in 0..<ringCount {
                        let phaseOffset = Double(index) / Double(ringCount)
                        let raw = (time * speed + phaseOffset).truncatingRemainder(dividingBy: 1.0)
                        let phase = raw < 0 ? raw + 1.0 : raw
                        let radius = CGFloat(16.0) + maxRadius * CGFloat(phase)
                        let alpha = (1.0 - phase) * (state == .searching ? 0.55 : 0.85)

                        let ringRect = CGRect(
                            x: center.x - radius,
                            y: center.y - radius,
                            width: radius * 2,
                            height: radius * 2
                        )
                        layer.stroke(
                            Path(ellipseIn: ringRect),
                            with: .color(theme.ink.opacity(alpha * 0.45)),
                            style: StrokeStyle(lineWidth: 1.0)
                        )

                        // Opposing registration arcs
                        let spin = time * 0.3 * (index.isMultiple(of: 2) ? 1.0 : -1.0)
                        for side in 0..<2 {
                            var arc = Path()
                            arc.addArc(
                                center: center,
                                radius: radius,
                                startAngle: .radians(spin + Double(side) * .pi - 0.5),
                                endAngle: .radians(spin + Double(side) * .pi + 0.5),
                                clockwise: false
                            )
                            let arcColor = (state == .connected || state == .connecting)
                                ? SwissTheme.cobalt.opacity(alpha)
                                : theme.ink.opacity(alpha)
                            layer.stroke(arc, with: .color(arcColor), style: StrokeStyle(lineWidth: 1.8, lineCap: .butt))
                        }
                    }
                }

                // Solid center calibration square (sharp 0pt corners)
                let dotSize: CGFloat = state == .connected ? 10 : 7
                let dotRect = CGRect(
                    x: center.x - dotSize * 0.5,
                    y: center.y - dotSize * 0.5,
                    width: dotSize,
                    height: dotSize
                )
                context.fill(
                    Path(dotRect),
                    with: .color(state == .connected ? SwissTheme.cobalt : theme.ink)
                )
            }
            .background(theme.background)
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
}
