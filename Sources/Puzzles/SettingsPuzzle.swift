import SwiftUI

/// Keep system preferences local. Only the current stage is needed by the evaluator.
enum SettingsPuzzle: String, CaseIterable, CoopPuzzle {
    case phase, scale, reserve, horizon, hush, twilight
    var id: String { "switch-" + rawValue }
    var mode: PuzzleMode { .solo }
    var accentColor: Color { .mint }
    var requiredCapabilities: SensorCapability {
        switch self {
        case .phase, .scale: return []
        case .reserve: return .batteryAndPower
        default: return .screenAndVolume
        }
    }
    var holdDuration: TimeInterval { 0.55 }
    var symbols: [String] {
        switch self {
        case .phase: return ["circle.lefthalf.filled", "arrow.uturn.backward"]
        case .scale: return ["textformat.size", "arrow.uturn.backward"]
        case .reserve: return ["battery.25", "arrow.uturn.backward"]
        case .horizon: return ["sun.min", "sun.max", "arrow.uturn.backward"]
        case .hush: return ["speaker.slash", "speaker.wave.1", "speaker.slash"]
        case .twilight: return ["moon.stars", "sun.min", "sunrise"]
        }
    }
    var hint: String {
        switch self {
        case .phase: return "Switch between Light and Dark Mode. Come back, then switch back."
        case .scale: return "Change Text Size in Control Center. Return here, then restore the original size."
        case .reserve: return "Toggle Low Power Mode, return here, then put it back."
        case .horizon: return "Dim below 15%, brighten above 75%, then return near your starting brightness. Come back after each step."
        case .hush: return "Pause playback. Set media volume to zero, up one or two clicks, then back to zero."
        case .twilight: return "Enter Dark Mode, dim below 20%, then return here in Light Mode above half brightness."
        }
    }
    func evaluate(alpha: TelemetryPacket, beta: TelemetryPacket, uwb: UWBState) -> PuzzleEvaluation {
        let n = symbols.count
        return PuzzleEvaluation(isConditionMet: alpha.settingsStep >= n,
                                closeness: Double(alpha.settingsStep) / Double(n))
    }
}

struct PreferenceSample: Equatable {
    let dark: Bool
    let type: DynamicTypeSize
    let power: Bool
    let light: Float
    let volume: Float
}

struct PreferenceRun {
    let origin: PreferenceSample
    private(set) var step = 0
    private var dwell: Double = 0

    init(origin: PreferenceSample) { self.origin = origin }

    mutating func sample(_ now: PreferenceSample, for puzzle: SettingsPuzzle, dt: Double) {
        guard step < puzzle.symbols.count else { return }
        let matches: Bool
        switch puzzle {
        case .phase: matches = (now.dark != origin.dark) == (step == 0)
        case .scale: matches = (now.type != origin.type) == (step == 0)
        case .reserve: matches = (now.power != origin.power) == (step == 0)
        case .horizon:
            matches = step == 0 ? now.light < 0.15 :
                step == 1 ? now.light > 0.75 : abs(now.light - origin.light) < 0.09
        case .hush:
            matches = step == 1 ? (0.025...0.18).contains(now.volume) : now.volume < 0.01
        case .twilight:
            matches = step == 0 ? now.dark : step == 1 ? now.dark && now.light < 0.20 : !now.dark && now.light > 0.50
        }
        dwell = matches ? dwell + min(dt, 0.15) : 0
        if dwell >= 0.2 { step += 1; dwell = 0 }
    }
}
