import SwiftUI

/// Artistic 2D spatial constellation layout supporting all 66 current puzzles and scaling
/// seamlessly to 150+ future puzzles without overlapping nodes or redesign.
enum ConstellationLayout {
    enum NodeState: Equatable, Sendable {
        case solved
        case available
        case unavailable
        case undiscovered
    }

    struct ClusterShape: Sendable {
        let offsets: [CGPoint]
        let edges: [(Int, Int)]
        let majorIndex: Int
    }

    struct PlacedNode: Identifiable, Sendable {
        let id: String
        let index: Int
        let clusterIndex: Int
        let position: CGPoint
        let isMajor: Bool
        let accent: Color
    }

    struct Filament: Sendable {
        let fromIndex: Int
        let toIndex: Int
        let isBridge: Bool
        let accent: Color
    }

    struct MapGraph: Sendable {
        let nodes: [PlacedNode]
        let filaments: [Filament]
        let worldBounds: CGRect
    }

    /// 12 deliberately irregular, non-repeating constellation shapes for distinct puzzle families.
    private static let clusterShapes: [ClusterShape] = [
        // 0: Crescent Arc (Incline / Port / Keystone)
        ClusterShape(offsets: [CGPoint(x: -92, y: 26), CGPoint(x: -6, y: -48), CGPoint(x: 94, y: 12)],
                     edges: [(0, 1), (1, 2)], majorIndex: 1),
        // 1: Solar Spire (Sundial / Blackout / Contrast)
        ClusterShape(offsets: [CGPoint(x: -78, y: 46), CGPoint(x: 4, y: -62), CGPoint(x: 84, y: 34)],
                     edges: [(0, 1), (1, 2), (0, 2)], majorIndex: 1),
        // 2: Phase Chevron (Switch Phase / Hush / Horizon)
        ClusterShape(offsets: [CGPoint(x: -96, y: -32), CGPoint(x: 8, y: 42), CGPoint(x: 92, y: -40)],
                     edges: [(0, 1), (1, 2)], majorIndex: 1),
        // 3: Pendulum Sweep (Pendulum / Coin-Flip / Gravity-Well)
        ClusterShape(offsets: [CGPoint(x: -88, y: -52), CGPoint(x: 0, y: 28), CGPoint(x: 96, y: -18)],
                     edges: [(0, 1), (1, 2)], majorIndex: 0),
        // 4: Eclipse Hook (Eclipse / Stillness / Heartbeat)
        ClusterShape(offsets: [CGPoint(x: -72, y: -58), CGPoint(x: 18, y: -12), CGPoint(x: -16, y: 78)],
                     edges: [(0, 1), (1, 2), (2, 0)], majorIndex: 1),
        // 5: Harmonic Diagonal (Dimmer / Volume / Twilight)
        ClusterShape(offsets: [CGPoint(x: -102, y: 42), CGPoint(x: -4, y: -4), CGPoint(x: 100, y: -48)],
                     edges: [(0, 1), (1, 2)], majorIndex: 1),
        // 6: Conduit Bracket (Reserve / Power-Cycle / Switch-Reserve)
        ClusterShape(offsets: [CGPoint(x: -84, y: -48), CGPoint(x: -68, y: 54), CGPoint(x: 46, y: 42)],
                     edges: [(0, 1), (1, 2)], majorIndex: 1),
        // 7: Shutter Wedge (Shutter / Kinetic-Jolt / Covert-Ops)
        ClusterShape(offsets: [CGPoint(x: -64, y: -56), CGPoint(x: 78, y: -22), CGPoint(x: -12, y: 62)],
                     edges: [(0, 1), (1, 2), (0, 2)], majorIndex: 0),
        // 8: Acoustic Fork (Scale / Whisper / Echo)
        ClusterShape(offsets: [CGPoint(x: -86, y: -44), CGPoint(x: 14, y: 6), CGPoint(x: 92, y: 58)],
                     edges: [(0, 1), (1, 2)], majorIndex: 1),
        // 9: Compass Astrolabe (Compass / Horizon-Spin / Metronome)
        ClusterShape(offsets: [CGPoint(x: 0, y: -74), CGPoint(x: -82, y: 30), CGPoint(x: 82, y: 30)],
                     edges: [(0, 1), (0, 2)], majorIndex: 0),
        // 10: Dipole Curve (Polarity / North-Star / Flux-Sweep)
        ClusterShape(offsets: [CGPoint(x: -88, y: 34), CGPoint(x: 12, y: -56), CGPoint(x: 86, y: 54)],
                     edges: [(0, 1), (1, 2), (0, 2)], majorIndex: 1),
        // 11: Ascent Stair (Anchor / Staircase / Morse)
        ClusterShape(offsets: [CGPoint(x: -94, y: 56), CGPoint(x: 6, y: 6), CGPoint(x: 82, y: -66)],
                     edges: [(0, 1), (1, 2)], majorIndex: 2)
    ]

