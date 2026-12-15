import Foundation
import SwiftUI

struct PolaritySoloPuzzle: CoopPuzzle {
    let id = "solo-polarity"
    let mode: PuzzleMode = .solo
    let accentColor = Color(red: 0.18, green: 0.92, blue: 0.68)
    let requiredCapabilities: SensorCapability = [.magnetometer]
    let holdDuration: TimeInterval = 1.2

    func evaluate(alpha: TelemetryPacket, beta: TelemetryPacket, uwb: UWBState) -> PuzzleEvaluation {
        let field = alpha.magneticFieldMicroTesla
        let isMagnetNear = field >= 120.0
        let closeness = min(1.0, max(0.0, (field - 50.0) / 70.0))

        return PuzzleEvaluation(
            isConditionMet: isMagnetNear,
            closeness: closeness,
            isOccluded: false
        )
    }
}
