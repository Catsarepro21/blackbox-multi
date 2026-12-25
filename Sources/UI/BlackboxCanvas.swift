import SwiftUI

/// Purpose-built minimalist OLED Canvas renderers for all 9 multi-light BlackboxPuzzle levels.
struct BlackboxCanvas: View {
    let engine: PuzzleEngine
    let puzzle: BlackboxPuzzle
    let tint: Color

    @Environment(\.accessibilityReduceMotion) private var reduced

    private var mask: Int { engine.sessionState.counter }
    private var livePhase: Double { engine.sessionState.phase }
    private var local: TelemetryPacket { engine.visualLocal }
    private var partner: TelemetryPacket { engine.remoteTelemetry }
    private var isHost: Bool { engine.localRole == .alpha }

    var body: some View {
        TimelineView(.animation(paused: reduced)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                let radius = min(size.width, size.height) * 0.34
                switch puzzle {
                case .plumbTriad:
                    drawPlumbTriad(&context, center: center, r: radius, t: t)
                case .fourWinds:
                    drawFourWinds(&context, center: center, r: radius, t: t)
                case .threeVoices:
                    drawThreeVoices(&context, size: size, center: center, r: radius)
                case .solstice:
                    drawSolstice(&context, center: center, r: radius)
                case .hushAndRoar:
                    drawHushAndRoar(&context, center: center, r: radius, t: t)
                case .thermalLift:
                    drawThermalLift(&context, center: center, r: radius, t: t)
                case .passTheLight:
                    drawPassTheLight(&context, size: size, center: center, t: t)
                case .oppositeWorlds:
                    drawOppositeWorlds(&context, size: size, center: center)
                case .ghostFlip:
                    drawGhostFlip(&context, center: center, r: radius, t: t)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(puzzle.levelTitle)
        .accessibilityValue("\(engine.sessionState.stage) of \(puzzle.stageCount) lights lit")
    }

    private func isLit(_ bit: Int) -> Bool {
        (mask & (1 << bit)) != 0
    }

    private func drawGlowOrb(_ ctx: inout GraphicsContext, at pt: CGPoint, radius: CGFloat, color: Color, lit: Bool) {
        if lit {
            ctx.drawLayer { layer in
                layer.blendMode = .plusLighter
                layer.addFilter(.blur(radius: 10))
                let halo = Path(ellipseIn: CGRect(x: pt.x - radius * 1.9, y: pt.y - radius * 1.9,
                                                  width: radius * 3.8, height: radius * 3.8))
                layer.fill(halo, with: .color(color.opacity(0.65)))
            }
            ctx.fill(Path(ellipseIn: CGRect(x: pt.x - radius, y: pt.y - radius, width: radius * 2, height: radius * 2)),
                     with: .color(Color(red: 1.0, green: 0.90, blue: 0.56)))
        } else {
            ctx.stroke(Path(ellipseIn: CGRect(x: pt.x - radius, y: pt.y - radius, width: radius * 2, height: radius * 2)),
                       with: .color(color.opacity(0.45)), lineWidth: 1.6)
        }
    }

    // 1. Plumb Triad (3 orientations: flat, sideways, inverted)
    private func drawPlumbTriad(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat, t: Double) {
        let angles: [Double] = [-Double.pi / 2, Double.pi / 6, 5 * Double.pi / 6]
        var tri = Path()
        for (i, a) in angles.enumerated() {
            let pt = CGPoint(x: center.x + CGFloat(cos(a)) * r, y: center.y + CGFloat(sin(a)) * r)
            if i == 0 { tri.move(to: pt) } else { tri.addLine(to: pt) }
        }
        tri.closeSubpath()
        ctx.stroke(tri, with: .color(tint.opacity(0.24)), lineWidth: 1.2)

        // Floating gravity plumb bob
        let bobX = center.x + CGFloat(min(1, max(-1, local.roll / 1.4))) * r * 0.65
        let bobY = center.y + CGFloat(min(1, max(-1, local.pitch / 1.4))) * r * 0.65
        var plumbLine = Path()
        plumbLine.move(to: center)
        plumbLine.addLine(to: CGPoint(x: bobX, y: bobY))
        ctx.stroke(plumbLine, with: .color(OrbitPalette.starlight.opacity(0.32)), lineWidth: 1.0)
        drawGlowOrb(&ctx, at: CGPoint(x: bobX, y: bobY), radius: 7, color: tint, lit: livePhase > 0.15)

        for (i, a) in angles.enumerated() {
            let pt = CGPoint(x: center.x + CGFloat(cos(a)) * r, y: center.y + CGFloat(sin(a)) * r)
            let pulse = isLit(i) ? 1.0 : (0.92 + 0.08 * sin(t * 2.5 + Double(i)))
            drawGlowOrb(&ctx, at: pt, radius: CGFloat(13 * pulse), color: tint, lit: isLit(i))
        }
    }

    // 2. Four Winds (4 cardinal compass diamonds)
    private func drawFourWinds(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat, t: Double) {
        let ring = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
        ctx.stroke(ring, with: .color(tint.opacity(0.22)), style: StrokeStyle(lineWidth: 1.2, dash: [3, 6]))

        let cardinals: [Double] = [0, Double.pi * 0.5, Double.pi, Double.pi * 1.5]
        for (i, a) in cardinals.enumerated() {
            let pt = CGPoint(x: center.x + CGFloat(sin(a)) * r, y: center.y - CGFloat(cos(a)) * r)
            drawGlowOrb(&ctx, at: pt, radius: 11, color: tint, lit: isLit(i))
        }

        // Live compass needle
        let yaw = local.yaw
        let tip = CGPoint(x: center.x + CGFloat(sin(yaw)) * (r * 0.78),
                          y: center.y - CGFloat(cos(yaw)) * (r * 0.78))
        let tail = CGPoint(x: center.x - CGFloat(sin(yaw)) * (r * 0.25),
                           y: center.y + CGFloat(cos(yaw)) * (r * 0.25))
        var needle = Path()
        needle.move(to: tail)
        needle.addLine(to: tip)
        ctx.stroke(needle, with: .color(OrbitPalette.starlight.opacity(0.88)), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
        drawGlowOrb(&ctx, at: tip, radius: 4.5, color: tint, lit: true)
    }

    // 3. Three Voices (mute, max, middle volume)
    private func drawThreeVoices(_ ctx: inout GraphicsContext, size: CGSize, center: CGPoint, r: CGFloat) {
        let v = CGFloat(min(1, max(0, local.outputVolume)))
        let targets: [CGFloat] = [0.04, 0.96, 0.50]
        let spacing: CGFloat = 54
        let railHeight = r * 1.75
        let topY = center.y - railHeight * 0.5

        for (i, target) in targets.enumerated() {
            let x = center.x + CGFloat(i - 1) * spacing
            let rail = Path(roundedRect: CGRect(x: x - 3, y: topY, width: 6, height: railHeight), cornerRadius: 3)
            ctx.fill(rail, with: .color(Color.white.opacity(0.10)))

            let fillH = max(8, railHeight * v)
            let bar = Path(roundedRect: CGRect(x: x - 3, y: topY + railHeight - fillH, width: 6, height: fillH), cornerRadius: 3)
            ctx.fill(bar, with: .color(tint.opacity(isLit(i) ? 0.92 : 0.48)))

            let ty = topY + railHeight * (1.0 - target)
            drawGlowOrb(&ctx, at: CGPoint(x: x, y: ty), radius: 10, color: tint, lit: isLit(i))
        }
    }

    // 4. Solstice (dark, bright, twilight screen brightness)
    private func drawSolstice(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat) {
        let b = CGFloat(min(1, max(0, local.screenBrightness)))
        let radii: [CGFloat] = [r * 0.35, r * 0.95, r * 0.65]
        for (i, rr) in radii.enumerated() {
            let circle = Path(ellipseIn: CGRect(x: center.x - rr, y: center.y - rr, width: rr * 2, height: rr * 2))
            ctx.stroke(circle, with: .color(isLit(i) ? Color(red: 1.0, green: 0.88, blue: 0.45) : tint.opacity(0.30)),
                       lineWidth: isLit(i) ? 3.0 : 1.4)
        }
        let liveR = r * (0.20 + 0.82 * b)
        let liveCircle = Path(ellipseIn: CGRect(x: center.x - liveR, y: center.y - liveR, width: liveR * 2, height: liveR * 2))
        ctx.stroke(liveCircle, with: .color(OrbitPalette.starlight.opacity(0.85)), lineWidth: 2.0)
    }

    // 5. Hush & Roar (whisper, roar, silence)
    private func drawHushAndRoar(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat, t: Double) {
        let norm = CGFloat(min(1.0, max(0.0, (Double(local.micDecibels) + 60.0) / 55.0)))
        let waveR = r * (0.25 + 0.78 * norm)
        let wave = Path(ellipseIn: CGRect(x: center.x - waveR, y: center.y - waveR, width: waveR * 2, height: waveR * 2))
        ctx.stroke(wave, with: .color(tint.opacity(0.65)), lineWidth: 2.2)

        let offsets: [CGFloat] = [-r * 0.75, 0, r * 0.75]
        for (i, dx) in offsets.enumerated() {
            let yWave = CGFloat(sin(t * 2.2 + Double(i) * 1.4)) * (isLit(i) ? 2 : 5)
            drawGlowOrb(&ctx, at: CGPoint(x: center.x + dx, y: center.y + yWave), radius: 13, color: tint, lit: isLit(i))
        }
    }

    // 6. Thermal Lift (stillness, shake, skyward pitch)
    private func drawThermalLift(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat, t: Double) {
        let accel = CGFloat(min(1.5, local.userAccelerationMagnitude))
        let pitchLift = CGFloat(min(1.0, max(-1.0, local.pitch / 1.3)))
        let layers: [CGFloat] = [r * 0.7, 0, -r * 0.7]

        for (i, dy) in layers.enumerated() {
            let y = center.y + dy
            var line = Path()
            line.move(to: CGPoint(x: center.x - r * 0.7, y: y))
            line.addLine(to: CGPoint(x: center.x + r * 0.7, y: y))
            ctx.stroke(line, with: .color(tint.opacity(isLit(i) ? 0.75 : 0.22)), lineWidth: isLit(i) ? 2.4 : 1.2)
            drawGlowOrb(&ctx, at: CGPoint(x: center.x, y: y), radius: 11, color: tint, lit: isLit(i))
        }

        // Live thermal orb
        let jitter = CGFloat(sin(t * 28.0)) * accel * 14.0
        let orbPt = CGPoint(x: center.x + jitter, y: center.y - pitchLift * r * 0.75)
        drawGlowOrb(&ctx, at: orbPt, radius: 7, color: OrbitPalette.starlight, lit: true)
    }

    // 7. Co-Op: Pass the Light
    private func drawPassTheLight(_ ctx: inout GraphicsContext, size: CGSize, center: CGPoint, t: Double) {
        let fluidA = engine.sessionState.flagA ? engine.sessionState.markerA : 1.0
        let myFluid = CGFloat(isHost ? fluidA : (1.0 - fluidA))
        let poolHeight = size.height * 0.72 * myFluid
        let poolRect = CGRect(x: 24, y: size.height - poolHeight - 64, width: size.width - 48, height: max(4, poolHeight))

        ctx.drawLayer { layer in
            layer.blendMode = .plusLighter
            layer.addFilter(.blur(radius: 16))
            layer.fill(Path(roundedRect: poolRect, cornerRadius: 28), with: .color(tint.opacity(0.42)))
        }
        ctx.fill(Path(roundedRect: poolRect, cornerRadius: 24), with: .color(tint.opacity(0.24)))
        ctx.stroke(Path(roundedRect: poolRect, cornerRadius: 24), with: .color(tint.opacity(0.75)), lineWidth: 1.4)

        // Glowing bezel meniscus on tilted edge
        if abs(local.roll) > 0.30 {
            let x: CGFloat = local.roll > 0 ? size.width - 6 : 6
            var edge = Path()
            edge.move(to: CGPoint(x: x, y: size.height * 0.22))
            edge.addLine(to: CGPoint(x: x, y: size.height * 0.78))
            let pulse = 0.55 + 0.45 * sin(t * 8.0)
            ctx.stroke(edge, with: .color(Color(red: 0.48, green: 0.89, blue: 1.0).opacity(pulse)), lineWidth: 3.0)
        }
    }

    // 8. Co-Op: Opposite Worlds (partner's volume moves your bar!)
    private func drawOppositeWorlds(_ ctx: inout GraphicsContext, size: CGSize, center: CGPoint) {
        let round = min(2, mask.nonzeroBitCount)
        let inverted = (round == 2)
        let partnerVol = Double(partner.outputVolume)
        let display = CGFloat(inverted ? (1.0 - partnerVol) : partnerVol)

        let targetsA: [CGFloat] = [0.25, 0.81, 0.56]
        let targetsB: [CGFloat] = [0.75, 0.31, 0.19]
        let target = isHost ? targetsA[round] : targetsB[round]

        let railH = size.height * 0.58
        let topY = center.y - railH * 0.5
        let rail = Path(roundedRect: CGRect(x: center.x - 2, y: topY, width: 4, height: railH), cornerRadius: 2)
        ctx.fill(rail, with: .color(Color.white.opacity(0.14)))

        // Target prism capsule
        let ty = topY + railH * (1.0 - target)
        let capsule = Path(roundedRect: CGRect(x: center.x - 42, y: ty - 11, width: 84, height: 22), cornerRadius: 11)
        ctx.stroke(capsule, with: .color(inverted ? OrbitPalette.solarAmber : Color(red: 0.65, green: 1.0, blue: 0.72)), lineWidth: 1.8)

        // Partner-colored luminous bar
        let barColor = isHost ? Color(red: 0.36, green: 0.88, blue: 0.90) : Color(red: 1.0, green: 0.42, blue: 0.62)
        let by = topY + railH * (1.0 - display)
        let bar = Path(roundedRect: CGRect(x: center.x - 28, y: by - 2.5, width: 56, height: 5), cornerRadius: 2.5)
        ctx.fill(bar, with: .color(barColor))
    }

    // 9. Co-Op: Ghost Flip (knock -> blind face-down -> sync reveal)
    private func drawGhostFlip(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat, t: Double) {
        let faceDown = local.gravityZ >= 0.70
        if faceDown {
            let dot = Path(ellipseIn: CGRect(x: center.x - 8, y: center.y - 8, width: 16, height: 16))
            ctx.fill(dot, with: .color(tint.opacity(0.45 + 0.35 * sin(t * 4.0))))
            return
        }

        // Local white arc + partner gold arc
        var localArc = Path()
        localArc.addArc(center: center, radius: r * 0.72, startAngle: .degrees(-150), endAngle: .degrees(30), clockwise: false)
        ctx.stroke(localArc, with: .color(OrbitPalette.starlight.opacity(0.85)), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))

        var partnerArc = Path()
        partnerArc.addArc(center: center, radius: r * 0.72, startAngle: .degrees(30), endAngle: .degrees(210), clockwise: false)
        ctx.stroke(partnerArc, with: .color(Color(red: 1.0, green: 0.82, blue: 0.40).opacity(0.85)), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))

        // Knock ripple when local or partner feels acceleration
        let knock = max(local.userAccelerationMagnitude, partner.userAccelerationMagnitude)
        if knock > 0.18 {
            let rr = r * (0.4 + CGFloat(min(1.0, knock)) * 0.55)
            ctx.stroke(Path(ellipseIn: CGRect(x: center.x - rr, y: center.y - rr, width: rr * 2, height: rr * 2)),
                       with: .color(tint.opacity(0.55)), lineWidth: 1.6)
        }
    }
}

// MARK: - Multi-Light HUD & Edge Bloom Overlay

/// OLED glowing pip bar shown on multi-light puzzles (`totalLights > 1`).
struct MultiLightHUD: View {
    let totalLights: Int
    let litMask: UInt64
    let activeProgress: Double
    let tint: Color
    let reduced: Bool

