import Foundation

enum CoverCue: String, CaseIterable {
    case detected = "Covered"
    case release = "Uncover now"
    case accepted = "Step counted"
    case retry = "Try again"

    var symbol: String {
        switch self {
        case .detected: return "hand.raised"
        case .release: return "hand.raised.slash"
        case .accepted: return "checkmark"
        case .retry: return "arrow.counterclockwise"
        }
    }
}

/// Follows the actual local sensor and the authoritative stage (including on B).
/// No delayed callbacks survive an exit, a lost peer or a completed round.
struct CoverGuide {
    private var covered = false
    private var stage = 0
    private var held = 0.0
    private var ready = false
    private var prompted = false

    mutating func sample(id: String, role: PlayerRole, near: Bool, state: PuzzleSessionState,
                         dt: Double) -> CoverCue? {
        let previous = stage
        let changed = near != covered
        stage = state.stage
        covered = near
        let moved = stage > previous

        if !near {
            defer { held = 0; prompted = false; ready = false }
            if id == "morse-dash", changed { return moved ? .accepted : .retry }
            if stage < previous { return .retry }
            if changed && ready { return .accepted }
            if changed && ((id == "eclipse" && stage == 0) || (id == "lantern" && stage == 1)) {
                return .retry
            }
            return moved ? .accepted : nil
        }

        if changed { held = 0; ready = false; prompted = false }
        held += min(0.15,max(0,dt))
        switch id {
        case "morse-dash":
            // Leave reaction time inside the short window. A dash must already
            // have crossed the same boundary that the evaluator uses.
            ready = stage == 1 ? state.markerA > MorseTiming.shortLimit : state.markerA >= 0.13
        case "eclipse": ready = stage == 1
        case "lantern": ready = stage == 2
        case "telegraph": ready = role == .alpha && stage == 1
        case "umbrellas": ready = stage == 3 || (role == .alpha && stage == 2)
        case "passing-baton":
            let expected = role == .alpha ? [1,3] : [2,4]
            ready = expected.contains(stage) && (moved || ready)
        default: break // Night Watch and Blind and Loud require holding through success.
        }

        if changed { return .detected }
        if ready && !prompted && held >= 0.13 {
            prompted = true
            return .release
        }
        if moved && !ready && !state.flagB { return .accepted }
        return nil
    }

    static func note(id: String, role: PlayerRole) -> String {
        let base = "Hover over the top of the screen. It goes dark when the sensor detects your hand."
        switch id {
        case "blind-and-loud","night-watch": return base + " Keep it covered until the finish vibration."
        case "telegraph" where role == .beta: return base + " Keep it covered for the final step."
        case "umbrellas": return base + " Two quick taps mean change position or uncover."
        default: return base + " Two quick taps mean uncover. A low buzz means try again."
        }
    }
}

enum MorseTiming {
    static let shortLimit = 0.52
}
