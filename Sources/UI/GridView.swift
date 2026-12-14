import SwiftUI

struct GridView: View {
    let engine: PuzzleEngine

    @State private var localHoveredID: String?

    private let nodeRadius: CGFloat = 34
    private let hitRadius: CGFloat = 54

    var body: some View {
        let puzzles = PuzzleRegistry.all

        GeometryReader { proxy in
            let size = proxy.size
            let centers = nodeCenters(in: size, count: puzzles.count)

            TimelineView(.animation) { timeline in
                let time = timeline.date.timeIntervalSinceReferenceDate

                Canvas { context, _ in
                    for (index, puzzle) in puzzles.enumerated() {
                        guard index < centers.count else { continue }
                        let center = centers[index]
                        let isSolved = engine.solvedIDs.contains(puzzle.id)
                        let isPlayable = engine.canPlay(puzzle)
                        let isPartnerHovering = engine.partnerHoveredPuzzleID == puzzle.id
                        let isLocalHovering = localHoveredID == puzzle.id

                        drawNode(
                            context: &context,
                            puzzle: puzzle,
                            index: index,
                            center: center,
                            time: time,
                            isSolved: isSolved,
                            isPlayable: isPlayable,
                            isPartnerHovering: isPartnerHovering,
                            isLocalHovering: isLocalHovering
                        )
                    }
                }
                .background(Color.black)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0, coordinateSpace: .local)
                        .onChanged { value in
                            let hit = hitPuzzle(at: value.location, puzzles: puzzles, centers: centers)
                            let nextID = hit.flatMap { engine.canPlay($0) ? $0.id : nil }
                            if localHoveredID != nextID {
                                localHoveredID = nextID
                                engine.hoverPuzzle(nextID)
                            }
                        }
                        .onEnded { value in
                            let hit = hitPuzzle(at: value.location, puzzles: puzzles, centers: centers)
                            localHoveredID = nil
                            engine.hoverPuzzle(nil)
                            if let puzzle = hit, engine.canPlay(puzzle) {
                                engine.enterPuzzle(puzzle.id)
                            }
                        }
                )
            }
        }
        .background(Color.black)
        .ignoresSafeArea()
    }

    // MARK: - Layout & Hit Testing

    private func nodeCenters(in size: CGSize, count: Int) -> [CGPoint] {
        guard count > 0 else { return [] }

        if count <= 3 {
            let spacing = min(size.height * 0.21, 152)
            let totalHeight = spacing * CGFloat(count - 1)
            let startY = (size.height - totalHeight) * 0.5
            return (0..<count).map { index in
                CGPoint(x: size.width * 0.5, y: startY + CGFloat(index) * spacing)
            }
        }

        let columns = 2
        let rows = Int(ceil(Double(count) / Double(columns)))
        let colSpacing = min(size.width * 0.38, 156)
        let rowSpacing = min(size.height * 0.19, 146)
        let totalHeight = rowSpacing * CGFloat(max(rows - 1, 0))
        let startY = (size.height - totalHeight) * 0.5

        return (0..<count).map { index in
            let row = index / columns
            let col = index % columns
            let isLastOddRow = (row == rows - 1) && (count % columns == 1)
            let x: CGFloat = isLastOddRow
                ? size.width * 0.5
                : size.width * 0.5 + (col == 0 ? -colSpacing * 0.5 : colSpacing * 0.5)
            let y = startY + CGFloat(row) * rowSpacing
            return CGPoint(x: x, y: y)
        }
    }

    private func hitPuzzle(
        at point: CGPoint,
        puzzles: [any CoopPuzzle],
        centers: [CGPoint]
    ) -> (any CoopPuzzle)? {
        for (index, puzzle) in puzzles.enumerated() where index < centers.count {
            let center = centers[index]
            if hypot(point.x - center.x, point.y - center.y) <= hitRadius {
                return puzzle
            }
        }
        return nil
    }

    // MARK: - Vector Rendering

    private func drawNode(
        context: inout GraphicsContext,
        puzzle: any CoopPuzzle,
        index: Int,
        center: CGPoint,
        time: TimeInterval,
        isSolved: Bool,
        isPlayable: Bool,
        isPartnerHovering: Bool,
        isLocalHovering: Bool
    ) {
        let baseOpacity: Double = isPlayable ? 1.0 : 0.22
        let accent = puzzle.accentColor
        let scale: CGFloat = isLocalHovering ? 1.08 : 1.0
        let radius = nodeRadius * scale

        // Partner hover expanding halo pulse
        if isPartnerHovering && isPlayable {
            for ring in 0..<2 {
                let raw = (time * 0.85 + Double(ring) * 0.5).truncatingRemainder(dividingBy: 1.0)
                let phase = raw < 0 ? raw + 1.0 : raw
                let haloRadius = radius + CGFloat(phase) * 36.0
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
            let glowRadius = radius * CGFloat(2.1 + pulse * 0.25)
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

        let mainPath = nodePath(for: puzzle.id, index: index, center: center, radius: radius)

        if isSolved {
            context.fill(mainPath, with: .color(accent.opacity(baseOpacity)))
            let innerCore = nodePath(for: puzzle.id, index: index, center: center, radius: radius * 0.36)
            context.fill(innerCore, with: .color(Color.white.opacity(0.28 * baseOpacity)))
        } else {
            let breath = isPlayable ? (0.86 + 0.14 * sin(time * 1.6 + Double(index))) : 1.0
            context.stroke(
                mainPath,
                with: .color(accent.opacity(baseOpacity * breath)),
                style: StrokeStyle(lineWidth: isLocalHovering ? 3.2 : 2.4, lineCap: .round, lineJoin: .round)
            )

            // Subtle inner geometric glyph
            let innerRadius = radius * 0.28
            let innerPath = nodePath(for: puzzle.id, index: index, center: center, radius: innerRadius)
            context.stroke(
                innerPath,
                with: .color(accent.opacity(baseOpacity * 0.42)),
                style: StrokeStyle(lineWidth: 1.4, lineJoin: .round)
            )
        }
    }

    private func nodePath(for id: String, index: Int, center: CGPoint, radius: CGFloat) -> Path {
        switch id {
        case "tether":
            return Path(ellipseIn: CGRect(
                x: center.x - radius,
                y: center.y - radius,
                width: radius * 2,
                height: radius * 2
            ))
        case "equivalent-exchange":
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
