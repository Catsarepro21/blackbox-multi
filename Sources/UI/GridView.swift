import SwiftUI

struct GridView: View {
    let engine: PuzzleEngine
    var onOpenPairing: (() -> Void)? = nil

    @State private var localHoveredID: String?
    @State private var beaconPulseTimestamp: Date?

    private let coopNodeRadius: CGFloat = 35
    private let soloNodeRadius: CGFloat = 23
    private let coopHitRadius: CGFloat = 54
    private let soloHitRadius: CGFloat = 40
    private let beaconHitRadius: CGFloat = 46

    var body: some View {
        let coopPuzzles = PuzzleRegistry.coopPuzzles
        let soloPuzzles = PuzzleRegistry.soloPuzzles

        GeometryReader { proxy in
            let size = proxy.size
            let coopCenters = coopNodeCenters(in: size, count: coopPuzzles.count)
            let soloCenters = soloNodeCenters(in: size, count: soloPuzzles.count)
            let beaconCenter = pairingBeaconCenter(in: size)

            TimelineView(.animation) { timeline in
                let now = timeline.date
                let time = now.timeIntervalSinceReferenceDate
                let beaconPulsePhase = pulsePhase(now: now)

                Canvas { context, canvasSize in
                    // Faint geometric constellation tether lines between co-op nodes
                    drawConstellationLinks(
                        context: &context,
                        centers: coopCenters,
                        isConnected: engine.connectionState == .connected || engine.isSimulatorOverrideEnabled
                    )

                    // Primary 2-player co-op constellation
                    for (index, puzzle) in coopPuzzles.enumerated() where index < coopCenters.count {
                        let center = coopCenters[index]
                        drawNode(
                            context: &context,
                            puzzle: puzzle,
                            index: index,
                            center: center,
                            baseRadius: coopNodeRadius,
                            time: time,
                            isSolved: engine.solvedIDs.contains(puzzle.id),
                            isPlayable: engine.canPlay(puzzle),
                            isPartnerHovering: engine.partnerHoveredPuzzleID == puzzle.id,
                            isLocalHovering: localHoveredID == puzzle.id
                        )
                    }

                    // Secondary 1-player solo cluster
                    for (index, puzzle) in soloPuzzles.enumerated() where index < soloCenters.count {
                        let center = soloCenters[index]
                        drawNode(
                            context: &context,
                            puzzle: puzzle,
                            index: index,
                            center: center,
                            baseRadius: soloNodeRadius,
                            time: time,
                            isSolved: engine.solvedIDs.contains(puzzle.id),
                            isPlayable: engine.canPlay(puzzle),
                            isPartnerHovering: false,
                            isLocalHovering: localHoveredID == puzzle.id
                        )
                    }

                    // Ambient pairing beacon at bottom edge
                    drawPairingBeacon(
                        context: &context,
                        size: canvasSize,
                        center: beaconCenter,
                        state: engine.connectionState,
                        time: time,
                        pulsePhase: beaconPulsePhase
                    )
                }
                .background(Color.black)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0, coordinateSpace: .local)
                        .onChanged { value in
                            let hit = hitPuzzle(
                                at: value.location,
                                coopPuzzles: coopPuzzles,
                                coopCenters: coopCenters,
                                soloPuzzles: soloPuzzles,
                                soloCenters: soloCenters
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

                            // Check pairing beacon tap first
                            if hypot(value.location.x - beaconCenter.x, value.location.y - beaconCenter.y) <= beaconHitRadius {
                                onOpenPairing?()
                                return
                            }

                            if let puzzle = hitPuzzle(
                                at: value.location,
                                coopPuzzles: coopPuzzles,
                                coopCenters: coopCenters,
                                soloPuzzles: soloPuzzles,
                                soloCenters: soloCenters
                            ) {
                                if engine.canPlay(puzzle) {
                                    engine.enterPuzzle(puzzle.id)
                                } else if puzzle.mode == .coop {
                                    engine.triggerLockedFeedback()
                                    beaconPulseTimestamp = Date()
                                }
                            }
                        }
                )
            }
        }
        .background(Color.black)
        .ignoresSafeArea()
    }

    // MARK: - Layout & Hit Testing

    private func coopNodeCenters(in size: CGSize, count: Int) -> [CGPoint] {
        guard count > 0 else { return [] }

        let centerX = size.width * 0.5
        let constellationCenterY = size.height * 0.37

        if count == 3 {
            let spreadX = min(size.width * 0.27, 108)
            let spreadY = min(size.height * 0.115, 96)
            return [
                CGPoint(x: centerX, y: constellationCenterY - spreadY),
                CGPoint(x: centerX - spreadX, y: constellationCenterY + spreadY * 0.85),
                CGPoint(x: centerX + spreadX, y: constellationCenterY + spreadY * 0.85)
            ]
        }

        let columns = min(2, count)
        let rows = Int(ceil(Double(count) / Double(columns)))
        let colSpacing = min(size.width * 0.36, 146)
        let rowSpacing = min(size.height * 0.15, 124)
        let totalHeight = rowSpacing * CGFloat(max(rows - 1, 0))
        let startY = constellationCenterY - totalHeight * 0.5

        return (0..<count).map { index in
            let row = index / columns
            let col = index % columns
            let isLastOddRow = (row == rows - 1) && (count % columns == 1)
            let x: CGFloat = isLastOddRow
                ? centerX
                : centerX + (col == 0 ? -colSpacing * 0.5 : colSpacing * 0.5)
            return CGPoint(x: x, y: startY + CGFloat(row) * rowSpacing)
        }
    }

    private func soloNodeCenters(in size: CGSize, count: Int) -> [CGPoint] {
        guard count > 0 else { return [] }

        let centerX = size.width * 0.5
        let clusterY = size.height * 0.72
        let spacing = min(size.width * 0.25, 92)
        let totalWidth = spacing * CGFloat(max(count - 1, 0))
        let startX = centerX - totalWidth * 0.5

        return (0..<count).map { index in
            CGPoint(x: startX + CGFloat(index) * spacing, y: clusterY)
        }
    }

    private func pairingBeaconCenter(in size: CGSize) -> CGPoint {
        CGPoint(x: size.width * 0.5, y: size.height * 0.89)
    }

    private func hitPuzzle(
        at point: CGPoint,
        coopPuzzles: [any CoopPuzzle],
        coopCenters: [CGPoint],
        soloPuzzles: [any CoopPuzzle],
        soloCenters: [CGPoint]
    ) -> (any CoopPuzzle)? {
        for (index, puzzle) in coopPuzzles.enumerated() where index < coopCenters.count {
            let center = coopCenters[index]
            if hypot(point.x - center.x, point.y - center.y) <= coopHitRadius {
                return puzzle
            }
        }
        for (index, puzzle) in soloPuzzles.enumerated() where index < soloCenters.count {
            let center = soloCenters[index]
            if hypot(point.x - center.x, point.y - center.y) <= soloHitRadius {
                return puzzle
            }
        }
        return nil
    }

    private func pulsePhase(now: Date) -> Double? {
        guard let beaconPulseTimestamp else { return nil }
        let elapsed = now.timeIntervalSince(beaconPulseTimestamp)
        guard elapsed >= 0, elapsed <= 0.9 else { return nil }
        return elapsed / 0.9
    }

    // MARK: - Vector Rendering

    private func drawConstellationLinks(
        context: inout GraphicsContext,
        centers: [CGPoint],
        isConnected: Bool
    ) {
        guard centers.count >= 2 else { return }
        var lines = Path()
        for i in 0..<centers.count {
            let next = (i + 1) % centers.count
            lines.move(to: centers[i])
            lines.addLine(to: centers[next])
        }
        context.stroke(
            lines,
            with: .color(Color.white.opacity(isConnected ? 0.10 : 0.04)),
            style: StrokeStyle(lineWidth: 1.0, dash: [3, 6])
        )
    }

    private func drawNode(
        context: inout GraphicsContext,
        puzzle: any CoopPuzzle,
        index: Int,
        center: CGPoint,
        baseRadius: CGFloat,
        time: TimeInterval,
        isSolved: Bool,
        isPlayable: Bool,
        isPartnerHovering: Bool,
        isLocalHovering: Bool
    ) {
        let baseOpacity: Double = isPlayable ? 1.0 : 0.24
        let accent = puzzle.accentColor
        let scale: CGFloat = isLocalHovering ? 1.08 : 1.0
        let radius = baseRadius * scale

        // Partner hover expanding halo pulse (co-op)
        if isPartnerHovering && isPlayable {
            for ring in 0..<2 {
                let raw = (time * 0.85 + Double(ring) * 0.5).truncatingRemainder(dividingBy: 1.0)
                let phase = raw < 0 ? raw + 1.0 : raw
                let haloRadius = radius + CGFloat(phase) * 34.0
                let alpha = (1.0 - phase) * 0.65
                let haloPath = nodePath(for: puzzle.id, index: index, center: center, radius: haloRadius)
                context.stroke(
                    haloPath,
                    with: .color(accent.opacity(alpha)),
                    style: StrokeStyle(lineWidth: 2.0 * CGFloat(1.0 - phase * 0.5), lineJoin: .round)
                )
            }
        }

        // Solved radial bloom glow
        if isSolved {
            let pulse = 0.5 + 0.5 * sin(time * 2.0 + Double(index) * 1.1)
            let glowRadius = radius * CGFloat(2.05 + pulse * 0.22)
            let glowRect = CGRect(
                x: center.x - glowRadius,
                y: center.y - glowRadius,
                width: glowRadius * 2,
                height: glowRadius * 2
            )
            let gradient = Gradient(stops: [
                .init(color: accent.opacity(0.42 * baseOpacity), location: 0.0),
                .init(color: accent.opacity(0.12 * baseOpacity), location: 0.55),
                .init(color: accent.opacity(0.0), location: 1.0)
            ])
            context.fill(
                Path(ellipseIn: glowRect),
                with: .radialGradient(gradient, center: center, startRadius: 0, endRadius: glowRadius)
            )
        }

        // Local hover soft ring
        if isLocalHovering && isPlayable {
            let localPath = nodePath(for: puzzle.id, index: index, center: center, radius: radius + 7)
            context.stroke(
                localPath,
                with: .color(accent.opacity(0.45)),
                style: StrokeStyle(lineWidth: 1.5, lineJoin: .round)
            )
        }

        // Co-op subtle outer dual-ring motif
        if puzzle.mode == .coop {
            let outerRingPath = nodePath(for: puzzle.id, index: index, center: center, radius: radius + 5.5)
            context.stroke(
                outerRingPath,
                with: .color(accent.opacity(baseOpacity * (isSolved ? 0.34 : 0.22))),
                style: StrokeStyle(lineWidth: 1.0, lineJoin: .round)
            )
        }

        let mainPath = nodePath(for: puzzle.id, index: index, center: center, radius: radius)

        if isSolved {
            context.fill(mainPath, with: .color(accent.opacity(baseOpacity)))
            drawModeMotif(
                context: &context,
                mode: puzzle.mode,
                center: center,
                radius: radius,
                color: Color.white.opacity(0.36 * baseOpacity)
            )
        } else {
            let breath = isPlayable ? (0.86 + 0.14 * sin(time * 1.6 + Double(index))) : 1.0
            let lineWidth: CGFloat = puzzle.mode == .coop
                ? (isLocalHovering ? 3.2 : 2.5)
                : (isLocalHovering ? 2.6 : 2.0)

            context.stroke(
                mainPath,
                with: .color(accent.opacity(baseOpacity * breath)),
                style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
            )

            drawModeMotif(
                context: &context,
                mode: puzzle.mode,
                center: center,
                radius: radius,
                color: accent.opacity(baseOpacity * 0.55)
            )
        }
    }

    /// Draws twin dots for 2-player co-op nodes and a single center dot for 1-player solo nodes.
    private func drawModeMotif(
        context: inout GraphicsContext,
        mode: PuzzleMode,
        center: CGPoint,
        radius: CGFloat,
        color: Color
    ) {
        switch mode {
        case .coop:
            let dotRadius: CGFloat = max(2.2, radius * 0.085)
            let offset: CGFloat = radius * 0.22
            for sign in [-1.0, 1.0] {
                let pt = CGPoint(x: center.x + CGFloat(sign) * offset, y: center.y)
                let rect = CGRect(x: pt.x - dotRadius, y: pt.y - dotRadius, width: dotRadius * 2, height: dotRadius * 2)
                context.fill(Path(ellipseIn: rect), with: .color(color))
            }
        case .solo:
            let dotRadius: CGFloat = max(2.0, radius * 0.11)
            let rect = CGRect(x: center.x - dotRadius, y: center.y - dotRadius, width: dotRadius * 2, height: dotRadius * 2)
            context.fill(Path(ellipseIn: rect), with: .color(color))
        }
    }

    private func drawPairingBeacon(
        context: inout GraphicsContext,
        size: CGSize,
        center: CGPoint,
        state: ConnectionState,
        time: TimeInterval,
        pulsePhase: Double?
    ) {
        // Locked co-op tap feedback ripple
        if let pulsePhase {
            let eased = 1.0 - pow(1.0 - pulsePhase, 2.2)
            let rippleRadius = CGFloat(10.0 + eased * 72.0)
            let alpha = (1.0 - pulsePhase) * 0.85
            let rect = CGRect(
                x: center.x - rippleRadius,
                y: center.y - rippleRadius,
                width: rippleRadius * 2,
                height: rippleRadius * 2
            )
            context.stroke(
                Path(ellipseIn: rect),
                with: .color(Color.white.opacity(alpha)),
                style: StrokeStyle(lineWidth: CGFloat(2.4 - pulsePhase * 1.4))
            )
        }

        switch state {
        case .idle, .searching:
            let wave = 0.5 + 0.5 * sin(time * 2.0)
            let dotRadius = CGFloat(4.2 + wave * 2.2)
            let haloRadius = dotRadius * CGFloat(3.0 + wave * 1.1)

            let haloRect = CGRect(
                x: center.x - haloRadius,
                y: center.y - haloRadius,
                width: haloRadius * 2,
                height: haloRadius * 2
            )
            let gradient = Gradient(stops: [
                .init(color: Color.white.opacity(0.26), location: 0.0),
                .init(color: Color.white.opacity(0.0), location: 1.0)
            ])
            context.fill(
                Path(ellipseIn: haloRect),
                with: .radialGradient(gradient, center: center, startRadius: 0, endRadius: haloRadius)
            )

            let dotRect = CGRect(
                x: center.x - dotRadius,
                y: center.y - dotRadius,
                width: dotRadius * 2,
                height: dotRadius * 2
            )
            context.fill(Path(ellipseIn: dotRect), with: .color(Color.white.opacity(0.55 + wave * 0.4)))

        case .peerDetected, .connecting:
            let ringCount = state == .connecting ? 3 : 2
            let speed = state == .connecting ? 0.85 : 0.55
            let maxArcRadius = min(size.width * 0.34, 128)
            for ring in 0..<ringCount {
                let raw = (time * speed + Double(ring) / Double(ringCount)).truncatingRemainder(dividingBy: 1.0)
                let phase = raw < 0 ? raw + 1.0 : raw
                let radius = CGFloat(8.0) + maxArcRadius * CGFloat(1.0 - pow(1.0 - phase, 2.0))
                let alpha = (1.0 - phase) * 0.72
                var arc = Path()
                arc.addArc(
                    center: center,
                    radius: radius,
                    startAngle: .radians(-.pi * 0.85),
                    endAngle: .radians(-.pi * 0.15),
                    clockwise: false
                )
                context.stroke(
                    arc,
                    with: .color(Color.white.opacity(alpha)),
                    style: StrokeStyle(lineWidth: 1.8, lineCap: .round)
                )
            }

            let dotRect = CGRect(x: center.x - 5.5, y: center.y - 5.5, width: 11, height: 11)
            context.fill(Path(ellipseIn: dotRect), with: .color(Color.white.opacity(0.95)))

        case .connected:
            // Steady twin-dot connected beacon with faint ring
            let ringRadius: CGFloat = 14
            let ringRect = CGRect(
                x: center.x - ringRadius,
                y: center.y - ringRadius,
                width: ringRadius * 2,
                height: ringRadius * 2
            )
            context.stroke(
                Path(ellipseIn: ringRect),
                with: .color(Color.white.opacity(0.45)),
                style: StrokeStyle(lineWidth: 1.4)
            )

            for sign in [-1.0, 1.0] {
                let pt = CGPoint(x: center.x + CGFloat(sign) * 4.5, y: center.y)
                let dotRect = CGRect(x: pt.x - 2.6, y: pt.y - 2.6, width: 5.2, height: 5.2)
                context.fill(Path(ellipseIn: dotRect), with: .color(Color.white))
            }
        }
    }

    private func nodePath(for id: String, index: Int, center: CGPoint, radius: CGFloat) -> Path {
        switch id {
        case "tether", "solo-stillness":
            return Path(ellipseIn: CGRect(
                x: center.x - radius,
                y: center.y - radius,
                width: radius * 2,
                height: radius * 2
            ))
        case "equivalent-exchange", "solo-contrast":
            let rect = CGRect(
                x: center.x - radius * 0.88,
                y: center.y - radius * 0.88,
                width: radius * 1.76,
                height: radius * 1.76
            )
            return Path(roundedRect: rect, cornerRadius: radius * 0.26)
        case "blind-and-loud":
            var path = Path()
            path.move(to: CGPoint(x: center.x, y: center.y - radius * 1.05))
            path.addLine(to: CGPoint(x: center.x + radius * 1.05, y: center.y))
            path.addLine(to: CGPoint(x: center.x, y: center.y + radius * 1.05))
            path.addLine(to: CGPoint(x: center.x - radius * 1.05, y: center.y))
            path.closeSubpath()
            return path
        case "solo-polarity":
            // Hexagon for magnetic polarity
            var path = Path()
            for step in 0..<6 {
                let angle = -Double.pi / 2.0 + Double(step) * (Double.pi / 3.0)
                let pt = CGPoint(
                    x: center.x + CGFloat(cos(angle)) * radius,
                    y: center.y + CGFloat(sin(angle)) * radius
                )
                if step == 0 {
                    path.move(to: pt)
                } else {
                    path.addLine(to: pt)
                }
            }
            path.closeSubpath()
            return path
        default:
            let sides = 5 + (index % 3)
            var path = Path()
            for step in 0..<sides {
                let angle = -Double.pi / 2.0 + Double(step) * (2.0 * Double.pi / Double(sides))
                let pt = CGPoint(
                    x: center.x + CGFloat(cos(angle)) * radius,
                    y: center.y + CGFloat(sin(angle)) * radius
                )
                if step == 0 {
                    path.move(to: pt)
                } else {
                    path.addLine(to: pt)
                }
            }
            path.closeSubpath()
            return path
        }
    }
}
