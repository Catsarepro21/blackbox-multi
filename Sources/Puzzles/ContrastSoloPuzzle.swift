import Foundation
import SwiftUI

struct ContrastSoloPuzzle: CoopPuzzle {
    let id = "solo-contrast"
    let mode: PuzzleMode = .solo
    let accentColor = SwissTheme.ochre
    let requiredCapabilities: SensorCapability = [.screenAndVolume]
    let holdDuration: TimeInterval = 1.0

    func evaluate(alpha: TelemetryPacket, beta: TelemetryPacket, uwb: UWBState) -> PuzzleEvaluation {
        let isDark = alpha.screenBrightness <= 0.15
        let isMaxVolume = alpha.outputVolume >= 0.85

        let dimScore = min(1.0, max(0.0, (1.0 - Double(alpha.screenBrightness)) / 0.85))
        let volumeScore = min(1.0, max(0.0, Double(alpha.outputVolume) / 0.85))

        return PuzzleEvaluation(
            isConditionMet: isDark && isMaxVolume,
            closeness: (dimScore + volumeScore) * 0.5,
            isOccluded: false
        )
    }
}
