import Foundation
import SwiftUI

enum PuzzleMode: String, Codable, Hashable, Sendable {
    case solo
    case coop
}

protocol CoopPuzzle: Sendable {
    var id: String { get }
    var mode: PuzzleMode { get }
    var accentColor: Color { get }
    var requiredCapabilities: SensorCapability { get }
    var holdDuration: TimeInterval { get }
    var stageCount: Int { get }
    var glyph: String { get }
    var clue: String { get }

    func requiredCapabilities(for role: PlayerRole) -> SensorCapability
    func evaluate(alpha: TelemetryPacket, beta: TelemetryPacket, uwb: UWBState) -> PuzzleEvaluation
    func step(
        alpha: TelemetryPacket,
        beta: TelemetryPacket,
        uwb: UWBState,
        deltaTime: TimeInterval,
        state: inout PuzzleSessionState
    ) -> PuzzleEvaluation
}

extension CoopPuzzle {
    var mode: PuzzleMode { .coop }
    var stageCount: Int { 1 }

    var levelTitle: String {
        id.replacingOccurrences(of: "solo-", with: "").replacingOccurrences(of: "-", with: " ").capitalized
    }

    var glyph: String {
        ["solo-contrast": "speaker.wave.2", "solo-polarity": "waveform.path.ecg",
         "solo-stillness": "hand.raised", "tether": "point.3.connected.trianglepath.dotted",
         "equivalent-exchange": "bolt", "blind-and-loud": "ear"][id] ?? "circle"
    }

    var clue: String {
        switch id {
        case "solo-contrast": return "Dim the screen. Raise media volume with playback paused and headphones disconnected."
        case "solo-polarity": return "Look for a change in magnetic field near a magnetic case."
        case "solo-stillness": return "Face down, covered and completely still."
        case "tether": return "Aim the phones at each other, upright and aligned about 1.5 m apart."
        case "equivalent-exchange": return "A charges brightly. B conserves power in near darkness."
        default: return "A rests face down with its sensor covered. B listens to a steady sound."
        }
    }

    func requiredCapabilities(for role: PlayerRole) -> SensorCapability {
        requiredCapabilities
    }

    func step(
        alpha: TelemetryPacket,
        beta: TelemetryPacket,
        uwb: UWBState,
        deltaTime: TimeInterval,
        state: inout PuzzleSessionState
    ) -> PuzzleEvaluation {
        state.stageCount = stageCount
        state.totalElapsed += max(0, deltaTime)
        return evaluate(alpha: alpha, beta: beta, uwb: uwb)
    }
}
