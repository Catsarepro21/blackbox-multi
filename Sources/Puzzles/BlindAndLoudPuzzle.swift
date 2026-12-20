import Foundation
import SwiftUI

struct BlindAndLoudPuzzle: CoopPuzzle {
    let id = "blind-and-loud"
    let accentColor = Color(red: 1.0, green: 0.36, blue: 0.32)
    let requiredCapabilities: SensorCapability = [.proximity, .microphone, .motion]
    let holdDuration: TimeInterval = 2.0

    func requiredCapabilities(for role: PlayerRole) -> SensorCapability {
        role == .alpha ? [.motion, .proximity] : [.microphone]
    }

    func evaluate(alpha: TelemetryPacket, beta: TelemetryPacket, uwb: UWBState) -> PuzzleEvaluation {
        let alphaFaceDown = alpha.isProximityCovered && alpha.isFaceDown
        let betaLoud = beta.micDecibels >= -18.0

        let alphaScore: Double
        if alphaFaceDown {
            alphaScore = 0.5
        } else if alpha.isProximityCovered || alpha.isFaceDown {
            alphaScore = 0.25
        } else {
            alphaScore = 0.0
        }

        let normalizedMic = min(1.0, max(0.0, Double(beta.micDecibels + 60.0) / 42.0))
        let betaScore = 0.5 * normalizedMic

        return PuzzleEvaluation(
            isConditionMet: alphaFaceDown && betaLoud,
            closeness: alphaScore + betaScore,
            isOccluded: false
        )
    }
}
