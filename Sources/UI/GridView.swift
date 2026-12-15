import SwiftUI

struct GridView: View {
    let engine: PuzzleEngine
    var onOpenPairing: (() -> Void)? = nil

    @Environment(\.colorScheme) private var colorScheme
    @State private var localHoveredID: String?
    @State private var lockedSpikeTimestamp: Date?

    var body: some View {
        let theme = SwissTheme(colorScheme: colorScheme)
        let coopPuzzles = PuzzleRegistry.coopPuzzles
        let soloPuzzles = PuzzleRegistry.soloPuzzles

        GeometryReader { proxy in
            let layout = GridLayout(
                size: proxy.size,
                coopCount: coopPuzzles.count,
                soloCount: soloPuzzles.count
            )

            TimelineView(.animation) { timeline in
                let now = timeline.date
                let time = now.timeIntervalSinceReferenceDate
                let spikeStrength = lockedSpikeStrength(now: now)

                Canvas { context, _ in
                    // Background drafting grid & outer frame
                    theme.drawDraftingGrid(context: &context, rect: layout.outerFrame, step: 24)
                    context.stroke(
                        Path(layout.outerFrame),
                        with: .color(theme.cellBorder),
                        style: StrokeStyle(lineWidth: 1.0)
                    )
                    theme.drawRegistrationCrosshairs(context: &context, rect: layout.outerFrame, arm: 7)

                    // Upper section: 2-Player Co-op wide stacked cells
                    for (index, puzzle) in coopPuzzles.enumerated() where index < layout.coopRects.count {
                        drawCoopCell(
                            context: &context,
                            theme: theme,
                            puzzle: puzzle,
                            rect: layout.coopRects[index],
                            time: time,
                            isSolved: engine.solvedIDs.contains(puzzle.id),
                            isPlayable: engine.canPlay(puzzle),
                            isPartnerHovering: engine.partnerHoveredPuzzleID == puzzle.id,
                            isLocalHovering: localHoveredID == puzzle.id
                        )
                    }

                    // Middle-lower row: 1-Player Solo square cells
                    for (index, puzzle) in soloPuzzles.enumerated() where index < layout.soloRects.count {
                        drawSoloCell(
                            context: &context,
                            theme: theme,
                            puzzle: puzzle,
                            rect: layout.soloRects[index],
                            isSolved: engine.solvedIDs.contains(puzzle.id),
                            isPlayable: engine.canPlay(puzzle),
                            isLocalHovering: localHoveredID == puzzle.id
                        )
                    }

                    // Bottom strip: Live Seismograph Pairing Bar
                    drawSeismographStrip(
                        context: &context,
                        theme: theme,
                        rect: layout.seismographRect,
                        state: engine.connectionState,
                        time: time,
                        spikeStrength: spikeStrength
                    )
                }
                .background(theme.background)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0, coordinateSpace: .local)
                        .onChanged { value in
                            let hit = hitPuzzle(
                                at: value.location,
                                layout: layout,
                                coopPuzzles: coopPuzzles,
                                soloPuzzles: soloPuzzles
                            )
                            let nextID = hit.flatMap { engine.canPlay($0) ? $0.id : nil }
                            if localHoveredID != nextID {
                                localHoveredID = nextID
                                if let hit, hit.mode == .coop, engine.canPlay(hit) {
                                    engine.hoverPuzzle(nextID)
                                } else {
                                    engine.hoverPuzzle(nil)
                                }
                            }
                        }
                        .onEnded { value in
                            localHoveredID = nil
                            engine.hoverPuzzle(nil)

                            if layout.seismographRect.contains(value.location) {
                                onOpenPairing?()
                                return
                            }

                            if let puzzle = hitPuzzle(
                                at: value.location,
                                layout: layout,
                                coopPuzzles: coopPuzzles,
                                soloPuzzles: soloPuzzles
                            ) {
                                if engine.canPlay(puzzle) {
                                    engine.enterPuzzle(puzzle.id)
                                } else if puzzle.mode == .coop {
                                    engine.triggerLockedFeedback()
                                    lockedSpikeTimestamp = Date()
                                }
                            }
                        }
                )
            }
        }
        .background(theme.background)
        .ignoresSafeArea()
    }

    // MARK: - Layout Engine

    private struct GridLayout {
        let outerFrame: CGRect
        let coopRects: [CGRect]
        let soloRects: [CGRect]
        let seismographRect: CGRect

        init(size: CGSize, coopCount: Int, soloCount: Int) {
            let sideMargin: CGFloat = 20
            let topMargin: CGFloat = max(48, size.height * 0.065)
            let bottomMargin: CGFloat = max(32, size.height * 0.045)
            let gap: CGFloat = 12

            let frameWidth = max(0, size.width - sideMargin * 2)
            let frameHeight = max(0, size.height - topMargin - bottomMargin)
            let outer = CGRect(x: sideMargin, y: topMargin, width: frameWidth, height: frameHeight)
            self.outerFrame = outer

            let inner = outer.insetBy(dx: 12, dy: 12)
            let seismoHeight: CGFloat = min(74, max(56, inner.height * 0.105))
            let soloCellSize: CGFloat = soloCount > 0
                ? min((inner.width - gap * CGFloat(max(soloCount - 1, 0))) / CGFloat(soloCount), inner.height * 0.175)
                : 0

            let sectionGap: CGFloat = 16
            let coopTotalHeight = max(
                0,
                inner.height - seismoHeight - soloCellSize - sectionGap * 2
            )

            // Upper 2-player co-op wide stacked cells
            var coops: [CGRect] = []
            if coopCount > 0 {
                let rowHeight = max(0, (coopTotalHeight - gap * CGFloat(coopCount - 1)) / CGFloat(coopCount))
                for idx in 0..<coopCount {
                    let y = inner.minY + CGFloat(idx) * (rowHeight + gap)
                    coops.append(CGRect(x: inner.minX, y: y, width: inner.width, height: rowHeight))
                }
            }
            self.coopRects = coops

            // Middle-lower 1-player solo compact horizontal row
            var solos: [CGRect] = []
            let soloY = inner.minY + coopTotalHeight + sectionGap
            if soloCount > 0 {
                let totalSoloWidth = soloCellSize * CGFloat(soloCount) + gap * CGFloat(soloCount - 1)
                let startX = inner.midX - totalSoloWidth * 0.5
                for idx in 0..<soloCount {
                    let x = startX + CGFloat(idx) * (soloCellSize + gap)
                    solos.append(CGRect(x: x, y: soloY, width: soloCellSize, height: soloCellSize))
                }
            }
            self.soloRects = solos

            // Bottom full-width live seismograph strip
            let seismoY = inner.maxY - seismoHeight
            self.seismographRect = CGRect(x: inner.minX, y: seismoY, width: inner.width, height: seismoHeight)
        }
    }

    private func hitPuzzle(
        at point: CGPoint,
        layout: GridLayout,
        coopPuzzles: [any CoopPuzzle],
        soloPuzzles: [any CoopPuzzle]
    ) -> (any CoopPuzzle)? {
        for (index, puzzle) in coopPuzzles.enumerated() where index < layout.coopRects.count {
            if layout.coopRects[index].contains(point) {
                return puzzle
            }
        }
        for (index, puzzle) in soloPuzzles.enumerated() where index < layout.soloRects.count {
            if layout.soloRects[index].contains(point) {
                return puzzle
            }
        }
        return nil
    }

    private func lockedSpikeStrength(now: Date) -> Double {
        guard let lockedSpikeTimestamp else { return 0.0 }
        let elapsed = now.timeIntervalSince(lockedSpikeTimestamp)
        guard elapsed >= 0, elapsed <= 0.75 else { return 0.0 }
        return pow(1.0 - elapsed / 0.75, 2.0)
    }

    // MARK: - Cell Renderers

    private func drawCoopCell(
        context: inout GraphicsContext,
        theme: SwissTheme,
        puzzle: any CoopPuzzle,
        rect: CGRect,
        time: TimeInterval,
        isSolved: Bool,
        isPlayable: Bool,
        isPartnerHovering: Bool,
        isLocalHovering: Bool
    ) {
        let accent = SwissTheme.accent(for: puzzle.id, fallback: puzzle.accentColor)
        let center = CGPoint(x: rect.midX, y: rect.midY)

        // Cell background fill (subtle paper contrast on local press)
        if isLocalHovering && isPlayable {
            context.fill(Path(rect), with: .color(theme.ink.opacity(0.05)))
        } else {
            context.fill(Path(rect), with: .color(theme.background))
        }

        // Diagonal drafting hatch when locked / disconnected
        if !isPlayable {
            theme.drawDiagonalHatch(context: &context, rect: rect, spacing: 11)
        }

        // Internal horizontal & vertical center drafting guide lines
        var guides = Path()
        guides.move(to: CGPoint(x: rect.minX, y: center.y))
        guides.addLine(to: CGPoint(x: rect.maxX, y: center.y))
        guides.move(to: CGPoint(x: center.x, y: rect.minY))
        guides.addLine(to: CGPoint(x: center.x, y: rect.maxY))
        context.stroke(guides, with: .color(theme.hairline), style: StrokeStyle(lineWidth: 0.75))

        // Crisp 1pt sharp border
        context.stroke(
            Path(rect),
            with: .color(isPlayable ? theme.cellBorder : theme.mutedInk),
            style: StrokeStyle(lineWidth: isLocalHovering && isPlayable ? 2.0 : 1.0)
        )

        // Solid corner index square
        let indexSize: CGFloat = 7
        let indexRect = CGRect(
            x: rect.minX + 8,
            y: rect.minY + 8,
            width: indexSize,
            height: indexSize
        )
        context.fill(Path(indexRect), with: .color(isPlayable ? accent : accent.opacity(0.35)))

        // Partner hover crisp inner registration frame pulse
        if isPartnerHovering && isPlayable {
            let phase = (time * 1.4).truncatingRemainder(dividingBy: 1.0)
            let inset = CGFloat(3.0 + phase * 6.0)
            context.stroke(
                Path(rect.insetBy(dx: inset, dy: inset)),
                with: .color(accent.opacity(1.0 - phase)),
                style: StrokeStyle(lineWidth: 1.5)
            )
        }

        // Twin interlocking ink circles (2-player motif)
        let circleRadius = min(rect.height * 0.30, 32)
        let overlapOffset = circleRadius * 0.56
        let leftCenter = CGPoint(x: center.x - overlapOffset, y: center.y)
        let rightCenter = CGPoint(x: center.x + overlapOffset, y: center.y)
        let leftCircle = Path(ellipseIn: CGRect(
            x: leftCenter.x - circleRadius,
            y: leftCenter.y - circleRadius,
            width: circleRadius * 2,
            height: circleRadius * 2
        ))
        let rightCircle = Path(ellipseIn: CGRect(
            x: rightCenter.x - circleRadius,
            y: rightCenter.y - circleRadius,
            width: circleRadius * 2,
            height: circleRadius * 2
        ))

        // When solved, fill the overlapping vesica/lens region with flat matte Bauhaus accent
        if isSolved {
            context.drawLayer { layer in
                layer.clip(to: leftCircle)
                layer.fill(rightCircle, with: .color(isPlayable ? accent : accent.opacity(0.45)))
            }
        }

        let strokeColor = isPlayable ? theme.ink : theme.mutedInk
        context.stroke(leftCircle, with: .color(strokeColor), style: StrokeStyle(lineWidth: 1.5))
        context.stroke(rightCircle, with: .color(strokeColor), style: StrokeStyle(lineWidth: 1.5))
    }

    private func drawSoloCell(
        context: inout GraphicsContext,
        theme: SwissTheme,
        puzzle: any CoopPuzzle,
        rect: CGRect,
        isSolved: Bool,
        isPlayable: Bool,
        isLocalHovering: Bool
    ) {
        let accent = SwissTheme.accent(for: puzzle.id, fallback: puzzle.accentColor)
        let center = CGPoint(x: rect.midX, y: rect.midY)

        context.fill(
            Path(rect),
            with: .color(isLocalHovering ? theme.ink.opacity(0.06) : theme.background)
        )

        // Internal subtle crosshair
        var guides = Path()
        guides.move(to: CGPoint(x: rect.minX, y: center.y))
        guides.addLine(to: CGPoint(x: rect.maxX, y: center.y))
        guides.move(to: CGPoint(x: center.x, y: rect.minY))
        guides.addLine(to: CGPoint(x: center.x, y: rect.maxY))
        context.stroke(guides, with: .color(theme.hairline), style: StrokeStyle(lineWidth: 0.5))

        // 1pt sharp border
        context.stroke(
            Path(rect),
            with: .color(isPlayable ? theme.cellBorder : theme.mutedInk),
            style: StrokeStyle(lineWidth: isLocalHovering ? 2.0 : 1.0)
        )

        // Small solid corner index square
        let indexSize: CGFloat = 5.5
        context.fill(
            Path(CGRect(x: rect.minX + 6, y: rect.minY + 6, width: indexSize, height: indexSize)),
            with: .color(accent)
        )

        // Single Bauhaus glyph (square, circle, diamond)
        let glyphRadius = min(rect.width, rect.height) * 0.24
        let glyphPath = soloGlyphPath(for: puzzle.id, center: center, radius: glyphRadius)

        if isSolved {
            context.fill(glyphPath, with: .color(accent))
            context.stroke(glyphPath, with: .color(theme.ink), style: StrokeStyle(lineWidth: 1.25, lineJoin: .miter))
        } else {
            context.stroke(glyphPath, with: .color(theme.ink), style: StrokeStyle(lineWidth: 1.6, lineJoin: .miter))
        }
    }

    private func soloGlyphPath(for id: String, center: CGPoint, radius: CGFloat) -> Path {
        switch id {
        case "solo-contrast":
            return Path(CGRect(
                x: center.x - radius,
                y: center.y - radius,
                width: radius * 2,
                height: radius * 2
            ))
        case "solo-stillness":
            return Path(ellipseIn: CGRect(
                x: center.x - radius,
                y: center.y - radius,
                width: radius * 2,
                height: radius * 2
            ))
        case "solo-polarity":
            var diamond = Path()
            diamond.move(to: CGPoint(x: center.x, y: center.y - radius * 1.15))
            diamond.addLine(to: CGPoint(x: center.x + radius * 1.15, y: center.y))
            diamond.addLine(to: CGPoint(x: center.x, y: center.y + radius * 1.15))
            diamond.addLine(to: CGPoint(x: center.x - radius * 1.15, y: center.y))
            diamond.closeSubpath()
            return diamond
        default:
            return Path(CGRect(
                x: center.x - radius,
                y: center.y - radius,
                width: radius * 2,
                height: radius * 2
            ))
        }
    }

    // MARK: - Live Seismograph Pairing Strip

    private func drawSeismographStrip(
        context: inout GraphicsContext,
        theme: SwissTheme,
        rect: CGRect,
        state: ConnectionState,
        time: TimeInterval,
        spikeStrength: Double
    ) {
        context.fill(Path(rect), with: .color(theme.background))
        context.stroke(Path(rect), with: .color(theme.cellBorder), style: StrokeStyle(lineWidth: 1.0))

        // Baseline hairline
        var baseline = Path()
        baseline.move(to: CGPoint(x: rect.minX, y: rect.midY))
        baseline.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        context.stroke(baseline, with: .color(theme.hairline), style: StrokeStyle(lineWidth: 0.75))

        // Precision ruler ticks along top and bottom edges
        var ticks = Path()
        let tickStep: CGFloat = 12
        var x = rect.minX + tickStep
        var idx = 1
        while x < rect.maxX - 4 {
            let len: CGFloat = idx.isMultiple(of: 4) ? 6.5 : 3.5
            ticks.move(to: CGPoint(x: x, y: rect.minY))
            ticks.addLine(to: CGPoint(x: x, y: rect.minY + len))
            ticks.move(to: CGPoint(x: x, y: rect.maxY))
            ticks.addLine(to: CGPoint(x: x, y: rect.maxY - len))
            x += tickStep
            idx += 1
        }
        context.stroke(ticks, with: .color(theme.mutedInk), style: StrokeStyle(lineWidth: 0.75))

        // Live seismograph waveform
        let baseAmplitude: Double
        let freq: Double
        let speed: Double
        let waveColor: Color
        switch state {
        case .idle, .searching:
            baseAmplitude = 0.14
            freq = 0.045
            speed = 2.4
            waveColor = spikeStrength > 0.05 ? SwissTheme.vermilion : theme.ink
        case .peerDetected:
            baseAmplitude = 0.34
            freq = 0.08
            speed = 4.5
            waveColor = SwissTheme.ochre
        case .connecting:
            baseAmplitude = 0.54
            freq = 0.13
            speed = 7.5
            waveColor = SwissTheme.cobalt
        case .connected:
            baseAmplitude = 0.42
            freq = 0.06
            speed = 3.2
            waveColor = SwissTheme.pine
        }

        let maxAmp = Double(rect.height * 0.34)
        let samples = max(48, Int(rect.width / 2.5))
        var wave = Path()

        for step in 0...samples {
            let t = Double(step) / Double(samples)
            let px = rect.minX + CGFloat(t) * rect.width
            // Window taper near strip edges
            let envelope = sin(t * .pi)
            let primary = sin(Double(px) * freq - time * speed)
            let harmonic = 0.35 * sin(Double(px) * freq * 2.3 + time * speed * 1.4)

            // Sharp damped shock spike in the middle when user taps a locked co-op cell
            let distFromCenter = abs(t - 0.5) * 4.5
            let spike = spikeStrength * exp(-distFromCenter * distFromCenter) * sin(Double(px) * 0.35 - time * 24.0)

            let combined = (primary + harmonic) * baseAmplitude + spike * 0.95
            let py = rect.midY + CGFloat(combined * maxAmp * envelope)

            if step == 0 {
                wave.move(to: CGPoint(x: px, y: py))
            } else {
                wave.addLine(to: CGPoint(x: px, y: py))
            }
        }

        context.stroke(
            wave,
            with: .color(waveColor),
            style: StrokeStyle(lineWidth: 1.5, lineCap: .butt, lineJoin: .miter)
        )
    }
}
