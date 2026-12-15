import Foundation
import SwiftUI

struct StillnessSoloPuzzle: CoopPuzzle {
    let id = "solo-stillness"
    let mode: PuzzleMode = .solo
    let accentColor = Color(red: 1.0, green: 0.36, blue: 0.32)
    let requiredCapabilities: SensorCapability = [.proximity, .motion]
    let holdDuration: TimeInterval = 1.8

    func evaluate(alpha: TelemetryPacket, beta: TelemetryPacket, uwb: UWBState) -> PuzzleEvaluation {
        let isCovered = alpha.isProximityCovered
        let isFaceDown = alpha.isFaceDown
        let isStill = alpha.userAccelerationMagnitude < 0.06

        let coverScore: Double = isCovered ? 0.35 : 0.0
        let faceDownScore: Double = isFaceDown ? 0.35 : 0.0
        let stillnessScore = 0.30 * max(0.0, 1.0 - min(1.0, alpha.userAccelerationMagnitude / 0.30))

        return PuzzleEvaluation(
            isConditionMet: isCovered && isFaceDown && isStill,
            closeness: coverScore + faceDownScore + stillnessScore,
            isOccluded: false
        )
    }
}