    /// Hand-composed astronomical cluster anchors for the inner 12 clusters (Solo) and 10 clusters (Co-op),
    /// transitioning smoothly into golden-angle spiral expansion for clusters 12...60+ (150+ puzzles).
    private static let soloClusterAnchors: [CGPoint] = [
        CGPoint(x: 0, y: 0),           // Cluster 0: Origin (Incline, Port, Keystone)
        CGPoint(x: 310, y: -150),      // Cluster 1: NE Solar
        CGPoint(x: -290, y: -195),     // Cluster 2: NW Phase
        CGPoint(x: 270, y: 215),       // Cluster 3: SE Pendulum
        CGPoint(x: -315, y: 170),      // Cluster 4: SW Eclipse
        CGPoint(x: 20, y: -385),       // Cluster 5: N Harmonic
        CGPoint(x: -15, y: 390),       // Cluster 6: S Conduit
        CGPoint(x: 565, y: 45),        // Cluster 7: E Shutter
        CGPoint(x: -575, y: -35),      // Cluster 8: W Acoustic
        CGPoint(x: 495, y: -370),      // Cluster 9: Far NE Compass
        CGPoint(x: -490, y: 390),      // Cluster 10: Far SW Dipole
        CGPoint(x: 475, y: 430)        // Cluster 11: Far SE Ascent
    ]

    private static let duoClusterAnchors: [CGPoint] = [
        CGPoint(x: 0, y: 0),           // Cluster 0: Origin Binary
        CGPoint(x: -305, y: -155),     // Cluster 1: NW Mirror
        CGPoint(x: 320, y: -140),      // Cluster 2: NE Wave
        CGPoint(x: -285, y: 205),      // Cluster 3: SW Domino
        CGPoint(x: 295, y: 225),       // Cluster 4: SE Counter-Spin
        CGPoint(x: -20, y: -385),      // Cluster 5: N Power Bridge
        CGPoint(x: 35, y: 395),        // Cluster 6: S Duet Resonance
        CGPoint(x: -570, y: 30),       // Cluster 7: W Equilibrium
        CGPoint(x: 575, y: 40),        // Cluster 8: E Magnetic Span
        CGPoint(x: 0, y: -710)         // Cluster 9: Zenith Celestial Orbit
    ]

    /// Computes cluster center for any cluster index `c` (supports 50+ clusters = 150+ puzzles).
    static func clusterCenter(index c: Int, duo: Bool) -> CGPoint {
        let anchors = duo ? duoClusterAnchors : soloClusterAnchors
        if c < anchors.count {
            return anchors[c]
        }
        // Golden-angle spiral arm expansion for future puzzles beyond the initial curated galaxy
        let extra = c - anchors.count
        let goldenAngle = 2.39996322972865332 // radians (~137.508 deg)
        let angle = Double(extra) * goldenAngle + (duo ? 0.65 : 0.15)
        let radius = 780.0 + sqrt(Double(extra + 1)) * 255.0
        return CGPoint(
            x: CGFloat(cos(angle) * radius),
            y: CGFloat(sin(angle) * radius)
        )
    }

