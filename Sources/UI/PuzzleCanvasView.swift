import SwiftUI

struct PuzzleCanvasView: View {
    let engine: PuzzleEngine
    let puzzle: any CoopPuzzle

    @Environment(\.colorScheme) private var colorScheme
    @State private var solvedTimestamp: Date?
    @State private var exitHintStartDate: Date?

    var body: some View {
        let theme = SwissTheme(colorScheme: colorScheme)
        let accent = SwissTheme.accent(for: puzzle.id, fallback: puzzle.accentColor)

        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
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
            let stampPhase = solveStampPhase(now: now, isSolved: isSolved)
            let hintPhase = exitHintPhase(now: now)

            Canvas { context, size in
                let margin: CGFloat = 20
                let frameRect = CGRect(
                    x: margin,
                    y: max(48, size.height * 0.065),
                    width: max(0, size.width - margin * 2),
                    height: max(0, size.height - max(48, size.height * 0.065) - max(32, size.height * 0.045))
                )
                let center = CGPoint(x: frameRect.midX, y: frameRect.midY)

                // Shared Swiss drafting sheet
                theme.drawDraftingGrid(context: &context, rect: frameRect, step: 24)
                context.stroke(Path(frameRect), with: .color(theme.cellBorder), style: StrokeStyle(lineWidth: 1.0))
                theme.drawRegistrationCrosshairs(context: &context, rect: frameRect, arm: 7)

                // Top-left Bauhaus index square
                context.fill(
                    Path(CGRect(x: frameRect.minX + 10, y: frameRect.minY + 10, width: 8, height: 8)),
                    with: .color(accent)
                )

                switch puzzle.id {
                case "tether":
                    drawTether(
                        context: &context,
                        theme: theme,
                        frame: frameRect,
                        center: center,
                        time: time,
                        uwb: uwb,
                        progress: progress,
                        isSolved: isSolved,
                        isOccluded: isOccluded,
                        accent: accent
                    )
                case "equivalent-exchange":
                    drawEquivalentExchange(
                        context: &context,
                        theme: theme,
                        frame: frameRect,
                        center: center,
                        role: role,
                        alphaTelemetry: alpha,
                        betaTelemetry: beta,
                        progress: progress,
                        isSolved: isSolved,
                        accent: accent
                    )
                case "blind-and-loud":
                    drawBlindAndLoud(
                        context: &context,
                        theme: theme,
                        frame: frameRect,
                        center: center,
                        time: time,
                        role: role,
                        alphaTelemetry: alpha,
                        betaTelemetry: beta,
                        progress: progress,
                        isSolved: isSolved,
                        accent: accent
                    )
                case "solo-contrast":
                    drawSoloContrast(
                        context: &context,
                        theme: theme,
                        frame: frameRect,
                        center: center,
                        telemetry: soloTelemetry,
                        progress: progress,
                        isSolved: isSolved,
                        accent: accent
                    )
                case "solo-stillness":
                    drawSoloStillness(
                        context: &context,
                        theme: theme,
                        frame: frameRect,
                        center: center,
                        time: time,
                        telemetry: soloTelemetry,
                        progress: progress,
                        isSolved: isSolved,
                        accent: accent
                    )
                case "solo-polarity":
                    drawSoloPolarity(
                        context: &context,
                        theme: theme,
                        frame: frameRect,
                        center: center,
                        time: time,
                        telemetry: soloTelemetry,
                        progress: progress,
                        isSolved: isSolved,
                        accent: accent
                    )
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
                    } else {
                        drawDefaultPlugin(
                            context: &context,
                            theme: theme,
                            frame: frameRect,
                            center: center,
                            progress: progress,
                            closeness: closeness,
                            isSolved: isSolved,
                            accent: accent
                        )
                    }
                }

                // Crisp architectural solve stamp wave (flat ink/accent frame, zero glow)
                if let stampPhase {
                    drawSolveStamp(
                        context: &context,
                        frame: frameRect,
                        phase: stampPhase,
                        accent: accent
                    )
                }

                // One-time silent 2-finger long-press exit cue in bottom-right corner
                if let hintPhase {
                    drawTwoFingerExitCue(
                        context: &context,
                        theme: theme,
                        frame: frameRect,
                        phase: hintPhase
                    )
                }
            }
            .background(theme.background)
        }
        .modifier(TwoFingerLongPressModifier(minimumPressDuration: 0.75) {
            engine.exitPuzzle()
        })
        .onAppear {
            if engine.isSolved {
                solvedTimestamp = Date()
            }
            if !engine.hasShownExitHint {
                exitHintStartDate = Date()
                engine.markExitHintShown()
            }
        }
        .onChange(of: engine.isSolved) { _, newValue in
            solvedTimestamp = newValue ? Date() : nil
        }
    }

    // MARK: - Co-Op Level 1: Tether (Cobalt)

    private func drawTether(
        context: inout GraphicsContext,
        theme: SwissTheme,
        frame: CGRect,
        center: CGPoint,
        time: TimeInterval,
        uwb: UWBState,
        progress: Double,
        isSolved: Bool,
        isOccluded: Bool,
        accent: Color
    ) {
        let lockFactor = isSolved ? 1.0 : progress
        let dirX = max(-1.0, min(1.0, Double(uwb.direction?.x ?? 0)))
        let distance = Double(uwb.distanceMeters ?? 2.4)
        let distanceError = min(1.0, abs(distance - 1.5) / 1.5)

        let tremorX: CGFloat = isOccluded ? CGFloat(sin(time * 52.0) * 3.5) : 0
        let tremorY: CGFloat = isOccluded ? CGFloat(cos(time * 47.0) * 3.0) : 0

        // Horizontal drafting ruler & center calibration notch
        var ruler = Path()
        ruler.move(to: CGPoint(x: frame.minX + 16, y: center.y))
        ruler.addLine(to: CGPoint(x: frame.maxX - 16, y: center.y))
        for step in -4...4 {
            let x = center.x + CGFloat(step) * (frame.width * 0.10)
            let tickH: CGFloat = step == 0 ? 14 : 6
            ruler.move(to: CGPoint(x: x, y: center.y - tickH))
            ruler.addLine(to: CGPoint(x: x, y: center.y + tickH))
        }
        context.stroke(ruler, with: .color(theme.mutedInk), style: StrokeStyle(lineWidth: 1.0))

        // Split reticle halves pulled along horizontal axis by direction.x
        let edgePull = (1.0 - lockFactor) * dirX * Double(frame.width * 0.30)
        let reticleCenter = CGPoint(x: center.x + CGFloat(edgePull) + tremorX, y: center.y + tremorY)
        let radius = min(frame.width, frame.height) * 0.20
        let splitOffset = CGFloat((1.0 - lockFactor) * (10.0 + distanceError * 34.0))

        let leftCenter = CGPoint(x: reticleCenter.x - splitOffset, y: reticleCenter.y)
        let rightCenter = CGPoint(x: reticleCenter.x + splitOffset, y: reticleCenter.y)

        var leftArc = Path()
        leftArc.addArc(center: leftCenter, radius: radius, startAngle: .radians(.pi * 0.5), endAngle: .radians(.pi * 1.5), clockwise: false)
        var rightArc = Path()
        rightArc.addArc(center: rightCenter, radius: radius, startAngle: .radians(-.pi * 0.5), endAngle: .radians(.pi * 0.5), clockwise: false)

        let strokeColor = isOccluded ? theme.mutedInk : (lockFactor > 0.05 ? accent : theme.ink)
        context.stroke(leftArc, with: .color(strokeColor), style: StrokeStyle(lineWidth: 2.0, lineCap: .butt))
        context.stroke(rightArc, with: .color(strokeColor), style: StrokeStyle(lineWidth: 2.0, lineCap: .butt))

        // Flat matte center lock square & progress ring
        if lockFactor > 0.02 {
            var arc = Path()
            arc.addArc(
                center: reticleCenter,
                radius: radius + 10,
                startAngle: .radians(-.pi * 0.5),
                endAngle: .radians(-.pi * 0.5 + lockFactor * 2.0 * .pi),
                clockwise: false
            )
            context.stroke(arc, with: .color(accent), style: StrokeStyle(lineWidth: 3.0, lineCap: .butt))

            let sqSize = CGFloat(8.0 + lockFactor * 16.0)
            let sqRect = CGRect(x: reticleCenter.x - sqSize * 0.5, y: reticleCenter.y - sqSize * 0.5, width: sqSize, height: sqSize)
            context.fill(Path(sqRect), with: .color(accent))
        }
    }

    // MARK: - Co-Op Level 2: Equivalent Exchange (Ochre)

    private func drawEquivalentExchange(
        context: inout GraphicsContext,
        theme: SwissTheme,
        frame: CGRect,
        center: CGPoint,
        role: PlayerRole,
        alphaTelemetry: TelemetryPacket,
        betaTelemetry: TelemetryPacket,
        progress: Double,
        isSolved: Bool,
        accent: Color
    ) {
        let lockFactor = isSolved ? 1.0 : progress
        let colWidth = min(frame.width * 0.26, 86)
        let colHeight = frame.height * 0.56

        switch role {
        case .alpha:
            let brightness = clamp01(Double(alphaTelemetry.screenBrightness))
            let isCharging = alphaTelemetry.isCharging
            let colRect = CGRect(
                x: center.x - colWidth * 0.5,
                y: center.y - colHeight * 0.5,
                width: colWidth,
                height: colHeight
            )

            // Brightness flat ochre fill climbing from bottom
            let fillH = colHeight * CGFloat(brightness)
            let fillRect = CGRect(x: colRect.minX, y: colRect.maxY - fillH, width: colWidth, height: fillH)
            context.fill(Path(fillRect), with: .color(accent))

            // 85% target threshold tick line
            let targetY = colRect.maxY - colHeight * 0.85
            var targetLine = Path()
            targetLine.move(to: CGPoint(x: colRect.minX - 14, y: targetY))
            targetLine.addLine(to: CGPoint(x: colRect.maxX + 14, y: targetY))
            context.stroke(targetLine, with: .color(theme.ink), style: StrokeStyle(lineWidth: 1.5))

            // Crisp 1pt sharp column frame
            context.stroke(Path(colRect), with: .color(theme.ink), style: StrokeStyle(lineWidth: 1.5))

            // Charging indicator bars flanking column
            if isCharging {
                let barOffset: CGFloat = 18
                for sign in [-1.0, 1.0] {
                    let bx = sign < 0 ? colRect.minX - barOffset - 4 : colRect.maxX + barOffset
                    let barRect = CGRect(x: bx, y: colRect.minY, width: 4, height: colHeight)
                    context.fill(Path(barRect), with: .color(accent))
                }
            }

            // Progress top cap fill
            if lockFactor > 0.01 {
                let capRect = CGRect(x: colRect.minX, y: colRect.minY - 12, width: colWidth * CGFloat(lockFactor), height: 6)
                context.fill(Path(capRect), with: .color(theme.ink))
            }

        case .beta:
            let brightness = clamp01(Double(betaTelemetry.screenBrightness))
            let isLowPower = betaTelemetry.isLowPowerMode
            let colRect = CGRect(
                x: center.x - colWidth * 0.5,
                y: center.y - colHeight * 0.5 - 20,
                width: colWidth,
                height: colHeight
            )

            // Current brightness fill
            let brightH = colHeight * CGFloat(brightness)
            let brightRect = CGRect(x: colRect.minX, y: colRect.maxY - brightH, width: colWidth, height: brightH)
            context.fill(Path(brightRect), with: .color(theme.ink.opacity(0.22)))

            // 15% target tick line
            let targetY = colRect.maxY - colHeight * 0.15
            var targetLine = Path()
            targetLine.move(to: CGPoint(x: colRect.minX - 14, y: targetY))
            targetLine.addLine(to: CGPoint(x: colRect.maxX + 14, y: targetY))
            context.stroke(targetLine, with: .color(accent), style: StrokeStyle(lineWidth: 1.5))

            // Progress flat ochre fill
            if lockFactor > 0.01 {
                let pH = colHeight * CGFloat(lockFactor)
                context.fill(
                    Path(CGRect(x: colRect.minX, y: colRect.maxY - pH, width: colWidth, height: pH)),
                    with: .color(accent)
                )
            }

            context.stroke(Path(colRect), with: .color(theme.ink), style: StrokeStyle(lineWidth: 1.5))

            // Sharp bottom inverted triangle (solid ochre when Low Power Mode is active)
            let triTopY = colRect.maxY + 20
            let triHalf = colWidth * 0.36
            let triH: CGFloat = 28
            var triangle = Path()
            triangle.move(to: CGPoint(x: center.x - triHalf, y: triTopY))
            triangle.addLine(to: CGPoint(x: center.x + triHalf, y: triTopY))
            triangle.addLine(to: CGPoint(x: center.x, y: triTopY + triH))
            triangle.closeSubpath()

            if isLowPower {
                context.fill(triangle, with: .color(accent))
            }
            context.stroke(triangle, with: .color(theme.ink), style: StrokeStyle(lineWidth: 1.5, lineJoin: .miter))
        }
    }

    // MARK: - Co-Op Level 3: Blind and Loud (Vermilion)

    private func drawBlindAndLoud(
        context: inout GraphicsContext,
        theme: SwissTheme,
        frame: CGRect,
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
            let radius = min(frame.width, frame.height) * 0.22
            let isTotality = alphaTelemetry.isProximityCovered && alphaTelemetry.isFaceDown
            let align = isTotality ? 1.0 : ((alphaTelemetry.isProximityCovered ? 0.5 : 0.0) + (alphaTelemetry.isFaceDown ? 0.5 : 0.0))

            // Outer vermilion ring
            let ringRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
            context.stroke(Path(ellipseIn: ringRect), with: .color(accent), style: StrokeStyle(lineWidth: 2.5))

            // Flat ink occulting disc sliding into totality
            let offset = CGFloat(1.0 - max(align, lockFactor)) * radius * 0.72
            let occultCenter = CGPoint(x: center.x + offset, y: center.y - offset * 0.4)
            let occultRect = CGRect(
                x: occultCenter.x - radius * 0.92,
                y: occultCenter.y - radius * 0.92,
                width: radius * 1.84,
                height: radius * 1.84
            )
            context.fill(Path(ellipseIn: occultRect), with: .color(theme.ink))

            if lockFactor > 0.02 {
                var progressArc = Path()
                progressArc.addArc(
                    center: center,
                    radius: radius + 10,
                    startAngle: .radians(-.pi * 0.5),
                    endAngle: .radians(-.pi * 0.5 + lockFactor * 2.0 * .pi),
                    clockwise: false
                )
                context.stroke(progressArc, with: .color(accent), style: StrokeStyle(lineWidth: 3.0, lineCap: .butt))
            }

        case .beta:
            let normalizedMic = clamp01((Double(betaTelemetry.micDecibels) + 60.0) / 60.0)
            let diamondRadius = min(frame.width, frame.height) * 0.16
            let maxArcRadius = min(frame.width, frame.height) * 0.44

            // Expanding crisp ink/vermilion acoustic arcs clipped to drafting sheet
            context.drawLayer { layer in
                layer.clip(to: Path(frame))
                let arcCount = 5
                let speed = 0.35 + normalizedMic * 1.05
                for ring in 0..<arcCount {
                    let raw = (time * speed + Double(ring) / Double(arcCount)).truncatingRemainder(dividingBy: 1.0)
                    let phase = raw < 0 ? raw + 1.0 : raw
                    let r = diamondRadius * 1.2 + CGFloat(phase) * (maxArcRadius - diamondRadius) * CGFloat(0.35 + normalizedMic * 0.65)
                    let alpha = (1.0 - phase) * (0.25 + normalizedMic * 0.75)

                    for side in 0..<4 {
                        let baseAngle = Double(side) * (.pi * 0.5)
                        var arc = Path()
                        arc.addArc(
                            center: center,
                            radius: r,
                            startAngle: .radians(baseAngle - 0.52),
                            endAngle: .radians(baseAngle + 0.52),
                            clockwise: false
                        )
                        layer.stroke(
                            arc,
                            with: .color(normalizedMic >= 0.70 ? accent.opacity(alpha) : theme.ink.opacity(alpha)),
                            style: StrokeStyle(lineWidth: 1.5, lineCap: .butt)
                        )
                    }
                }
            }

            // Sharp center diamond
            var diamond = Path()
            diamond.move(to: CGPoint(x: center.x, y: center.y - diamondRadius))
            diamond.addLine(to: CGPoint(x: center.x + diamondRadius, y: center.y))
            diamond.addLine(to: CGPoint(x: center.x, y: center.y + diamondRadius))
            diamond.addLine(to: CGPoint(x: center.x - diamondRadius, y: center.y))
            diamond.closeSubpath()

            if lockFactor > 0.01 {
                let r = diamondRadius * CGFloat(lockFactor)
                var inner = Path()
                inner.move(to: CGPoint(x: center.x, y: center.y - r))
                inner.addLine(to: CGPoint(x: center.x + r, y: center.y))
                inner.addLine(to: CGPoint(x: center.x, y: center.y + r))
                inner.addLine(to: CGPoint(x: center.x - r, y: center.y))
                inner.closeSubpath()
                context.fill(inner, with: .color(accent))
            }
            context.stroke(diamond, with: .color(theme.ink), style: StrokeStyle(lineWidth: 2.0, lineJoin: .miter))
        }
    }

    // MARK: - Solo Level 1: Contrast (Ochre — Independent Brightness & Volume Calibration Bars)

    private func drawSoloContrast(
        context: inout GraphicsContext,
        theme: SwissTheme,
        frame: CGRect,
        center: CGPoint,
        telemetry: TelemetryPacket,
        progress: Double,
        isSolved: Bool,
        accent: Color
    ) {
        let lockFactor = isSolved ? 1.0 : progress
        let brightness = clamp01(Double(telemetry.screenBrightness))
        let volume = clamp01(Double(telemetry.outputVolume))
        let isBrightnessMet = telemetry.screenBrightness <= 0.15
        let isVolumeMet = telemetry.outputVolume >= 0.85

        let barWidth = min(frame.width * 0.18, 56)
        let barHeight = frame.height * 0.56
        let topY = center.y - barHeight * 0.5
        let halfGap = min(frame.width * 0.14, 48)

        let leftRect = CGRect(x: center.x - halfGap - barWidth, y: topY, width: barWidth, height: barHeight)
        let rightRect = CGRect(x: center.x + halfGap, y: topY, width: barWidth, height: barHeight)

        // Draw precision calibration ruler ticks alongside both bars
        var rulerTicks = Path()
        for step in 0...10 {
            let y = topY + barHeight * CGFloat(1.0 - Double(step) / 10.0)
            let tickLen: CGFloat = step.isMultiple(of: 5) ? 9 : 5
            rulerTicks.move(to: CGPoint(x: leftRect.minX - tickLen - 3, y: y))
            rulerTicks.addLine(to: CGPoint(x: leftRect.minX - 3, y: y))
            rulerTicks.move(to: CGPoint(x: rightRect.maxX + 3, y: y))
            rulerTicks.addLine(to: CGPoint(x: rightRect.maxX + tickLen + 3, y: y))
        }
        context.stroke(rulerTicks, with: .color(theme.mutedInk), style: StrokeStyle(lineWidth: 1.0))

        // Left Bar: Live Screen Brightness (target zone <= 15% at bottom)
        let leftTargetZoneH = barHeight * 0.15
        let leftTargetRect = CGRect(
            x: leftRect.minX,
            y: leftRect.maxY - leftTargetZoneH,
            width: barWidth,
            height: leftTargetZoneH
        )
        theme.drawDiagonalHatch(context: &context, rect: leftTargetRect, spacing: 6)

        let brightFillH = barHeight * CGFloat(brightness)
        if brightFillH > 0.5 {
            let brightFillRect = CGRect(
                x: leftRect.minX,
                y: leftRect.maxY - brightFillH,
                width: barWidth,
                height: brightFillH
            )
            context.fill(Path(brightFillRect), with: .color(isBrightnessMet ? accent : theme.ink.opacity(0.75)))
        }
        context.stroke(Path(leftRect), with: .color(theme.ink), style: StrokeStyle(lineWidth: 1.5))

        // Left target notch at 15%
        let leftTargetY = leftRect.maxY - leftTargetZoneH
        var leftNotch = Path()
        leftNotch.move(to: CGPoint(x: leftRect.minX - 10, y: leftTargetY))
        leftNotch.addLine(to: CGPoint(x: leftRect.maxX + 10, y: leftTargetY))
        context.stroke(leftNotch, with: .color(accent), style: StrokeStyle(lineWidth: 2.0))

        // Minimalist sun/dot icon below left bar (hollow circle = dim target)
        let leftIconCenter = CGPoint(x: leftRect.midX, y: leftRect.maxY + 22)
        context.stroke(
            Path(ellipseIn: CGRect(x: leftIconCenter.x - 6, y: leftIconCenter.y - 6, width: 12, height: 12)),
            with: .color(isBrightnessMet ? accent : theme.ink),
            style: StrokeStyle(lineWidth: 1.5)
        )

        // Right Bar: Live Output Volume (target zone >= 85% at top)
        let rightTargetZoneH = barHeight * 0.15
        let rightTargetRect = CGRect(
            x: rightRect.minX,
            y: rightRect.minY,
            width: barWidth,
            height: rightTargetZoneH
        )
        theme.drawDiagonalHatch(context: &context, rect: rightTargetRect, spacing: 6)

        let volFillH = barHeight * CGFloat(volume)
        if volFillH > 0.5 {
            let volFillRect = CGRect(
                x: rightRect.minX,
                y: rightRect.maxY - volFillH,
                width: barWidth,
                height: volFillH
            )
            context.fill(Path(volFillRect), with: .color(isVolumeMet ? accent : theme.ink.opacity(0.75)))
        }
        context.stroke(Path(rightRect), with: .color(theme.ink), style: StrokeStyle(lineWidth: 1.5))

        // Right target notch at 85%
        let rightTargetY = rightRect.minY + rightTargetZoneH
        var rightNotch = Path()
        rightNotch.move(to: CGPoint(x: rightRect.minX - 10, y: rightTargetY))
        rightNotch.addLine(to: CGPoint(x: rightRect.maxX + 10, y: rightTargetY))
        context.stroke(rightNotch, with: .color(accent), style: StrokeStyle(lineWidth: 2.0))

        // Minimalist stepped volume bars icon below right bar
        let rightIconCenter = CGPoint(x: rightRect.midX, y: rightRect.maxY + 22)
        for step in 0..<3 {
            let h = CGFloat(5 + step * 4)
            let bx = rightIconCenter.x - 8 + CGFloat(step) * 6
            let bar = CGRect(x: bx, y: rightIconCenter.y + 6 - h, width: 3.5, height: h)
            context.fill(Path(bar), with: .color(isVolumeMet ? accent : theme.ink))
        }

        // Center vertical hold-progress spine between the two calibration bars
        let spineWidth: CGFloat = 6
        let spineRect = CGRect(x: center.x - spineWidth * 0.5, y: topY, width: spineWidth, height: barHeight)
        context.stroke(Path(spineRect), with: .color(theme.hairline), style: StrokeStyle(lineWidth: 1.0))
        if lockFactor > 0.01 {
            let fillH = barHeight * CGFloat(lockFactor)
            let fillRect = CGRect(x: spineRect.minX, y: spineRect.maxY - fillH, width: spineWidth, height: fillH)
            context.fill(Path(fillRect), with: .color(accent))
        }
    }

    // MARK: - Solo Level 2: Stillness (Vermilion — Contracting Eclipse)

    private func drawSoloStillness(
        context: inout GraphicsContext,
        theme: SwissTheme,
        frame: CGRect,
        center: CGPoint,
        time: TimeInterval,
        telemetry: TelemetryPacket,
        progress: Double,
        isSolved: Bool,
        accent: Color
    ) {
        let lockFactor = isSolved ? 1.0 : progress
        let baseRadius = min(frame.width, frame.height) * 0.21
        let accelNorm = clamp01(telemetry.userAccelerationMagnitude / 0.30)
        let stillness = 1.0 - accelNorm
        let isCovered = telemetry.isProximityCovered && telemetry.isFaceDown

        // Contracting motion frame: expands and jitters with motion, locks onto inner ring when still
        let expansion = CGFloat((1.0 - stillness) * 54.0 * (1.0 - lockFactor * 0.7))
        let jitterX = CGFloat(sin(time * 26.0) * accelNorm * 6.0)
        let jitterY = CGFloat(cos(time * 21.0) * accelNorm * 6.0)
        let motionRadius = baseRadius + 8 + expansion
        let motionRect = CGRect(
            x: center.x + jitterX - motionRadius,
            y: center.y + jitterY - motionRadius,
            width: motionRadius * 2,
            height: motionRadius * 2
        )
        context.stroke(
            Path(ellipseIn: motionRect),
            with: .color(accelNorm > 0.20 ? theme.mutedInk : accent),
            style: StrokeStyle(lineWidth: 1.5, dash: accelNorm > 0.12 ? [6, 6] : [])
        )

        // Core eclipse ring
        let ringRect = CGRect(x: center.x - baseRadius, y: center.y - baseRadius, width: baseRadius * 2, height: baseRadius * 2)
        context.stroke(Path(ellipseIn: ringRect), with: .color(theme.ink), style: StrokeStyle(lineWidth: 2.0))

        // Flat ink occulting disc centering when covered & face-down
        let align = isCovered ? 1.0 : ((telemetry.isProximityCovered ? 0.5 : 0.0) + (telemetry.isFaceDown ? 0.5 : 0.0))
        let offset = CGFloat(1.0 - align) * baseRadius * 0.62
        let occultCenter = CGPoint(x: center.x + offset, y: center.y - offset * 0.45)
        let occultRect = CGRect(
            x: occultCenter.x - baseRadius * 0.90,
            y: occultCenter.y - baseRadius * 0.90,
            width: baseRadius * 1.80,
            height: baseRadius * 1.80
        )
        context.fill(Path(ellipseIn: occultRect), with: .color(theme.ink))

        // Progress calibration arc
        if lockFactor > 0.02 {
            var arc = Path()
            arc.addArc(
                center: center,
                radius: baseRadius + 8,
                startAngle: .radians(-.pi * 0.5),
                endAngle: .radians(-.pi * 0.5 + lockFactor * 2.0 * .pi),
                clockwise: false
            )
            context.stroke(arc, with: .color(accent), style: StrokeStyle(lineWidth: 3.5, lineCap: .butt))
        }
    }

    // MARK: - Solo Level 3: Polarity (Pine — Magnetic Dipole Field Lines)

    private func drawSoloPolarity(
        context: inout GraphicsContext,
        theme: SwissTheme,
        frame: CGRect,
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

        let poleOffset = min(frame.height * 0.24, 160) * CGFloat(1.0 - intensity * 0.26)
        let topPole = CGPoint(x: center.x, y: center.y - poleOffset)
        let bottomPole = CGPoint(x: center.x, y: center.y + poleOffset)

        // Vertical dipole axis
        var axis = Path()
        axis.move(to: topPole)
        axis.addLine(to: bottomPole)
        context.stroke(axis, with: .color(theme.mutedInk), style: StrokeStyle(lineWidth: 1.0))

        // Symmetric dipole field curves bending inward as uT rises
        let curveCount = 5
        for side in [-1.0, 1.0] {
            for idx in 1...curveCount {
                let spread = CGFloat(idx) * min(frame.width * 0.095, 34)
                let pinch = CGFloat(1.0 - intensity * 0.58)
                let wave = CGFloat(sin(time * (1.8 + intensity * 2.5) + Double(idx)) * (1.0 - lockFactor) * 3.0)
                let controlX = center.x + CGFloat(side) * (spread * pinch + wave)

                var curve = Path()
                curve.move(to: topPole)
                curve.addCurve(
                    to: bottomPole,
                    control1: CGPoint(x: controlX, y: center.y - poleOffset * 0.55),
                    control2: CGPoint(x: controlX, y: center.y + poleOffset * 0.55)
                )

                let lineColor = fieldNorm >= 0.99 || lockFactor > 0.05 ? accent : theme.ink.opacity(0.65)
                context.stroke(curve, with: .color(lineColor), style: StrokeStyle(lineWidth: 1.4, lineCap: .butt))
            }
        }

        // Sharp pole registration squares
        for pole in [topPole, bottomPole] {
            context.fill(Path(CGRect(x: pole.x - 3.5, y: pole.y - 3.5, width: 7, height: 7)), with: .color(theme.ink))
        }

        // Center flat diamond core filling as progress -> 1.0
        let coreRadius = min(frame.width, frame.height) * CGFloat(0.11 + lockFactor * 0.03)
        var diamond = Path()
        diamond.move(to: CGPoint(x: center.x, y: center.y - coreRadius))
        diamond.addLine(to: CGPoint(x: center.x + coreRadius, y: center.y))
        diamond.addLine(to: CGPoint(x: center.x, y: center.y + coreRadius))
        diamond.addLine(to: CGPoint(x: center.x - coreRadius, y: center.y))
        diamond.closeSubpath()

        if lockFactor > 0.01 {
            let innerR = coreRadius * CGFloat(lockFactor)
            var inner = Path()
            inner.move(to: CGPoint(x: center.x, y: center.y - innerR))
            inner.addLine(to: CGPoint(x: center.x + innerR, y: center.y))
            inner.addLine(to: CGPoint(x: center.x, y: center.y + innerR))
            inner.addLine(to: CGPoint(x: center.x - innerR, y: center.y))
            inner.closeSubpath()
            context.fill(inner, with: .color(accent))
        }
        context.stroke(diamond, with: .color(theme.ink), style: StrokeStyle(lineWidth: 2.0, lineJoin: .miter))
    }

    // MARK: - Default Plugin Fallback Renderer

    private func drawDefaultPlugin(
        context: inout GraphicsContext,
        theme: SwissTheme,
        frame: CGRect,
        center: CGPoint,
        progress: Double,
        closeness: Double,
        isSolved: Bool,
        accent: Color
    ) {
        let lockFactor = isSolved ? 1.0 : progress
        let radius = min(frame.width, frame.height) * 0.22

        let trackRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        context.stroke(Path(ellipseIn: trackRect), with: .color(theme.mutedInk), style: StrokeStyle(lineWidth: 1.5))

        if lockFactor > 0.01 {
            var arc = Path()
            arc.addArc(
                center: center,
                radius: radius,
                startAngle: .radians(-.pi * 0.5),
                endAngle: .radians(-.pi * 0.5 + lockFactor * 2.0 * .pi),
                clockwise: false
            )
            context.stroke(arc, with: .color(accent), style: StrokeStyle(lineWidth: 3.5, lineCap: .butt))
        }

        let boxSize = radius * CGFloat(0.65 + closeness * 0.2)
        let boxRect = CGRect(x: center.x - boxSize * 0.5, y: center.y - boxSize * 0.5, width: boxSize, height: boxSize)
        if lockFactor > 0.01 {
            context.fill(Path(boxRect), with: .color(accent.opacity(lockFactor)))
        }
        context.stroke(Path(boxRect), with: .color(theme.ink), style: StrokeStyle(lineWidth: 1.5))
    }

    // MARK: - Solve Stamp & One-Time Exit Gesture Cue

    private func solveStampPhase(now: Date, isSolved: Bool) -> Double? {
        guard isSolved, let solvedTimestamp else { return nil }
        let elapsed = now.timeIntervalSince(solvedTimestamp)
        guard elapsed >= 0, elapsed <= 0.9 else { return nil }
        return min(1.0, elapsed / 0.9)
    }

    private func drawSolveStamp(
        context: inout GraphicsContext,
        frame: CGRect,
        phase: Double,
        accent: Color
    ) {
        let inset = CGFloat(phase * 18.0)
        let alpha = 1.0 - phase
        context.stroke(
            Path(frame.insetBy(dx: inset, dy: inset)),
            with: .color(accent.opacity(alpha)),
            style: StrokeStyle(lineWidth: CGFloat(4.0 * (1.0 - phase * 0.6)))
        )
    }

    private func exitHintPhase(now: Date) -> Double? {
        guard let exitHintStartDate else { return nil }
        let elapsed = now.timeIntervalSince(exitHintStartDate)
        guard elapsed >= 0, elapsed <= 2.5 else { return nil }
        return elapsed / 2.5
    }

    /// Minimalist two-finger concentric ink touch-rings in the bottom-right corner
    /// pulsing and filling over 2.5s to visually hint the 2-finger long-press exit gesture.
    private func drawTwoFingerExitCue(
        context: inout GraphicsContext,
        theme: SwissTheme,
        frame: CGRect,
        phase: Double
    ) {
        let fadeIn = min(1.0, phase * 5.0)
        let fadeOut = phase > 0.78 ? max(0.0, (1.0 - phase) / 0.22) : 1.0
        let alpha = fadeIn * fadeOut
        guard alpha > 0.01 else { return }

        let fillProgress = min(1.0, phase / 0.78)
        let centers = [
            CGPoint(x: frame.maxX - 46, y: frame.maxY - 26),
            CGPoint(x: frame.maxX - 24, y: frame.maxY - 38)
        ]

        for pt in centers {
            let outerR: CGFloat = 11
            let outerRect = CGRect(x: pt.x - outerR, y: pt.y - outerR, width: outerR * 2, height: outerR * 2)
            context.stroke(
                Path(ellipseIn: outerRect),
                with: .color(theme.ink.opacity(alpha * 0.55)),
                style: StrokeStyle(lineWidth: 1.0)
            )

            var fillArc = Path()
            fillArc.addArc(
                center: pt,
                radius: outerR,
                startAngle: .radians(-.pi * 0.5),
                endAngle: .radians(-.pi * 0.5 + fillProgress * 2.0 * .pi),
                clockwise: false
            )
            context.stroke(
                fillArc,
                with: .color(theme.ink.opacity(alpha)),
                style: StrokeStyle(lineWidth: 2.0, lineCap: .butt)
            )

            let innerR: CGFloat = 3.5
            let innerRect = CGRect(x: pt.x - innerR, y: pt.y - innerR, width: innerR * 2, height: innerR * 2)
            context.fill(Path(ellipseIn: innerRect), with: .color(theme.ink.opacity(alpha * 0.85)))
        }
    }

    private func clamp01(_ value: Double) -> Double {
        max(0.0, min(1.0, value))
    }
}
