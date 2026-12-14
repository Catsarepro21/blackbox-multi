import Foundation

struct PuzzleEvaluation: Equatable, Sendable {
    var isConditionMet: Bool
    var closeness: Double
    var isOccluded: Bool

    init(isConditionMet: Bool, closeness: Double, isOccluded: Bool = false) {
        self.isConditionMet = isConditionMet
        self.closeness = closeness.isNaN ? 0.0 : min(max(closeness, 0.0), 1.0)
        self.isOccluded = isOccluded
    }

    static let unmet = PuzzleEvaluation(isConditionMet: false, closeness: 0.0, isOccluded: false)
}
