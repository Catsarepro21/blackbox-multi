import Foundation
import SwiftUI

struct TetherPuzzle: CoopPuzzle {
    let id = "tether"
    let accentColor = Color(red: 0.0, green: 0.90, blue: 1.0)
    let requiredCapabilities: SensorCapability = [.uwb, .motion]
    let holdDuration: TimeInterval = 1.5

    func evaluate(alpha: TelemetryPacket, beta: TelemetryPacket, uwb: UWBState) -> PuzzleEvaluation {
        if uwb.isOccluded || uwb.direction == nil {
            return PuzzleEvaluation(isConditionMet: false, closeness: 0.0, isOccluded: true)
        }

        guard let direction = uwb.direction, let distance = uwb.distanceMeters else {
            return PuzzleEvaluation(isConditionMet: false, closeness: 0.0, isOccluded: false)
        }

        let targetDistance: Double = 1.50
        let distanceTolerance: Float = 0.20
        let isDistanceMet = distance >= (1.50 - distanceTolerance) && distance <= (1.50 + distanceTolerance)

        let lateralOffset = Double(abs(direction.x))
        let alphaRoll = abs(alpha.roll)
        let betaRoll = abs(beta.roll)
        let pitchDelta = abs(alpha.pitch - beta.pitch)

        let isAligned = lateralOffset < 0.22
            && alphaRoll < 0.55
            && betaRoll < 0.55
            && pitchDelta < 0.55

        let distanceError = abs(Double(distance) - targetDistance)
        let distanceScore = max(0.0, 1.0 - (distanceError / targetDistance))

        let directionScore = max(0.0, 1.0 - (lateralOffset / 0.80))
        let alphaRollScore = max(0.0, 1.0 - (alphaRoll / 1.50))
        let betaRollScore = max(0.0, 1.0 - (betaRoll / 1.50))
        let pitchScore = max(0.0, 1.0 - (pitchDelta / 1.50))
        let orientationScore = (alphaRollScore + betaRollScore + pitchScore) / 3.0
        let alignmentScore = 0.5 * directionScore + 0.5 * orientationScore

        let closeness = 0.5 * distanceScore + 0.5 * alignmentScore

        return PuzzleEvaluation(
            isConditionMet: isDistanceMet && isAligned,
            closeness: closeness,
            isOccluded: false
        )
    }
}
