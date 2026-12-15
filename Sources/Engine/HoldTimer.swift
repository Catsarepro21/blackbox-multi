import Foundation

struct HoldTimerStepResult: Equatable, Sendable {
    let progress: Double
    let isSolved: Bool
    let isOcclusionPaused: Bool
    let didEnterOcclusion: Bool
}

struct HoldTimer: Sendable {
    let holdDuration: TimeInterval
    let occlusionGracePeriod: TimeInterval
    let decayRate: Double

    private(set) var elapsed: TimeInterval = 0
    private(set) var occlusionElapsed: TimeInterval = 0
    private(set) var wasOccluded: Bool = false

    init(
        holdDuration: TimeInterval,
        occlusionGracePeriod: TimeInterval = 1.0,
        decayRate: Double = 1.5
    ) {
        self.holdDuration = max(0, holdDuration)
        self.occlusionGracePeriod = max(0, occlusionGracePeriod)
        self.decayRate = max(0, decayRate)
    }

    mutating func step(evaluation: PuzzleEvaluation, deltaTime: TimeInterval) -> HoldTimerStepResult {
        guard deltaTime > 0 else {
            let progress = computeProgress(isConditionMet: evaluation.isConditionMet)
            let isSolved = elapsed >= holdDuration && evaluation.isConditionMet && !evaluation.isOccluded
            let isOcclusionPaused = wasOccluded && occlusionElapsed <= occlusionGracePeriod
            return HoldTimerStepResult(
                progress: progress,
                isSolved: isSolved,
                isOcclusionPaused: isOcclusionPaused,
                didEnterOcclusion: false
            )
        }

        var didEnterOcclusion = false
        var isOcclusionPaused = false

        if evaluation.isOccluded {
            didEnterOcclusion = !wasOccluded
            wasOccluded = true
            occlusionElapsed += deltaTime

            if occlusionElapsed <= occlusionGracePeriod {
                isOcclusionPaused = true
            } else {
                elapsed = max(0, elapsed - deltaTime * decayRate)
            }
        } else {
            wasOccluded = false
            occlusionElapsed = 0

            if evaluation.isConditionMet {
                elapsed = min(holdDuration, elapsed + deltaTime)
            } else {
                elapsed = max(0, elapsed - deltaTime * decayRate)
            }
        }

        let progress = computeProgress(isConditionMet: evaluation.isConditionMet)
        let isSolved = elapsed >= holdDuration && evaluation.isConditionMet && !evaluation.isOccluded

        return HoldTimerStepResult(
            progress: progress,
            isSolved: isSolved,
            isOcclusionPaused: isOcclusionPaused,
            didEnterOcclusion: didEnterOcclusion
        )
    }

    mutating func reset() {
        elapsed = 0
        occlusionElapsed = 0
        wasOccluded = false
    }

    private func computeProgress(isConditionMet: Bool) -> Double {
        if holdDuration > 0 {
            return min(1.0, max(0.0, elapsed / holdDuration))
        }
        return isConditionMet ? 1.0 : 0.0
    }
}