    var body: some View {
        if totalLights > 1 {
            HStack(spacing: 11) {
                ForEach(0..<totalLights, id: \.self) { i in
                    let isLit = (litMask & (UInt64(1) << UInt64(i))) != 0
                    ZStack {
                        if isLit {
                            Circle()
                                .fill(Color(red: 1.0, green: 0.82, blue: 0.30).opacity(0.35))
                                .frame(width: 20, height: 20)
                                .blur(radius: reduced ? 0 : 4)
                            Circle()
                                .fill(Color(red: 1.0, green: 0.86, blue: 0.42))
                                .frame(width: 9, height: 9)
                        } else {
                            Circle()
                                .stroke(OrbitPalette.starlight.opacity(0.28), lineWidth: 1.2)
                                .frame(width: 9, height: 9)
                            if activeProgress > 0.08 {
                                Circle()
                                    .trim(from: 0, to: CGFloat(min(1, activeProgress)))
                                    .stroke(tint.opacity(0.82), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                                    .rotationEffect(.degrees(-90))
                                    .frame(width: 11, height: 11)
                            }
                        }
                    }
                    .scaleEffect(isLit ? 1.08 : 1.0)
                    .animation(reduced ? nil : .spring(response: 0.24, dampingFraction: 0.52), value: isLit)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(Color.black.opacity(0.50), in: Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.10), lineWidth: 0.75))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\((litMask & ((UInt64(1) << UInt64(totalLights)) - 1)).nonzeroBitCount) of \(totalLights) lights lit")
        }
    }
}

/// Subtle OLED screen-edge additive bloom pulse whenever a partial light locks in.
struct EdgeBloomOverlay: View {
    let tint: Color
    let pulseID: Int
    let reduced: Bool

