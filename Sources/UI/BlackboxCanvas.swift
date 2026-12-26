import SwiftUI

/// Purpose-built minimalist OLED Canvas renderers for all 30 multi-light BlackboxPuzzle levels.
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
                case .levelSpirit:
                    drawLevelSpirit(&context, center: center, r: radius)
                case .pendulumArc:
                    drawPendulumArc(&context, center: center, r: radius)
                case .freefallCatch:
                    drawFreefallCatch(&context, center: center, r: radius, t: t)
                case .twilightDial:
                    drawTwilightDial(&context, center: center, r: radius)
                case .powerTriad:
                    drawPowerTriad(&context, center: center, r: radius, t: t)
                case .decibelLadder:
                    drawDecibelLadder(&context, center: center, r: radius)
                case .blinkCode:
                    drawBlinkCode(&context, center: center, r: radius, t: t)
                case .shadowHold:
                    drawShadowHold(&context, center: center, r: radius)
                case .lodestone:
                    drawLodestone(&context, center: center, r: radius, t: t)
                case .shutterTrio:
                    drawShutterTrio(&context, center: center, r: radius)
                case .hideAndSeek:
                    drawHideAndSeek(&context, center: center, r: radius, t: t)
                case .silentEclipse:
                    drawSilentEclipse(&context, center: center, r: radius)
                case .elevatorShaft:
                    drawElevatorShaft(&context, center: center, r: radius)
                case .heartbeatTap:
                    drawHeartbeatTap(&context, center: center, r: radius, t: t)
                case .northPole:
                    drawNorthPole(&context, center: center, r: radius)
                case .mirrorTilt:
                    drawMirrorTilt(&context, center: center, r: radius)
                case .brightnessSeesaw:
                    drawBrightnessSeesaw(&context, center: center, r: radius)
                case .duetWhisper:
                    drawDuetWhisper(&context, center: center, r: radius)
                case .powerRelay:
                    drawPowerRelay(&context, center: center, r: radius, t: t)
                case .backToBack:
                    drawBackToBack(&context, center: center, r: radius)
                case .blindVolume:
                    drawBlindVolume(&context, center: center, r: radius)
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

    // MARK: - 15 New Solo Renderers

    private func drawLevelSpirit(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat) {
        let track = CGRect(x: center.x - r, y: center.y - 16, width: r * 2, height: 32)
        ctx.stroke(Path(roundedRect: track, cornerRadius: 16), with: .color(tint.opacity(0.32)), lineWidth: 1.5)
        let clampedRoll = max(-1.2, min(1.2, local.roll))
        let bubbleX = center.x + CGFloat(clampedRoll / 1.2) * (r - 18)
        ctx.fill(Path(ellipseIn: CGRect(x: bubbleX - 9, y: center.y - 9, width: 18, height: 18)), with: .color(tint.opacity(0.72)))
        for (i, x) in [center.x, center.x - r * 0.78, center.x + r * 0.78].enumerated() {
            drawGlowOrb(&ctx, at: CGPoint(x: x, y: center.y - 42), radius: 10, color: tint, lit: isLit(i))
        }
    }

    private func drawPendulumArc(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat) {
        let pivot = CGPoint(x: center.x, y: center.y - r * 0.65)
        var arc = Path()
        arc.addArc(center: pivot, radius: r * 1.15, startAngle: .degrees(40), endAngle: .degrees(140), clockwise: false)
        ctx.stroke(arc, with: .color(tint.opacity(0.25)), lineWidth: 1.4)
        let angle = Double.pi / 2 - max(-0.95, min(0.95, local.roll)) * 0.85
        let bob = CGPoint(x: pivot.x + CGFloat(cos(angle)) * r * 1.15, y: pivot.y + CGFloat(sin(angle)) * r * 1.15)
        var rod = Path(); rod.move(to: pivot); rod.addLine(to: bob)
        ctx.stroke(rod, with: .color(tint.opacity(0.6)), lineWidth: 1.6)
        ctx.fill(Path(ellipseIn: CGRect(x: bob.x - 7, y: bob.y - 7, width: 14, height: 14)), with: .color(tint))
        for (i, deg) in [132.0, 48.0, 118.0].enumerated() {
            let rad = deg * .pi / 180
            let pt = CGPoint(x: pivot.x + CGFloat(cos(rad)) * (r * 1.15 + 22), y: pivot.y + CGFloat(sin(rad)) * (r * 1.15 + 22))
            drawGlowOrb(&ctx, at: pt, radius: 9.5, color: tint, lit: isLit(i))
        }
    }

    private func drawFreefallCatch(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat, t: Double) {
        var shaft = Path(); shaft.move(to: CGPoint(x: center.x, y: center.y - r)); shaft.addLine(to: CGPoint(x: center.x, y: center.y + r))
        ctx.stroke(shaft, with: .color(tint.opacity(0.26)), lineWidth: 1.5)
        let ringR = 14 + CGFloat(min(1.8, local.userAccelerationMagnitude)) * 26 + CGFloat(sin(t * 2.4)) * 2
        ctx.stroke(Path(ellipseIn: CGRect(x: center.x - ringR, y: center.y - ringR, width: ringR * 2, height: ringR * 2)),
                   with: .color(tint.opacity(0.55)), lineWidth: 1.4)
        for (i, y) in [center.y - r * 0.78, center.y, center.y + r * 0.78].enumerated() {
            drawGlowOrb(&ctx, at: CGPoint(x: center.x + 36, y: y), radius: 10, color: tint, lit: isLit(i))
        }
    }

    private func drawTwilightDial(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat) {
        let box = CGRect(x: center.x - r * 0.85, y: center.y - r * 0.85, width: r * 1.7, height: r * 1.7)
        ctx.stroke(Path(roundedRect: box, cornerRadius: 14), with: .color(tint.opacity(0.28)), lineWidth: 1.4)
        var cross = Path()
        cross.move(to: CGPoint(x: center.x, y: box.minY)); cross.addLine(to: CGPoint(x: center.x, y: box.maxY))
        cross.move(to: CGPoint(x: box.minX, y: center.y)); cross.addLine(to: CGPoint(x: box.maxX, y: center.y))
        ctx.stroke(cross, with: .color(tint.opacity(0.18)), lineWidth: 1)
        let dotX = box.minX + CGFloat(max(0, min(1, local.screenBrightness))) * box.width
        let dotY = box.maxY - CGFloat(max(0, min(1, local.outputVolume))) * box.height
        ctx.fill(Path(ellipseIn: CGRect(x: dotX - 7, y: dotY - 7, width: 14, height: 14)), with: .color(tint))
        let off = r * 0.44
        let pts = [CGPoint(x: center.x - off, y: center.y + off), CGPoint(x: center.x - off, y: center.y - off),
                   CGPoint(x: center.x + off, y: center.y + off), CGPoint(x: center.x + off, y: center.y - off)]
        for (i, pt) in pts.enumerated() { drawGlowOrb(&ctx, at: pt, radius: 10, color: tint, lit: isLit(i)) }
    }

    private func drawPowerTriad(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat, t: Double) {
        let cellW = r * 0.48, cellH = r * 0.82, gap: CGFloat = 14
        let startX = center.x - (cellW * 1.5 + gap)
        for i in 0..<3 {
            let rect = CGRect(x: startX + CGFloat(i) * (cellW + gap), y: center.y - cellH * 0.5, width: cellW, height: cellH)
            ctx.stroke(Path(roundedRect: rect, cornerRadius: 8), with: .color(tint.opacity(0.35)), lineWidth: 1.4)
            drawGlowOrb(&ctx, at: CGPoint(x: rect.midX, y: rect.midY), radius: 10, color: tint, lit: isLit(i))
        }
        let pulse = local.isCharging ? (0.45 + 0.3 * sin(t * 4.5)) : (local.isLowPowerMode ? 0.35 : 0.14)
        ctx.stroke(Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)),
                   with: .color(tint.opacity(pulse)), lineWidth: 1.2)
    }

    private func drawDecibelLadder(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat) {
        let norm = max(0.0, min(1.0, (Double(local.micDecibels) + 60.0) / 55.0))
        let barH = CGFloat(norm) * r * 1.5
        ctx.fill(Path(roundedRect: CGRect(x: center.x - 10, y: center.y + r * 0.75 - barH, width: 20, height: max(4, barH)), cornerRadius: 6),
                 with: .color(tint.opacity(0.7)))
        for (i, y) in [center.y + r * 0.45, center.y, center.y - r * 0.45].enumerated() {
            var rung = Path(); rung.move(to: CGPoint(x: center.x - r * 0.65, y: y)); rung.addLine(to: CGPoint(x: center.x + r * 0.65, y: y))
            ctx.stroke(rung, with: .color(tint.opacity(0.24)), lineWidth: 1.2)
            drawGlowOrb(&ctx, at: CGPoint(x: center.x + r * 0.75, y: y), radius: 9.5, color: tint, lit: isLit(i))
        }
    }

    private func drawBlinkCode(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat, t: Double) {
        let openFactor: CGFloat = local.isProximityCovered ? 0.12 : 0.58
        var eye = Path()
        eye.move(to: CGPoint(x: center.x - r * 0.85, y: center.y))
        eye.addQuadCurve(to: CGPoint(x: center.x + r * 0.85, y: center.y), control: CGPoint(x: center.x, y: center.y - r * openFactor))
        eye.addQuadCurve(to: CGPoint(x: center.x - r * 0.85, y: center.y), control: CGPoint(x: center.x, y: center.y + r * openFactor))
        ctx.stroke(eye, with: .color(tint.opacity(0.65)), lineWidth: 1.8)
        let irisR = (local.isProximityCovered ? 5 : 16) + CGFloat(sin(t * 2)) * 1.2
        ctx.fill(Path(ellipseIn: CGRect(x: center.x - irisR, y: center.y - irisR, width: irisR * 2, height: irisR * 2)),
                 with: .color(tint.opacity(local.isProximityCovered ? 0.25 : 0.65)))
        for i in 0..<3 { drawGlowOrb(&ctx, at: CGPoint(x: center.x + CGFloat(i - 1) * 34, y: center.y + r * 0.72), radius: 9.5, color: tint, lit: isLit(i)) }
    }

    private func drawShadowHold(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat) {
        let baseR = r * 0.72
        ctx.stroke(Path(ellipseIn: CGRect(x: center.x - baseR, y: center.y - baseR, width: baseR * 2, height: baseR * 2)),
                   with: .color(tint.opacity(0.35)), lineWidth: 1.5)
        let shiftX: CGFloat = local.isProximityCovered ? CGFloat(local.roll) * 14 : baseR * 1.15
        let shade = CGRect(x: center.x - baseR * 0.85 + shiftX, y: center.y - baseR * 0.85, width: baseR * 1.7, height: baseR * 1.7)
        ctx.fill(Path(ellipseIn: shade), with: .color(Color.black.opacity(0.85)))
        ctx.stroke(Path(ellipseIn: shade), with: .color(tint.opacity(0.25)), lineWidth: 1)
        let pts = [CGPoint(x: center.x - r * 0.68, y: center.y + r * 0.78), CGPoint(x: center.x, y: center.y + r * 0.88), CGPoint(x: center.x + r * 0.68, y: center.y + r * 0.78)]
        for (i, pt) in pts.enumerated() { drawGlowOrb(&ctx, at: pt, radius: 9.5, color: tint, lit: isLit(i)) }
    }

    private func drawLodestone(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat, t: Double) {
        let norm = CGFloat((max(20.0, min(200.0, local.magneticFieldMicroTesla)) - 20.0) / 180.0)
        for ring in 1...3 {
            let rr = r * (0.28 * CGFloat(ring) + norm * 0.16) + CGFloat(sin(t * 2 + Double(ring))) * 2
            ctx.stroke(Path(ellipseIn: CGRect(x: center.x - rr, y: center.y - rr, width: rr * 2, height: rr * 2)),
                       with: .color(tint.opacity(0.22 + Double(norm) * 0.35)), lineWidth: 1.3)
        }
        for i in 0..<3 {
            let a = -Double.pi / 2 + Double(i) * (2 * Double.pi / 3)
            drawGlowOrb(&ctx, at: CGPoint(x: center.x + CGFloat(cos(a)) * r * 0.88, y: center.y + CGFloat(sin(a)) * r * 0.88), radius: 10, color: tint, lit: isLit(i))
        }
    }

    private func drawShutterTrio(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat) {
        let half = r * 0.72, corner: CGFloat = 18
        for (sx, sy, dx, dy) in [(-1.0, -1.0, 1.0, 1.0), (1.0, -1.0, -1.0, 1.0), (-1.0, 1.0, 1.0, -1.0), (1.0, 1.0, -1.0, -1.0)] {
            let cx = center.x + CGFloat(sx) * half, cy = center.y + CGFloat(sy) * half
            var p = Path(); p.move(to: CGPoint(x: cx + CGFloat(dx) * corner, y: cy)); p.addLine(to: CGPoint(x: cx, y: cy)); p.addLine(to: CGPoint(x: cx, y: cy + CGFloat(dy) * corner))
            ctx.stroke(p, with: .color(tint.opacity(0.6)), lineWidth: 2)
        }
        let pts = [CGPoint(x: center.x, y: center.y - r * 0.38), CGPoint(x: center.x - r * 0.38, y: center.y + r * 0.28), CGPoint(x: center.x + r * 0.38, y: center.y + r * 0.28)]
        for (i, pt) in pts.enumerated() { drawGlowOrb(&ctx, at: pt, radius: 10, color: tint, lit: isLit(i)) }
    }

    private func drawHideAndSeek(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat, t: Double) {
        let rr = r * 0.75 * CGFloat(0.88 + 0.08 * sin(t * 2.2))
        ctx.stroke(Path(ellipseIn: CGRect(x: center.x - rr, y: center.y - rr, width: rr * 2, height: rr * 2)),
                   with: .color(tint.opacity(0.32)), style: StrokeStyle(lineWidth: 1.5, dash: [6, 6]))
        for i in 0..<3 { drawGlowOrb(&ctx, at: CGPoint(x: center.x + CGFloat(i - 1) * 36, y: center.y), radius: 11, color: tint, lit: isLit(i)) }
    }

    private func drawSilentEclipse(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat) {
        let outerR = r * (0.45 + CGFloat(max(0.05, min(1.0, local.screenBrightness))) * 0.45)
        let innerR = r * (0.25 + CGFloat(max(0.05, min(1.0, local.outputVolume))) * 0.40)
        ctx.stroke(Path(ellipseIn: CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2)), with: .color(tint.opacity(0.45)), lineWidth: 1.5)
        ctx.stroke(Path(ellipseIn: CGRect(x: center.x - innerR, y: center.y - innerR, width: innerR * 2, height: innerR * 2)), with: .color(tint.opacity(0.30)), lineWidth: 1.2)
        for i in 0..<3 {
            let a = -Double.pi / 2 + Double(i) * (2 * Double.pi / 3)
            drawGlowOrb(&ctx, at: CGPoint(x: center.x + CGFloat(cos(a)) * r * 0.85, y: center.y + CGFloat(sin(a)) * r * 0.85), radius: 10, color: tint, lit: isLit(i))
        }
    }

    private func drawElevatorShaft(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat) {
        ctx.stroke(Path(roundedRect: CGRect(x: center.x - 24, y: center.y - r * 0.88, width: 48, height: r * 1.76), cornerRadius: 10),
                   with: .color(tint.opacity(0.30)), lineWidth: 1.4)
        let altNorm = max(-1.0, min(1.0, local.relativeAltitudeMeters / 0.8 + local.pitch / 1.5))
        let carY = center.y - CGFloat(altNorm) * (r * 0.68)
        ctx.fill(Path(roundedRect: CGRect(x: center.x - 16, y: carY - 12, width: 32, height: 24), cornerRadius: 6), with: .color(tint.opacity(0.72)))
        for (i, y) in [center.y - r * 0.65, center.y + r * 0.65, center.y].enumerated() {
            drawGlowOrb(&ctx, at: CGPoint(x: center.x + 48, y: y), radius: 9.5, color: tint, lit: isLit(i))
        }
    }

    private func drawHeartbeatTap(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat, t: Double) {
        let spike = CGFloat(min(1.0, local.userAccelerationMagnitude / 0.6))
        for ring in 1...3 {
            let rr = r * 0.26 * CGFloat(ring) + spike * 12 + CGFloat(sin(t * 3.0 - Double(ring))) * 2
            ctx.stroke(Path(ellipseIn: CGRect(x: center.x - rr, y: center.y - rr, width: rr * 2, height: rr * 2)),
                       with: .color(tint.opacity(0.28 + Double(spike) * 0.35)), lineWidth: 1.5)
        }
        for i in 0..<3 { drawGlowOrb(&ctx, at: CGPoint(x: center.x + CGFloat(i - 1) * 34, y: center.y), radius: 10, color: tint, lit: isLit(i)) }
    }

    private func drawNorthPole(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat) {
        ctx.stroke(Path(ellipseIn: CGRect(x: center.x - r * 0.82, y: center.y - r * 0.82, width: r * 1.64, height: r * 1.64)),
                   with: .color(tint.opacity(0.28)), lineWidth: 1.4)
        let heading = -local.yaw - Double.pi / 2
        var needle = Path(); needle.move(to: center)
        needle.addLine(to: CGPoint(x: center.x + CGFloat(cos(heading)) * r * 0.70, y: center.y + CGFloat(sin(heading)) * r * 0.70))
        ctx.stroke(needle, with: .color(tint), lineWidth: 2.2)
        let pts = [CGPoint(x: center.x - r * 0.55, y: center.y + r * 0.72), CGPoint(x: center.x, y: center.y - r * 0.88), CGPoint(x: center.x + r * 0.55, y: center.y + r * 0.72)]
        for (i, pt) in pts.enumerated() { drawGlowOrb(&ctx, at: pt, radius: 9.5, color: tint, lit: isLit(i)) }
    }

    // MARK: - 6 New Co-Op Renderers

    private func drawMirrorTilt(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat) {
        for (idx, rollVal) in [local.roll, partner.roll].enumerated() {
            let y = center.y + (idx == 0 ? -24.0 : 24.0)
            let dx = CGFloat(cos(rollVal * 0.5)) * r * 0.75, dy = CGFloat(sin(rollVal * 0.5)) * r * 0.75
            var bar = Path(); bar.move(to: CGPoint(x: center.x - dx, y: y - dy)); bar.addLine(to: CGPoint(x: center.x + dx, y: y + dy))
            ctx.stroke(bar, with: .color(tint.opacity(idx == 0 ? 0.85 : 0.45)), lineWidth: 2.4)
        }
        for i in 0..<3 { drawGlowOrb(&ctx, at: CGPoint(x: center.x + CGFloat(i - 1) * 38, y: center.y - r * 0.78), radius: 10, color: tint, lit: isLit(i)) }
    }

    private func drawBrightnessSeesaw(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat) {
        let bA = CGFloat(max(0, min(1, isHost ? local.screenBrightness : partner.screenBrightness)))
        let bB = CGFloat(max(0, min(1, isHost ? partner.screenBrightness : local.screenBrightness)))
        var beam = Path()
        beam.move(to: CGPoint(x: center.x - r * 0.8, y: center.y + (0.5 - bA) * r))
        beam.addLine(to: CGPoint(x: center.x + r * 0.8, y: center.y + (0.5 - bB) * r))
        ctx.stroke(beam, with: .color(tint.opacity(0.75)), lineWidth: 2.2)
        for i in 0..<3 { drawGlowOrb(&ctx, at: CGPoint(x: center.x + CGFloat(i - 1) * 38, y: center.y + r * 0.78), radius: 10, color: tint, lit: isLit(i)) }
    }

    private func drawDuetWhisper(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat) {
        let hA = CGFloat(max(0.05, min(1.0, (Double(isHost ? local.micDecibels : partner.micDecibels) + 60) / 55))) * r * 1.2
        let hB = CGFloat(max(0.05, min(1.0, (Double(isHost ? partner.micDecibels : local.micDecibels) + 60) / 55))) * r * 1.2
        ctx.fill(Path(roundedRect: CGRect(x: center.x - 38, y: center.y + r * 0.45 - hA, width: 22, height: hA), cornerRadius: 6), with: .color(tint.opacity(0.78)))
        ctx.fill(Path(roundedRect: CGRect(x: center.x + 16, y: center.y + r * 0.45 - hB, width: 22, height: hB), cornerRadius: 6), with: .color(tint.opacity(0.45)))
        for i in 0..<3 { drawGlowOrb(&ctx, at: CGPoint(x: center.x + CGFloat(i - 1) * 36, y: center.y + r * 0.80), radius: 10, color: tint, lit: isLit(i)) }
    }

    private func drawPowerRelay(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat, t: Double) {
        let lpA = isHost ? local.isLowPowerMode : partner.isLowPowerMode
        let lpB = isHost ? partner.isLowPowerMode : local.isLowPowerMode
        let left = CGPoint(x: center.x - r * 0.62, y: center.y), right = CGPoint(x: center.x + r * 0.62, y: center.y)
        var wire = Path(); wire.move(to: left); wire.addLine(to: right)
        ctx.stroke(wire, with: .color(tint.opacity(0.35 + 0.15 * sin(t * 3))), lineWidth: 1.8)
        drawGlowOrb(&ctx, at: left, radius: 14, color: tint, lit: lpA)
        drawGlowOrb(&ctx, at: right, radius: 14, color: tint, lit: lpB)
        for i in 0..<3 { drawGlowOrb(&ctx, at: CGPoint(x: center.x + CGFloat(i - 1) * 34, y: center.y - r * 0.72), radius: 9.5, color: tint, lit: isLit(i)) }
    }

    private func drawBackToBack(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat) {
        ctx.stroke(Path(roundedRect: CGRect(x: center.x - r * 0.72, y: center.y - 28, width: 34, height: 56), cornerRadius: 8), with: .color(tint.opacity(0.75)), lineWidth: 1.8)
        ctx.stroke(Path(roundedRect: CGRect(x: center.x + r * 0.72 - 34, y: center.y - 28, width: 34, height: 56), cornerRadius: 8), with: .color(tint.opacity(0.45)), lineWidth: 1.8)
        for i in 0..<3 { drawGlowOrb(&ctx, at: CGPoint(x: center.x + CGFloat(i - 1) * 36, y: center.y + r * 0.76), radius: 10, color: tint, lit: isLit(i)) }
    }

    private func drawBlindVolume(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat) {
        let vA = CGFloat(max(0.05, min(1.0, isHost ? local.outputVolume : partner.outputVolume)))
        let vB = CGFloat(max(0.05, min(1.0, isHost ? partner.outputVolume : local.outputVolume)))
        var arcA = Path(); arcA.addArc(center: center, radius: r * 0.78, startAngle: .degrees(180), endAngle: .degrees(180 + Double(vA) * 160), clockwise: false)
        ctx.stroke(arcA, with: .color(tint.opacity(0.8)), lineWidth: 2.4)
        var arcB = Path(); arcB.addArc(center: center, radius: r * 0.56, startAngle: .degrees(0), endAngle: .degrees(Double(vB) * 160), clockwise: false)
        ctx.stroke(arcB, with: .color(tint.opacity(0.45)), lineWidth: 2.4)
        for i in 0..<3 { drawGlowOrb(&ctx, at: CGPoint(x: center.x + CGFloat(i - 1) * 34, y: center.y), radius: 9.5, color: tint, lit: isLit(i)) }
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
