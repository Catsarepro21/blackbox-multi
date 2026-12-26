import SwiftUI

enum MetaPuzzle: String, CaseIterable, CoopPuzzle {
    case dispatch, lookingGlass = "looking-glass", dormancy

    var id: String { rawValue }
    var mode: PuzzleMode { .solo }
    var accentColor: Color { .cyan }
    var requiredCapabilities: SensorCapability { [] }
    var holdDuration: Double { 0.1 }
    var glyph: String {
        switch self {
        case .dispatch: return "square.and.arrow.up"
        case .lookingGlass: return "arrow.left.and.right"
        case .dormancy: return "moon.stars"
        }
    }
    var action: String {
        switch self {
        case .dispatch: return "doc.on.clipboard"
        case .lookingGlass: return "eye"
        case .dormancy: return "clock"
        }
    }
    var clue: String {
        switch self {
        case .dispatch: return "Tap the comet. Choose Copy in the share sheet, then paste it into the empty orbit below. No need to send it."
        case .lookingGlass: return "Face the screen toward a mirror. Read the reflection from left to right, then tap those four digits on your phone."
        case .dormancy: return "The seed grows while Orbit is in the background. Spend five seconds on the Home Screen in one or more visits, then come back."
        }
    }
    func evaluate(alpha: TelemetryPacket, beta: TelemetryPacket, uwb: UWBState) -> PuzzleEvaluation {
        PuzzleEvaluation(isConditionMet: alpha.localGesture == true, closeness: alpha.localGesture == true ? 1 : 0)
    }
}

// Nothing in this run leaves the device unless the player explicitly shares the comet.
struct MetaRun {
    enum Result { case waiting, wrong, early, complete }
    static let keys = [2,3,5,7]
    let token: String
    let code: [Int]
    private(set) var entered = 0
    static let growingTime = 5.0
    private(set) var elapsedAway = 0.0
    var growth: Double { elapsedAway / Self.growingTime }
    private(set) var away: TimeInterval?
    private(set) var result = Result.waiting

    init(round: UUID) {
        token = "☄︎ Orbit · " + String(round.uuidString.prefix(12))
        code = Self.keys.shuffled()
    }

    mutating func receive(_ value: String) {
        guard result != .complete else { return }
        result = value.trimmingCharacters(in:.whitespacesAndNewlines) == token ? .complete : .wrong
    }

    mutating func press(_ digit: Int) {
        guard entered < code.count, result != .complete else { return }
        guard digit == code[entered] else { entered = 0; result = .wrong; return }
        entered += 1
        result = entered == code.count ? .complete : .waiting
    }

    mutating func phase(_ phase: ScenePhase, at now: TimeInterval) {
        guard result != .complete else { return }
        if phase == .background && away == nil { away = now }
        guard phase == .active, let start = away else { return }
        away = nil
        // Several short trips grow the same seed. A long trip cannot kill it.
        elapsedAway = min(Self.growingTime,elapsedAway + max(0,now-start))
        result = elapsedAway < Self.growingTime ? .early : .complete
    }
}
