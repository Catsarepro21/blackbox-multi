import SwiftUI
import Observation

/// Coordinates continuous star-to-world spatial transitions between the 2D constellation map
/// and individual puzzle experiences without abrupt modal pushes or loading screens.
@MainActor
@Observable
final class OrbitTransitionCoordinator {
    var activeAnchorUnit: CGPoint = CGPoint(x: 0.5, y: 0.5)
    var activeAccent: Color = OrbitPalette.celestialCyan
    var selectedStarID: String? = nil
    var lastPlayedPuzzleID: String? = nil
    var recentlySolvedPuzzleID: String? = nil
    var isTransitioningIn: Bool = false

    func beginEntering(puzzleID: String, anchorUnit: CGPoint, accent: Color) {
        selectedStarID = puzzleID
        lastPlayedPuzzleID = puzzleID
        activeAnchorUnit = CGPoint(
            x: max(0, min(1, anchorUnit.x)),
            y: max(0, min(1, anchorUnit.y))
        )
        activeAccent = accent
        isTransitioningIn = true
    }

    func finishEntering() {
        isTransitioningIn = false
    }

    func markReturning(from puzzleID: String, solved: Bool) {
        lastPlayedPuzzleID = puzzleID
        if solved {
            recentlySolvedPuzzleID = puzzleID
        }
        selectedStarID = nil
        isTransitioningIn = false
    }
}

enum OrbitExit {
    static func pull(startX: CGFloat, translation d: CGSize) -> CGFloat {
        if startX < 36 && d.width > abs(d.height) { return d.width / 65 }
        if d.height > abs(d.width) * 1.6 { return d.height / 105 }
        return 0
    }

    static func pinch(_ scale: CGFloat) -> CGFloat { max(0, (1 - scale) / 0.28) }

    // Leave enough of the artwork visible to reverse even a very long pull.
    static func preview(_ distance: CGFloat) -> CGFloat {
        let x = max(0, distance)
        return 0.56 * x / (1 + x)
    }
}

struct StarFlight: Transition {
    let anchor: UnitPoint
    let accent: Color
    let preview: CGFloat
    let reduced: Bool

    func body(content: Content, phase: TransitionPhase) -> some View {
        content.modifier(StarAperture(open: phase.isIdentity ? 1 - preview : 0,
                                     anchor: anchor, accent: accent, reduced: reduced))
    }
}

/// One continuous curve for the live pull, spring-back and final collapse.
struct StarAperture: ViewModifier, Animatable {
    var open: CGFloat
    let anchor: UnitPoint
    let accent: Color
    let reduced: Bool
    var animatableData: CGFloat {
        get { open }
        set { open = newValue }
    }

    func body(content: Content) -> some View {
        let p = min(1, max(0, open))
        if reduced {
            content.opacity(Double(p))
        } else {
            let roundness = min(1, (1 - p) * 2.2)
            let edge = RoundedRectangle(cornerRadius: roundness * 175, style: .continuous)
            let glow = Double(4 * p * (1 - p))
            content
                .background(Color.black.ignoresSafeArea())
                .clipShape(edge)
                .overlay {
                    edge.strokeBorder(accent.opacity(glow * 0.75), lineWidth: 1.4)
                        .allowsHitTesting(false)
                }
                .scaleEffect(max(0.001, p), anchor: anchor)
                .opacity(Double(min(1, p * 5)))
                .overlay {
                    GeometryReader { geo in
                        let x = (anchor.x + (0.5 - anchor.x) * p) * geo.size.width
                        let y = (anchor.y + (0.5 - anchor.y) * p) * geo.size.height
                        let diameter = 28 + geo.size.width * p
                        ZStack {
                            Circle().stroke(accent.opacity(0.52), lineWidth: 1)
                            Circle().trim(from: 0.05, to: 0.36)
                                .stroke(.white, style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                                .rotationEffect(.degrees(Double(p) * 310))
                                .scaleEffect(1.12)
                            Circle().fill(accent).frame(width: 9, height: 9)
                                .shadow(color: accent, radius: 6)
                        }
                        .frame(width: diameter, height: diameter)
                        .position(x: x, y: y)
                        .opacity(min(1, Double(p * 14)) * max(0, 1 - Double(p * 1.65)))
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
        }
    }
}

struct LandingRing: View {
    let accent: Color
    let solved: Bool
    @State private var expanded = false

    var body: some View {
        ZStack {
            Circle().stroke(accent, lineWidth: 1.4)
            if solved {
                Circle().stroke(OrbitPalette.solarAmber, lineWidth: 1).scaleEffect(0.72)
            }
        }
        .frame(width: 104, height: 104)
        .scaleEffect(expanded ? 1 : 0.24)
        .opacity(expanded ? 0 : 0.95)
        .onAppear { withAnimation(.easeOut(duration: 0.54)) { expanded = true } }
    }
}
