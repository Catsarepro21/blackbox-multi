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

    func evaluate(alpha: TelemetryPacket, beta: TelemetryPacket, uwb: UWBState) -> PuzzleEvaluation
}

extension CoopPuzzle {
    var mode: PuzzleMode { .coop }
}