    @State private var opacity: Double = 0

    var body: some View {
        RoundedRectangle(cornerRadius: 42, style: .continuous)
            .strokeBorder(tint.opacity(opacity), lineWidth: 6)
            .blur(radius: reduced ? 0 : 12)
            .blendMode(.plusLighter)
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onChange(of: pulseID) { _, newValue in
                guard newValue > 0 else { return }
                Task { @MainActor in
                    if reduced {
                        opacity = 0.25
                        try? await Task.sleep(for: .milliseconds(250))
                        opacity = 0
                    } else {
                        withAnimation(.easeOut(duration: 0.14)) { opacity = 0.52 }
                        try? await Task.sleep(for: .milliseconds(160))
                        withAnimation(.easeOut(duration: 0.45)) { opacity = 0 }
                    }
                }
            }
    }
}

/// Expanding hairline ripple ring for playful "no touching" recoil on sensor-only puzzles.
struct TapRecoilRippleView: View {
    let ripple: RecoilRipple
    let tint: Color

    @State private var expanded = false

    var body: some View {
        Circle()
            .stroke(tint.opacity(expanded ? 0.0 : 0.65), lineWidth: expanded ? 0.6 : 1.8)
            .frame(width: expanded ? 84 : 14, height: expanded ? 84 : 14)
            .position(ripple.origin)
            .allowsHitTesting(false)
            .onAppear {
                withAnimation(.easeOut(duration: 0.44)) {
                    expanded = true
                }
            }
    }
}
