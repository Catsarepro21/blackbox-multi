import Foundation
import SwiftUI

protocol CoopPuzzle: Sendable {
    var id: String { get }
    var accentColor: Color { get }
    var requiredCapabilities: SensorCapability { get }
    var holdDuration: TimeInterval { get }

    func evaluate(alpha: TelemetryPacket, beta: TelemetryPacket, uwb: UWBState) -> PuzzleEvaluation
}
