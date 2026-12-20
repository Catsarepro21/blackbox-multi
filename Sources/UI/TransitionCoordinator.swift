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
            x: max(0.08, min(0.92, anchorUnit.x)),
            y: max(0.08, min(0.92, anchorUnit.y))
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
