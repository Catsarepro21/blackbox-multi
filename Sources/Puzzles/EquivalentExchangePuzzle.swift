import Foundation
import SwiftUI

struct EquivalentExchangePuzzle: CoopPuzzle {
    let id = "equivalent-exchange"
    let accentColor = Color(red: 1.0, green: 0.72, blue: 0.0)
    let requiredCapabilities: SensorCapability = [.batteryAndPower, .screenAndVolume]
    let holdDuration: TimeInterval = 1.2

    func evaluate(alpha: TelemetryPacket, beta: TelemetryPacket, uwb: UWBState) -> PuzzleEvaluation {
        let alphaReady = alpha.isCharging && alpha.screenBrightness >= 0.85
        let betaReady = beta.isLowPowerMode && beta.screenBrightness <= 0.15

        let alphaPowerScore: Double = alpha.isCharging ? 1.0 : 0.0
        let alphaBrightnessScore = min(1.0, max(0.0, Double(alpha.screenBrightness) / 0.85))
        let betaPowerScore: Double = beta.isLowPowerMode ? 1.0 : 0.0
        let betaBrightnessScore = min(1.0, max(0.0, (1.0 - Double(beta.screenBrightness)) / 0.85))

        let closeness = (alphaPowerScore + alphaBrightnessScore + betaPowerScore + betaBrightnessScore) / 4.0

        return PuzzleEvaluation(
            isConditionMet: alphaReady && betaReady,
            closeness: closeness,
            isOccluded: false
        )
    }
}
