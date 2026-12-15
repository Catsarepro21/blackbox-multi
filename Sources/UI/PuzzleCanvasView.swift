import SwiftUI

struct PuzzleCanvasView: View {
    let engine: PuzzleEngine
    let puzzle: any CoopPuzzle

    @State private var solvedTimestamp: Date?

    var body: some View {
        TimelineView(.animation) { timeline in
            let now = timeline.date
            let time = now.timeIntervalSinceReferenceDate
            let progress = clamp01(engine.progress)
            let closeness = clamp01(engine.closeness)
            let isSolved = engine.isSolved
            let isOccluded = engine.isOccluded
            let alpha = engine.effectiveAlphaTelemetry
            let beta = engine.effectiveBetaTelemetry
            let soloTelemetry = engine.isSimulatorOverrideEnabled ? engine.simulatedAlphaTelemetry : engine.localTelemetry
            let uwb = engine.effectiveUWBState
            let role = engine.localRole
            let bloomPhase = solveBloomPhase(now: now, isSolved: isSolved)

            Canvas { context, size in
                let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)

                switch puzzle.id {
                case "tether":
                    drawTether(
                        context: &context,
                        size: size,
                        center: center,
                        time: time,
                        uwb: uwb,
                        progress: progress,
                        closeness: closeness,
                        isSolved: isSolved,
                        isOccluded: isOccluded,
                        accent: puzzle.accentColor
                    )
                case "equivalent-exchange":
                    drawEquivalentExchange(
                        context: &context,
                        size: size,
                        center: center,
                        time: time,
                        role: role,
                        alphaTelemetry: alpha,
                        betaTelemetry: beta,
                        progress: progress,
                        isSolved: isSolved,
                        accent: puzzle.accentColor
                    )
                case "blind-and-loud":
                    drawBlindAndLoud(
                        context: &context,
                        size: size,
                        center: center,
                        time: time,
                        role: role,
                        alphaTelemetry: alpha,
                        betaTelemetry: beta,
                        progress: progress,
                        isSolved: isSolved,
                        accent: puzzle.accentColor
                    )
                case "solo-contrast":
                    drawSoloContrast(
                        context: &context,
                        size: size,
                        center: center,
                        time: time,
                        telemetry: soloTelemetry,
                        progress: progress,
                        isSolved: isSolved,
                        accent: puzzle.accentColor
                    )
                case "solo-stillness":
                    drawSoloStillness(
                        context: &context,
                        size: size,
                        center: center,
                        time: time,
                        telemetry: soloTelemetry,
                        progress: progress,
                        isSolved: isSolved,
                        accent: puzzle.accentColor
                    )
                case "solo-polarity":
                    drawSoloPolarity(
                        context: &context,
                        size: size,
                        center: center,
                        time: time,
                        telemetry: soloTelemetry,
                        progress: progress,
                        isSolved: isSolved,
                        accent: puzzle.accentColor
                    )
                default:
                    drawDefaultPlugin(
                        context: &context,
                        size: size,
                        center: center,
                        time: time,
                        progress: progress,
                        closeness: closeness,
                        isSolved: isSolved,
                        accent: puzzle.accentColor
                    )
                }

                if let bloomPhase {
                    drawSolveBloom(
                        context: &context,
                        size: size,
                        center: center,
                        phase: bloomPhase,
                        accent: puzzle.accentColor
                    )
                }
            }
            .background(Color.black)
            .ignoresSafeArea()
        }
        .modifier(TwoFingerLongPressModifier(minimumPressDuration: 0.75) {
            engine.exitPuzzle()
        })
        .onAppear {
            if engine.isSolved {
                solvedTimestamp = Date()
            }
        }
        .onChange(of: engine.isSolved) { _, newValue in
            solvedTimestamp = newValue ? Date() : nil
        }
    }

    // MARK: - Level 1: Tether (Cyan)

    private func drawTether(
        context: inout GraphicsContext,
        size: CGSize,
        center: CGPoint,
        time: TimeInterval,
        uwb: UWBState,
        progress: Double,
        closeness: Double,
        isSolved: Bool,
        isOccluded: Bool,
        accent: Color
    ) {
        let dirX = Double(uwb.direction?.x ?? 0)
        let clampedDirX = max(-1.0, min(1.0, dirX))
        let distance = Double(uwb.distanceMeters ?? 2.4)
        let distanceError = min(1.0, abs(distance - 1.5) / 1.5)

        // Micro-tremor jitter when occluded
        let tremorX: CGFloat = isOccluded ? CGFloat(sin(time * 54.0) * 3.8 + cos(time * 31.0) * 1.9) : 0
        let tremorY: CGFloat = isOccluded ? CGFloat(cos(time * 49.0) * 3.2) : 0

        // Pull reticle toward the facing screen edge; converges to center as progress -> 1.0
        let lockFactor = isSolved ? 1.0 : progress
        let edgePull = (1.0 - lockFactor) * clampedDirX * Double(size.width * 0.34)
        let reticleCenter = CGPoint(
            x: center.x + CGFloat(edgePull) + tremorX,
            y: center.y + tremorY
        )

        let baseRadius = min(size.width, size.height) * 0.21
        let splitOffset = CGFloat((1.0 - lockFactor) * (10.0 + distanceError * 36.0))

        // Ambient glow behind locked or progressing reticle
        let glowStrength = max(closeness * 0.25, lockFactor * 0.55)
        if glowStrength > 0.02 {
            let glowRadius = baseRadius * CGFloat(1.9 + lockFactor * 0.5)
            let glowRect = CGRect(
                x: reticleCenter.x - glowRadius,
                y: reticleCenter.y - glowRadius,
                width: glowRadius * 2,
                height: glowRadius * 2
            )
            let gradient = Gradient(stops: [
                .init(color: accent.opacity(glowStrength), location: 0.0),
                .init(color: accent.opacity(glowStrength * 0.22), location: 0.55),
                .init(color: accent.opacity(0.0), location: 1.0)
            ])
            context.fill(
                Path(ellipseIn: glowRect),
                with: .radialGradient(gradient, center: reticleCenter, startRadius: 0, endRadius: glowRadius)
            )
        }

        // Left & right converging reticle halves
        let leftCenter = CGPoint(x: reticleCenter.x - splitOffset, y: reticleCenter.y)
        let rightCenter = CGPoint(x: reticleCenter.x + splitOffset, y: reticleCenter.y)

        let gapRadians = (1.0 - lockFactor) * 0.32
        var leftArc = Path()
        leftArc.addArc(
            center: leftCenter,
            radius: baseRadius,
            startAngle: .radians(.pi * 0.5 + gapRadians),
            endAngle: .radians(.pi * 1.5 - gapRadians),
            clockwise: false
        )

        var rightArc = Path()
        rightArc.addArc(
            center: rightCenter,
            radius: baseRadius,
            startAngle: .radians(-.pi * 0.5 + gapRadians),
            endAngle: .radians(.pi * 0.5 - gapRadians),
            clockwise: false
        )

        let strokeWidth = CGFloat(3.0 + lockFactor * 4.5)
        let strokeColor = accent.opacity(isOccluded ? 0.55 : (0.75 + lockFactor * 0.25))
        let style = StrokeStyle(lineWidth: strokeWidth, lineCap: .round)

        context.stroke(leftArc, with: .color(strokeColor), style: style)
        context.stroke(rightArc, with: .color(strokeColor), style: style)

        // Converging inner crosshair ticks
        let tickLength = CGFloat(12.0 + lockFactor * 10.0)
        var ticks = Path()
        ticks.move(to: CGPoint(x: leftCenter.x - baseRadius - tickLength, y: leftCenter.y))
        ticks.addLine(to: CGPoint(x: leftCenter.x - baseRadius + 4, y: leftCenter.y))
        ticks.move(to: CGPoint(x: rightCenter.x + baseRadius - 4, y: rightCenter.y))
        ticks.addLine(to: CGPoint(x: rightCenter.x + baseRadius + tickLength, y: rightCenter.y))
        context.stroke(ticks, with: .color(strokeColor.opacity(0.8)), style: StrokeStyle(lineWidth: 2.0, lineCap: .round))

        // Locked solid ring & center core when progress approaches 1.0
        if lockFactor > 0.05 {
            let lockedRingRect = CGRect(
                x: reticleCenter.x - baseRadius,
                y: reticleCenter.y - baseRadius,
                width: baseRadius * 2,
                height: baseRadius * 2
            )
            context.stroke(
                Path(ellipseIn: lockedRingRect),
                with: .color(accent.opacity(pow(lockFactor, 1.8))),
                style: StrokeStyle(lineWidth: CGFloat(4.0 + lockFactor * 6.0))
            )

            let coreRadius = CGFloat(4.0 + lockFactor * 12.0)
            let coreRect = CGRect(
                x: reticleCenter.x - coreRadius,
                y: reticleCenter.y - coreRadius,
                width: coreRadius * 2,
                height: coreRadius * 2
            )
            context.fill(Path(ellipseIn: coreRect), with: .color(Color.white.opacity(0.45 + lockFactor * 0.55)))
        }
    }

    // MARK: - Level 2: Equivalent Exchange (Amber)

    private func drawEquivalentExchange(
        context: inout GraphicsContext,
        size: CGSize,
        center: CGPoint,
        time: TimeInterval,
        role: PlayerRole,
        alphaTelemetry: TelemetryPacket,
        betaTelemetry: TelemetryPacket,
        progress: Double,
        isSolved: Bool,
        accent: Color
    ) {
        let lockFactor = isSolved ? 1.0 : progress
        let pillarWidth = min(size.width * 0.22, 84)
        let maxPillarHeight = size.height * 0.54

        switch role {
        case .alpha:
            let brightness = clamp01(Double(alphaTelemetry.screenBrightness))
            let isCharging = alphaTelemetry.isCharging
            let activeHeight = max(maxPillarHeight * 0.22, maxPillarHeight * CGFloat(0.28 + brightness * 0.72))

            // Outer aura rings when charging
            if isCharging || lockFactor > 0.1 {
                let auraCount = isCharging ? 4 : 2
                for ring in 0..<auraCount {
                    let raw = (time * 0.55 + Double(ring) / Double(auraCount)).truncatingRemainder(dividingBy: 1.0)
                    let phase = raw < 0 ? raw + 1.0 : raw
                    let expand = CGFloat(phase) * min(size.width * 0.32, 110)
                    let auraRect = CGRect(
                        x: center.x - pillarWidth * 0.5 - expand,
                        y: center.y - activeHeight * 0.5 - expand * 0.7,
                        width: pillarWidth + expand * 2,
                        height: activeHeight + expand * 1.4
                    )
                    let auraAlpha = (1.0 - phase) * (isCharging ? 0.55 : 0.25) * (0.5 + brightness * 0.5)
                    context.stroke(
                        Path(roundedRect: auraRect, cornerRadius: (pillarWidth + expand * 2) * 0.45),
                        with: .color(accent.opacity(auraAlpha)),
                        style: StrokeStyle(lineWidth: 2.0)
                    )
                }
            }

            // Radiant ambient glow
            let glowRadius = max(activeHeight * 0.68, pillarWidth * 2.4)
            let glowRect = CGRect(
                x: center.x - glowRadius,
                y: center.y - glowRadius,
                width: glowRadius * 2,
                height: glowRadius * 2
            )
            let glowIntensity = 0.16 + brightness * 0.34 + (isCharging ? 0.18 : 0) + lockFactor * 0.25
            let glowGradient = Gradient(stops: [
                .init(color: accent.opacity(min(0.85, glowIntensity)), location: 0.0),
                .init(color: accent.opacity(min(0.32, glowIntensity * 0.35)), location: 0.5),
                .init(color: accent.opacity(0.0), location: 1.0)
            ])
            context.fill(
                Path(ellipseIn: glowRect),
                with: .radialGradient(glowGradient, center: center, startRadius: 0, endRadius: glowRadius)
            )

            // Solid radiant amber vertical pillar
            let pillarRect = CGRect(
                x: center.x - pillarWidth * 0.5,
                y: center.y - activeHeight * 0.5,
                width: pillarWidth,
                height: activeHeight
            )
            let pillarPath = Path(roundedRect: pillarRect, cornerRadius: pillarWidth * 0.22)
            let fillOpacity = 0.32 + brightness * 0.58 + lockFactor * 0.10
            context.fill(pillarPath, with: .color(accent.opacity(min(1.0, fillOpacity))))

            // Inner white-hot synchronized core as progress -> 1.0
            let innerWidth = pillarWidth * CGFloat(0.24 + lockFactor * 0.32)
            let innerHeight = activeHeight * CGFloat(0.4 + lockFactor * 0.52)
            let innerRect = CGRect(
                x: center.x - innerWidth * 0.5,
                y: center.y - innerHeight * 0.5,
                width: innerWidth,
                height: innerHeight
            )
            context.fill(
                Path(roundedRect: innerRect, cornerRadius: innerWidth * 0.5),
                with: .color(Color.white.opacity(0.18 + brightness * 0.22 + lockFactor * 0.55))
            )

        case .beta:
            let dimness = 1.0 - clamp01(Double(betaTelemetry.screenBrightness))
            let isLowPower = betaTelemetry.isLowPowerMode
            let pillarHeight = maxPillarHeight * CGFloat(0.62 + dimness * 0.24)
            let pillarRect = CGRect(
                x: center.x - pillarWidth * 0.5,
                y: center.y - pillarHeight * 0.5 - 24,
                width: pillarWidth,
                height: pillarHeight
            )
            let pillarPath = Path(roundedRect: pillarRect, cornerRadius: pillarWidth * 0.18)

            // Synchronized fill climbing from bottom as progress -> 1.0
            if lockFactor > 0.01 {
                let fillHeight = pillarHeight * CGFloat(lockFactor)
                let fillRect = CGRect(
                    x: pillarRect.minX,
                    y: pillarRect.maxY - fillHeight,
                    width: pillarRect.width,
                    height: fillHeight
                )
                context.drawLayer { layer in
                    layer.clip(to: pillarPath)
                    layer.fill(Path(fillRect), with: .color(accent.opacity(0.28 + lockFactor * 0.58)))
                }
            }

            // Hollow dim amber pillar stroke
            let strokeOpacity = 0.28 + dimness * 0.48 + (isLowPower ? 0.18 : 0.0)
            context.stroke(
                pillarPath,
                with: .color(accent.opacity(min(1.0, strokeOpacity))),
                style: StrokeStyle(lineWidth: isLowPower ? 3.0 : 2.0)
            )

            // Sharp bottom inverted triangle responding to Low Power Mode & dimness
            let triTopY = pillarRect.maxY + 26
            let triHalfWidth = pillarWidth * CGFloat(0.36 + (isLowPower ? 0.12 : 0.0))
            let triHeight = CGFloat(28.0 + dimness * 14.0)
            var triangle = Path()
            triangle.move(to: CGPoint(x: center.x - triHalfWidth, y: triTopY))
            triangle.addLine(to: CGPoint(x: center.x + triHalfWidth, y: triTopY))
            triangle.addLine(to: CGPoint(x: center.x, y: triTopY + triHeight))
            triangle.closeSubpath()

            if isLowPower {
                let pulse = 0.65 + 0.35 * sin(time * 3.0)
                context.fill(triangle, with: .color(accent.opacity(0.45 + dimness * 0.4 * pulse + lockFactor * 0.15)))
            }
            context.stroke(
                triangle,
                with: .color(accent.opacity(min(1.0, 0.35 + dimness * 0.55 + (isLowPower ? 0.15 : 0)))),
                style: StrokeStyle(lineWidth: 2.2, lineJoin: .miter)
            )
        }
    }

    // MARK: - Level 3: Blind and Loud (Coral)

    private func drawBlindAndLoud(
        context: inout GraphicsContext,
        size: CGSize,
        center: CGPoint,
        time: TimeInterval,
        role: PlayerRole,
        alphaTelemetry: TelemetryPacket,
        betaTelemetry: TelemetryPacket,
        progress: Double,
        isSolved: Bool,
        accent: Color
    ) {
        let lockFactor = isSolved ? 1.0 : progress

        switch role {
        case .alpha:
            let radius = min(size.width, size.height) * 0.22
            let isTotality = alphaTelemetry.isProximityCovered && alphaTelemetry.isFaceDown
            let partialAlign: Double = (alphaTelemetry.isProximityCovered ? 0.5 : 0.0) + (alphaTelemetry.isFaceDown ? 0.5 : 0.0)
            let alignment = max(partialAlign, lockFactor)

            // Corona glow behind eclipse
            let coronaRadius = radius * CGFloat(1.7 + alignment * 0.65 + lockFactor * 0.4)
            let coronaRect = CGRect(
                x: center.x - coronaRadius,
                y: center.y - coronaRadius,
                width: coronaRadius * 2,
                height: coronaRadius * 2
            )
            let coronaAlpha = 0.22 + alignment * 0.32 + lockFactor * 0.38
            let gradient = Gradient(stops: [
                .init(color: accent.opacity(min(0.95, coronaAlpha)), location: 0.42),
                .init(color: accent.opacity(min(0.35, coronaAlpha * 0.35)), location: 0.68),
                .init(color: accent.opacity(0.0), location: 1.0)
            ])
            context.fill(
                Path(ellipseIn: coronaRect),
                with: .radialGradient(gradient, center: center, startRadius: radius * 0.7, endRadius: coronaRadius)
            )

            // Outer glowing coral ring
            let ringRect = CGRect(
                x: center.x - radius,
                y: center.y - radius,
                width: radius * 2,
                height: radius * 2
            )
            context.stroke(
                Path(ellipseIn: ringRect),
                with: .color(accent.opacity(0.75 + lockFactor * 0.25)),
                style: StrokeStyle(lineWidth: CGFloat(3.0 + lockFactor * 5.0))
            )

            // Dark occulting disc that slides into exact totality when covered & face-down
            let offsetAmount = CGFloat(1.0 - alignment) * radius * 0.72
            let driftAngle = time * 0.5
            let occultCenter = CGPoint(
                x: center.x + (isTotality ? 0 : offsetAmount * CGFloat(cos(driftAngle) * 0.25 + 0.85)),
                y: center.y - (isTotality ? 0 : offsetAmount * CGFloat(sin(driftAngle) * 0.25 + 0.35))
            )
            let occultRadius = radius * 0.96
            let occultRect = CGRect(
                x: occultCenter.x - occultRadius,
                y: occultCenter.y - occultRadius,
                width: occultRadius * 2,
                height: occultRadius * 2
            )
            context.fill(Path(ellipseIn: occultRect), with: .color(Color.black))

            // Subtle totality inner corona rim
            if isTotality || lockFactor > 0.1 {
                context.stroke(
                    Path(ellipseIn: ringRect),
                    with: .color(Color.white.opacity(0.2 + lockFactor * 0.7)),
                    style: StrokeStyle(lineWidth: CGFloat(1.2 + lockFactor * 2.0))
                )
            }

        case .beta:
            // Map micDecibels (-60...0 dBFS) to normalized acoustic energy (0...1)
            let normalizedMic = clamp01((Double(betaTelemetry.micDecibels) + 60.0) / 60.0)
            let diamondRadius = min(size.width, size.height) * 0.17
            let maxArcRadius = hypot(size.width, size.height) * 0.46

            // Expanding concentric acoustic coral arcs driven by micDecibels
            let arcCount = 5
            let speed = 0.35 + normalizedMic * 1.15
            for ring in 0..<arcCount {
                let raw = (time * speed + Double(ring) / Double(arcCount)).truncatingRemainder(dividingBy: 1.0)
                let phase = raw < 0 ? raw + 1.0 : raw
                let arcRadius = diamondRadius * 1.15 + CGFloat(phase) * (maxArcRadius - diamondRadius) * CGFloat(0.35 + normalizedMic * 0.65)
                let alpha = (1.0 - phase) * (0.16 + normalizedMic * 0.72)
                guard alpha > 0.01 else { continue }

                let span = 0.55 + normalizedMic * 0.75
                for side in 0..<4 {
                    let baseAngle = Double(side) * (.pi * 0.5)
                    var arcPath = Path()
                    arcPath.addArc(
                        center: center,
                        radius: arcRadius,
                        startAngle: .radians(baseAngle - span * 0.5),
                        endAngle: .radians(baseAngle + span * 0.5),
                        clockwise: false
                    )
                    context.stroke(
                        arcPath,
                        with: .color(accent.opacity(alpha)),
                        style: StrokeStyle(lineWidth: CGFloat(1.4 + normalizedMic * 2.8), lineCap: .round)
                    )
                }
            }

            // Center diamond path
            let pulseRadius = diamondRadius * CGFloat(1.0 + normalizedMic * 0.08)
            var diamond = Path()
            diamond.move(to: CGPoint(x: center.x, y: center.y - pulseRadius))
            diamond.addLine(to: CGPoint(x: center.x + pulseRadius, y: center.y))
            diamond.addLine(to: CGPoint(x: center.x, y: center.y + pulseRadius))
            diamond.addLine(to: CGPoint(x: center.x - pulseRadius, y: center.y))
            diamond.closeSubpath()

            // Fill diamond from center outward as progress -> 1.0
            if lockFactor > 0.01 {
                let fillRadius = pulseRadius * CGFloat(lockFactor)
                var innerDiamond = Path()
                innerDiamond.move(to: CGPoint(x: center.x, y: center.y - fillRadius))
                innerDiamond.addLine(to: CGPoint(x: center.x + fillRadius, y: center.y))
                innerDiamond.addLine(to: CGPoint(x: center.x, y: center.y + fillRadius))
                innerDiamond.addLine(to: CGPoint(x: center.x - fillRadius, y: center.y))
                innerDiamond.closeSubpath()
                context.fill(innerDiamond, with: .color(accent.opacity(0.45 + lockFactor * 0.55)))
            }

            context.stroke(
                diamond,
                with: .color(accent.opacity(0.65 + normalizedMic * 0.35)),
                style: StrokeStyle(lineWidth: CGFloat(2.4 + lockFactor * 2.2), lineJoin: .miter)
            )
        }
    }

    // MARK: - Solo Level 1: Contrast (Amber — Brightness vs Volume)

    private func drawSoloContrast(
        context: inout GraphicsContext,
        size: CGSize,
        center: CGPoint,
        time: TimeInterval,
        telemetry: TelemetryPacket,
        progress: Double,
        isSolved: Bool,
        accent: Color
    ) {
        let lockFactor = isSolved ? 1.0 : progress
        let brightness = clamp01(Double(telemetry.screenBrightness))
        let volume = clamp01(Double(telemetry.outputVolume))
        let dimProgress = clamp01((1.0 - brightness) / 0.90)
        let volProgress = clamp01(volume / 0.90)

        let barWidth = min(size.width * 0.13, 46)
        let maxBarHeight = size.height * 0.48
        let separation = CGFloat((1.0 - lockFactor) * Double(min(size.width * 0.17, 68)))

        let leftX = center.x - separation - barWidth * 0.5
        let rightX = center.x + separation - barWidth * 0.5
        let topY = center.y - maxBarHeight * 0.5

        // Ambient glow when both bars converge
        let glowStrength = (dimProgress * 0.2 + volProgress * 0.2 + lockFactor * 0.5)
        if glowStrength > 0.04 {
            let glowRadius = maxBarHeight * CGFloat(0.55 + lockFactor * 0.25)
            let glowRect = CGRect(
                x: center.x - glowRadius,
                y: center.y - glowRadius,
                width: glowRadius * 2,
                height: glowRadius * 2
            )
            let gradient = Gradient(stops: [
                .init(color: accent.opacity(min(0.75, glowStrength * 0.65)), location: 0.0),
                .init(color: accent.opacity(0.0), location: 1.0)
            ])
            context.fill(
                Path(ellipseIn: glowRect),
                with: .radialGradient(gradient, center: center, startRadius: 0, endRadius: glowRadius)
            )
        }

        // Left bar: screen brightness (hollow frame, inner fill drains downward as screen dims)
        let leftFrame = CGRect(x: leftX, y: topY, width: barWidth, height: maxBarHeight)
        let leftPath = Path(roundedRect: leftFrame, cornerRadius: barWidth * 0.35)
        let brightFillHeight = maxBarHeight * CGFloat(brightness)
        if brightFillHeight > 1 {
            let brightRect = CGRect(
                x: leftFrame.minX,
                y: leftFrame.maxY - brightFillHeight,
                width: barWidth,
                height: brightFillHeight
            )
            context.drawLayer { layer in
                layer.clip(to: leftPath)
                layer.fill(Path(brightRect), with: .color(accent.opacity(0.22 + brightness * 0.45)))
            }
        }
        context.stroke(
            leftPath,
            with: .color(accent.opacity(0.35 + dimProgress * 0.65)),
            style: StrokeStyle(lineWidth: CGFloat(2.0 + lockFactor * 1.5))
        )

        // Right bar: system volume (solid amber bar rising upward as volume increases)
        let rightFrame = CGRect(x: rightX, y: topY, width: barWidth, height: maxBarHeight)
        let rightPath = Path(roundedRect: rightFrame, cornerRadius: barWidth * 0.35)
        let volFillHeight = max(barWidth * 0.4, maxBarHeight * CGFloat(volume))
        let volRect = CGRect(
            x: rightFrame.minX,
            y: rightFrame.maxY - volFillHeight,
            width: barWidth,
            height: volFillHeight
        )
        context.drawLayer { layer in
            layer.clip(to: rightPath)
            layer.fill(Path(volRect), with: .color(accent.opacity(0.45 + volProgress * 0.55)))
        }
        context.stroke(
            rightPath,
            with: .color(accent.opacity(0.35 + volProgress * 0.65)),
            style: StrokeStyle(lineWidth: CGFloat(2.0 + lockFactor * 1.5))
        )

        // Converged white-amber lock core as progress -> 1.0
        if lockFactor > 0.05 {
            let coreW = barWidth * CGFloat(0.4 + lockFactor * 0.6)
            let coreH = maxBarHeight * CGFloat(0.3 + lockFactor * 0.7)
            let pulse = 0.85 + 0.15 * sin(time * 4.0)
            let coreRect = CGRect(
                x: center.x - coreW * 0.5,
                y: center.y - coreH * 0.5,
                width: coreW,
                height: coreH
            )
            context.fill(
                Path(roundedRect: coreRect, cornerRadius: coreW * 0.45),
                with: .color(Color.white.opacity(lockFactor * 0.72 * pulse))
            )
        }
    }

    // MARK: - Solo Level 2: Stillness (Coral — Face-Down & Still)

    private func drawSoloStillness(
        context: inout GraphicsContext,
        size: CGSize,
        center: CGPoint,
        time: TimeInterval,
        telemetry: TelemetryPacket,
        progress: Double,
        isSolved: Bool,
        accent: Color
    ) {
        let lockFactor = isSolved ? 1.0 : progress
        let baseRadius = min(size.width, size.height) * 0.21
        let accelNorm = clamp01(telemetry.userAccelerationMagnitude / 0.35)
        let stillness = 1.0 - accelNorm
        let isCovered = telemetry.isProximityCovered && telemetry.isFaceDown

        // Contracting outer motion halo: expands and jitters with motion, tightens cleanly when still
        let haloExpansion = CGFloat((1.0 - stillness) * 58.0 * (1.0 - lockFactor * 0.7))
        let jitterX = CGFloat(sin(time * 26.0) * accelNorm * 7.0)
        let jitterY = CGFloat(cos(time * 21.0) * accelNorm * 7.0)
        let haloCenter = CGPoint(x: center.x + jitterX, y: center.y + jitterY)
        let haloRadius = baseRadius + 10 + haloExpansion

        let haloRect = CGRect(
            x: haloCenter.x - haloRadius,
            y: haloCenter.y - haloRadius,
            width: haloRadius * 2,
            height: haloRadius * 2
        )
        context.stroke(
            Path(ellipseIn: haloRect),
            with: .color(accent.opacity(0.24 + stillness * 0.56)),
            style: StrokeStyle(lineWidth: CGFloat(1.6 + stillness * 2.2), dash: accelNorm > 0.15 ? [6, 8] : [])
        )

        // Core eclipse ring
        let ringRect = CGRect(
            x: center.x - baseRadius,
            y: center.y - baseRadius,
            width: baseRadius * 2,
            height: baseRadius * 2
        )
        context.stroke(
            Path(ellipseIn: ringRect),
            with: .color(accent.opacity(0.65 + lockFactor * 0.35)),
            style: StrokeStyle(lineWidth: CGFloat(2.8 + lockFactor * 4.5))
        )

        // Occulting disc settling into exact center when face-down & covered
        let align = isCovered ? 1.0 : ((telemetry.isProximityCovered ? 0.5 : 0.0) + (telemetry.isFaceDown ? 0.5 : 0.0))
        let offset = CGFloat(1.0 - align) * baseRadius * 0.62
        let occultCenter = CGPoint(x: center.x + offset, y: center.y - offset * 0.5)
        let occultRadius = baseRadius * 0.94
        let occultRect = CGRect(
            x: occultCenter.x - occultRadius,
            y: occultCenter.y - occultRadius,
            width: occultRadius * 2,
            height: occultRadius * 2
        )
        context.fill(Path(ellipseIn: occultRect), with: .color(Color.black))

        // Inner progress ring locking to crisp white-coral totality
        if lockFactor > 0.02 {
            var arc = Path()
            arc.addArc(
                center: center,
                radius: baseRadius,
                startAngle: .radians(-.pi * 0.5),
                endAngle: .radians(-.pi * 0.5 + lockFactor * 2.0 * .pi),
                clockwise: false
            )
            context.stroke(
                arc,
                with: .color(Color.white.opacity(0.35 + lockFactor * 0.65)),
                style: StrokeStyle(lineWidth: CGFloat(2.2 + lockFactor * 2.5), lineCap: .round)
            )
        }
    }

    // MARK: - Solo Level 3: Polarity (Mint — Magnetometer)

    private func drawSoloPolarity(
        context: inout GraphicsContext,
        size: CGSize,
        center: CGPoint,
        time: TimeInterval,
        telemetry: TelemetryPacket,
        progress: Double,
        isSolved: Bool,
        accent: Color
    ) {
        let lockFactor = isSolved ? 1.0 : progress
        let fieldNorm = clamp01((telemetry.magneticFieldMicroTesla - 50.0) / 70.0)
        let intensity = max(fieldNorm, lockFactor)

        // Radiant mint core glow growing with magnetic flux
        let glowRadius = min(size.width, size.height) * CGFloat(0.24 + intensity * 0.28)
        let glowRect = CGRect(
            x: center.x - glowRadius,
            y: center.y - glowRadius,
            width: glowRadius * 2,
            height: glowRadius * 2
        )
        let gradient = Gradient(stops: [
            .init(color: accent.opacity(0.18 + intensity * 0.58), location: 0.0),
            .init(color: accent.opacity(intensity * 0.18), location: 0.55),
            .init(color: accent.opacity(0.0), location: 1.0)
        ])
        context.fill(
            Path(ellipseIn: glowRect),
            with: .radialGradient(gradient, center: center, startRadius: 0, endRadius: glowRadius)
        )

        // Symmetric dipole field lines bending inward as uT rises
        let poleOffset = min(size.height * 0.22, 160) * CGFloat(1.0 - intensity * 0.28)
        let topPole = CGPoint(x: center.x, y: center.y - poleOffset)
        let bottomPole = CGPoint(x: center.x, y: center.y + poleOffset)

        let curveCount = 5
        for side in [-1.0, 1.0] {
            for idx in 1...curveCount {
                let spread = CGFloat(idx) * min(size.width * 0.095, 36)
                // Bend inward toward center as magnetic flux increases
                let pinch = CGFloat(1.0 - intensity * 0.58)
                let wave = CGFloat(sin(time * (1.8 + intensity * 3.0) + Double(idx)) * (1.0 - lockFactor) * 4.0)
                let controlX = center.x + CGFloat(side) * (spread * pinch + wave)

                var curve = Path()
                curve.move(to: topPole)
                curve.addCurve(
                    to: bottomPole,
                    control1: CGPoint(x: controlX, y: center.y - poleOffset * 0.55),
                    control2: CGPoint(x: controlX, y: center.y + poleOffset * 0.55)
                )

                let alpha = (0.22 + intensity * 0.65) * (1.0 - Double(idx - 1) * 0.12)
                context.stroke(
                    curve,
                    with: .color(accent.opacity(alpha)),
                    style: StrokeStyle(lineWidth: CGFloat(1.3 + intensity * 1.8), lineCap: .round)
                )
            }
        }

        // Center hexagonal core filling as progress -> 1.0
        let hexRadius = min(size.width, size.height) * CGFloat(0.09 + lockFactor * 0.05)
        var hex = Path()
        for step in 0..<6 {
            let angle = -Double.pi / 2.0 + Double(step) * (Double.pi / 3.0)
            let pt = CGPoint(
                x: center.x + CGFloat(cos(angle)) * hexRadius,
                y: center.y + CGFloat(sin(angle)) * hexRadius
            )
            if step == 0 { hex.move(to: pt) } else { hex.addLine(to: pt) }
        }
        hex.closeSubpath()

        if lockFactor > 0.01 {
            context.fill(hex, with: .color(accent.opacity(0.35 + lockFactor * 0.65)))
        }
        context.stroke(
            hex,
            with: .color(accent.opacity(0.75 + intensity * 0.25)),
            style: StrokeStyle(lineWidth: CGFloat(2.2 + lockFactor * 2.0), lineJoin: .round)
        )
    }

    // MARK: - Default Plugin Fallback Renderer

    private func drawDefaultPlugin(
        context: inout GraphicsContext,
        size: CGSize,
        center: CGPoint,
        time: TimeInterval,
        progress: Double,
        closeness: Double,
        isSolved: Bool,
        accent: Color
    ) {
        let lockFactor = isSolved ? 1.0 : progress
        let radius = min(size.width, size.height) * 0.22

        // Track ring
        let trackRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        context.stroke(
            Path(ellipseIn: trackRect),
            with: .color(accent.opacity(0.22 + closeness * 0.2)),
            style: StrokeStyle(lineWidth: 2.5)
        )

        // Radial progress arc
        if lockFactor > 0.005 {
            var arc = Path()
            arc.addArc(
                center: center,
                radius: radius,
                startAngle: .radians(-.pi * 0.5),
                endAngle: .radians(-.pi * 0.5 + lockFactor * 2.0 * .pi),
                clockwise: false
            )
            context.stroke(
                arc,
                with: .color(accent.opacity(0.95)),
                style: StrokeStyle(lineWidth: 5.0, lineCap: .round)
            )
        }

        // Center hexagon polygon
        let sides = 6
        let polyRadius = radius * CGFloat(0.42 + closeness * 0.14)
        let rotation = time * 0.25
        var polygon = Path()
        for step in 0..<sides {
            let angle = rotation + Double(step) * (2.0 * .pi / Double(sides))
            let pt = CGPoint(
                x: center.x + CGFloat(cos(angle)) * polyRadius,
                y: center.y + CGFloat(sin(angle)) * polyRadius
            )
            if step == 0 {
                polygon.move(to: pt)
            } else {
                polygon.addLine(to: pt)
            }
        }
        polygon.closeSubpath()

        if lockFactor > 0.01 {
            context.fill(polygon, with: .color(accent.opacity(0.25 + lockFactor * 0.75)))
        }
        context.stroke(
            polygon,
            with: .color(accent.opacity(0.85)),
            style: StrokeStyle(lineWidth: 2.2, lineJoin: .round)
        )
    }

    // MARK: - Synchronized Solve Bloom

    private func solveBloomPhase(now: Date, isSolved: Bool) -> Double? {
        guard isSolved, let solvedTimestamp else { return nil }
        let elapsed = now.timeIntervalSince(solvedTimestamp)
        guard elapsed >= 0, elapsed <= 1.25 else { return nil }
        return min(1.0, elapsed / 1.25)
    }

    private func drawSolveBloom(
        context: inout GraphicsContext,
        size: CGSize,
        center: CGPoint,
        phase: Double,
        accent: Color
    ) {
        let maxRadius = hypot(size.width, size.height) * 0.68
        let eased = 1.0 - pow(1.0 - phase, 3.0)
        let bloomRadius = maxRadius * CGFloat(eased)
        let alpha = pow(1.0 - phase, 1.6)

        // Luminous expanding radial wave
        let bloomRect = CGRect(
            x: center.x - bloomRadius,
            y: center.y - bloomRadius,
            width: bloomRadius * 2,
            height: bloomRadius * 2
        )
        let gradient = Gradient(stops: [
            .init(color: Color.white.opacity(0.55 * alpha), location: 0.0),
            .init(color: accent.opacity(0.42 * alpha), location: 0.5),
            .init(color: accent.opacity(0.0), location: 1.0)
        ])
        context.fill(
            Path(ellipseIn: bloomRect),
            with: .radialGradient(gradient, center: center, startRadius: 0, endRadius: max(1, bloomRadius))
        )

        // Crisp shockwave ring
        context.stroke(
            Path(ellipseIn: bloomRect),
            with: .color(Color.white.opacity(0.85 * alpha)),
            style: StrokeStyle(lineWidth: CGFloat(4.0 * (1.0 - phase * 0.7)))
        )
    }

    private func clamp01(_ value: Double) -> Double {
        max(0.0, min(1.0, value))
    }
}