    static func buildGraph(for puzzleIDs: [String], duo: Bool) -> MapGraph {
        var nodes: [PlacedNode] = []
        nodes.reserveCapacity(puzzleIDs.count)
        var filaments: [Filament] = []

        let clusterCount = (puzzleIDs.count + 2) / 3
        for clusterIdx in 0..<clusterCount {
            let start = clusterIdx * 3
            let end = min(puzzleIDs.count, start + 3)
            let center = clusterCenter(index: clusterIdx, duo: duo)
            let shape = clusterShapes[(clusterIdx + (duo ? 3 : 0)) % clusterShapes.count]
            let accent = OrbitPalette.ordered[(clusterIdx + (duo ? 2 : 0)) % OrbitPalette.ordered.count]

            // Subtle deterministic rotation per outer cluster so expanded sectors never repeat identically
            let extraRot = clusterIdx >= 12 ? (OrbitDraw.hash01(clusterIdx * 19 + 3) - 0.5) * 1.1 : 0.0
            let ca = CGFloat(cos(extraRot))
            let sa = CGFloat(sin(extraRot))

            for localIdx in 0..<(end - start) {
                let globalIdx = start + localIdx
                let raw = shape.offsets[localIdx % shape.offsets.count]
                let rx = raw.x * ca - raw.y * sa
                let ry = raw.x * sa + raw.y * ca
                let pos = CGPoint(x: center.x + rx, y: center.y + ry)
                nodes.append(PlacedNode(
                    id: puzzleIDs[globalIdx],
                    index: globalIdx,
                    clusterIndex: clusterIdx,
                    position: pos,
                    isMajor: localIdx == shape.majorIndex,
                    accent: accent
                ))
            }

            // Intra-cluster constellation filaments
            for (a, b) in shape.edges {
                let ga = start + a
                let gb = start + b
                if ga < end && gb < end {
                    filaments.append(Filament(fromIndex: ga, toIndex: gb, isBridge: false, accent: accent))
                }
            }
        }

        // Inter-cluster astronomical bridges connecting each cluster to its nearest earlier neighbor
        if clusterCount > 1 {
            for c in 1..<clusterCount {
                let cCenter = clusterCenter(index: c, duo: duo)
                var bestPrev = 0
                var bestDist = CGFloat.greatestFiniteMagnitude
                for prev in 0..<c {
                    let pCenter = clusterCenter(index: prev, duo: duo)
                    let d = hypot(cCenter.x - pCenter.x, cCenter.y - pCenter.y)
                    if d < bestDist {
                        bestDist = d
                        bestPrev = prev
                    }
                }
                // Connect closest pair of stars between cluster `bestPrev` and cluster `c`
                let rangeA = (bestPrev * 3)..<min(puzzleIDs.count, bestPrev * 3 + 3)
                let rangeB = (c * 3)..<min(puzzleIDs.count, c * 3 + 3)
                var pair = (rangeA.lowerBound, rangeB.lowerBound)
                var minPairDist = CGFloat.greatestFiniteMagnitude
                for i in rangeA {
                    for j in rangeB {
                        let d = hypot(nodes[i].position.x - nodes[j].position.x,
                                      nodes[i].position.y - nodes[j].position.y)
                        if d < minPairDist {
                            minPairDist = d
                            pair = (i, j)
                        }
                    }
                }
                filaments.append(Filament(
                    fromIndex: pair.0,
                    toIndex: pair.1,
                    isBridge: true,
                    accent: OrbitPalette.starlight
                ))
            }
        }

        // Compute padded world bounds
        var minX: CGFloat = -420, maxX: CGFloat = 420
        var minY: CGFloat = -420, maxY: CGFloat = 420
        for node in nodes {
            minX = min(minX, node.position.x - 260)
            maxX = max(maxX, node.position.x + 260)
            minY = min(minY, node.position.y - 260)
            maxY = max(maxY, node.position.y + 260)
        }
        let bounds = CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
        return MapGraph(nodes: nodes, filaments: filaments, worldBounds: bounds)
    }

    static func nodeState(
        for puzzle: any CoopPuzzle,
        clusterIndex: Int,
        solvedIDs: Set<String>,
        canPlay: Bool,
        isCoopLocked: Bool,
        zoom: CGFloat
    ) -> NodeState {
        if solvedIDs.contains(puzzle.id) {
            return .solved
        }
        if isCoopLocked || !canPlay {
            return .unavailable
        }
        // Inner 4 clusters are always clearly revealed; distant outer clusters start as veiled starlight
        // until the player solves >= 1 puzzle, explores nearby, or zooms in.
        let discoveryHorizon = 4 + solvedIDs.count * 2
        if clusterIndex >= discoveryHorizon && zoom < 1.12 {
            return .undiscovered
        }
        return .available
    }
}
