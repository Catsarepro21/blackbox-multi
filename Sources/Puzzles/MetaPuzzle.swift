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
        case .dormancy: return "This seed grows only while you're away. Go to the Home Screen, count six seconds, then reopen Orbit. Return between five and ten seconds."
        }
    }
    func evaluate(alpha: TelemetryPacket, beta: TelemetryPacket, uwb: UWBState) -> PuzzleEvaluation {
        PuzzleEvaluation(isConditionMet: alpha.localGesture == true, closeness: alpha.localGesture == true ? 1 : 0)
    }
}

// Nothing in this run leaves the device unless the player explicitly shares the comet.
struct MetaRun {
    enum Result { case waiting, wrong, early, late, complete }
    static let keys = [2,3,5,7]
    let token: String
    let code: [Int]
    private(set) var entered = 0
    private(set) var elapsedAway: Double?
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
        let elapsed = now-start
        elapsedAway = elapsed
        result = elapsed < 5 ? .early : (elapsed > 10 ? .late : .complete)
    }
}
