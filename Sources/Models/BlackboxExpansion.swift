import Foundation
import CoreGraphics

// MARK: - Multi-Light Partial-Win Architecture

enum MultiLightEvent: Equatable, Sendable {
    case none
    case partialIgnited(indices: [Int], litCount: Int)
    case allSolved(totalLights: Int)
}

/// Monotonic multi-light progress model inspired by Blackbox's multi-bulb puzzles.
/// Supports both sequential stages and any-order bitmask lock-in.
struct MultiLightProgress: Equatable, Sendable {
    let totalLights: Int
    private(set) var litMask: UInt64 = 0
    private(set) var closeness: [Double]

    init(totalLights: Int) {
        let clamped = max(1, min(63, totalLights))
        self.totalLights = clamped
        self.closeness = Array(repeating: 0.0, count: clamped)
    }

    var fullMask: UInt64 {
        (UInt64(1) << UInt64(totalLights)) - 1
    }

    var litCount: Int {
        (litMask & fullMask).nonzeroBitCount
    }

    var isAllSolved: Bool {
        (litMask & fullMask) == fullMask
    }

    func isLit(_ index: Int) -> Bool {
        guard index >= 0 && index < totalLights else { return false }
        return (litMask & (UInt64(1) << UInt64(index))) != 0
    }

    /// Monotonically latches newly ignited lights from a bitmask + per-light closeness array.
    @discardableResult
    mutating func apply(mask: UInt64, liveCloseness: [Double]) -> MultiLightEvent {
        let validMask = mask & fullMask
        let previous = litMask
        litMask |= validMask

        for i in 0..<totalLights {
            if isLit(i) {
                closeness[i] = 1.0
            } else if i < liveCloseness.count {
                closeness[i] = min(1.0, max(0.0, liveCloseness[i]))
            }
        }

        let delta = litMask & ~previous
        guard delta != 0 else { return .none }

        var newlyLit: [Int] = []
        for i in 0..<totalLights where (delta & (UInt64(1) << UInt64(i))) != 0 {
            newlyLit.append(i)
        }
        if isAllSolved {
            return .allSolved(totalLights: totalLights)
        }
        return .partialIgnited(indices: newlyLit, litCount: litCount)
    }

    /// Convenience adapter for sequential multi-stage puzzles.
    @discardableResult
    mutating func applySequential(stage: Int, stageCloseness: Double, solved: Bool) -> MultiLightEvent {
        var mask: UInt64 = 0
        let completedCount = solved ? totalLights : min(totalLights, max(0, stage))
        if completedCount > 0 {
            mask = (UInt64(1) << UInt64(completedCount)) - 1
        }
        var live = Array(repeating: 0.0, count: totalLights)
        if !solved && stage >= 0 && stage < totalLights {
            live[stage] = min(1.0, max(0.0, stageCloseness))
        }
        return apply(mask: mask, liveCloseness: live)
    }
}

// MARK: - Tactile Juice: "No Touching" Recoil & Analog Discovery Curve

struct RecoilRipple: Identifiable, Equatable, Sendable {
    let id: UUID
    let origin: CGPoint
    let createdAt: TimeInterval

    init(id: UUID = UUID(), origin: CGPoint, createdAt: TimeInterval) {
        self.id = id
        self.origin = origin
        self.createdAt = createdAt
    }
}

enum OrbitPhysics {
    /// Non-linear analog discovery curve so even early 5-10% sensor motion visibly reacts.
    static func analogResponse(_ raw: Double) -> Double {
        let clamped = min(1.0, max(0.0, raw))
        return pow(clamped, 0.72)
    }

    /// Apple-style rubber-band resistance curve for elastic overscroll and gesture limits.
    static func rubberBand(_ distance: CGFloat, dimension: CGFloat, coefficient: CGFloat = 0.55) -> CGFloat {
        guard dimension > 0 else { return 0 }
        let absD = abs(distance)
        let banded = (absD * dimension * coefficient) / (dimension + coefficient * absD)
        return distance < 0 ? -banded : banded
    }

    /// Computes a gentle opposite-direction kick (6-10 pt) when tapping a sensor-only puzzle canvas.
    static func recoilKick(tap: CGPoint, canvasSize: CGSize, combo: Int) -> CGSize {
        let center = CGPoint(x: canvasSize.width * 0.5, y: canvasSize.height * 0.5)
        let dx = center.x - tap.x
        let dy = center.y - tap.y
        let length = hypot(dx, dy)
        let magnitude = min(11.0, 6.0 + CGFloat(max(0, combo - 1)) * 1.8)
        guard length > 1.0 else {
            return CGSize(width: 0, height: -magnitude)
        }
        return CGSize(width: (dx / length) * magnitude, height: (dy / length) * magnitude)
    }
}

// MARK: - Cryptic Hint & Sparkle Economy (Zero-Paywall)

enum HintTier: Int, CaseIterable, Codable, Comparable, Sendable {
    case whisper = 1
    case nudge = 2
    case solution = 3

    static func < (lhs: HintTier, rhs: HintTier) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var title: String {
        switch self {
        case .whisper:  return "I · WHISPER"
        case .nudge:    return "II · NUDGE"
        case .solution: return "III · SOLUTION"
        }
    }

    var holdPrompt: String {
        switch self {
        case .whisper:  return "Hold to catch a whisper"
        case .nudge:    return "No shame here — hold for a nudge"
        case .solution: return "Hold to light the whole path"
        }
    }

    var sparkleCost: Int {
        switch self {
        case .whisper:  return 1
        case .nudge:    return 1
        case .solution: return 2
        }
    }

    func holdDuration(freeFallback: Bool) -> TimeInterval {
        if freeFallback {
            switch self {
            case .whisper:  return 1.8
            case .nudge:    return 2.2
            case .solution: return 2.8
            }
        }
        switch self {
        case .whisper:  return 0.65
        case .nudge:    return 0.90
        case .solution: return 1.25
        }
    }
}

enum HintUnlockResult: Equatable, Sendable {
    case alreadyUnlocked
    case spentSparkles(Int)
    case freeFallbackHold
    case lockedByPrerequisite(HintTier)
}

struct HintSparkleLedger: Codable, Equatable, Sendable {
    static let defaultStartingSparkles = 3
    static let starSolveReward = 1
    static let constellationCrownReward = 2

    var sparkles: Int
    var highestTierByPuzzle: [String: HintTier]
    var rewardedStars: Set<String>
    var rewardedConstellations: Set<String>

    init(
        sparkles: Int = defaultStartingSparkles,
        highestTierByPuzzle: [String: HintTier] = [:],
        rewardedStars: Set<String> = [],
        rewardedConstellations: Set<String> = []
    ) {
        self.sparkles = max(0, sparkles)
        self.highestTierByPuzzle = highestTierByPuzzle
        self.rewardedStars = rewardedStars
        self.rewardedConstellations = rewardedConstellations
    }

    func isUnlocked(_ tier: HintTier, for puzzleID: String) -> Bool {
        guard let highest = highestTierByPuzzle[puzzleID] else { return false }
        return tier <= highest
    }

    func canUnlock(_ tier: HintTier, for puzzleID: String) -> HintUnlockResult {
        if isUnlocked(tier, for: puzzleID) { return .alreadyUnlocked }
        if let prev = HintTier(rawValue: tier.rawValue - 1), !isUnlocked(prev, for: puzzleID) {
            return .lockedByPrerequisite(prev)
        }
        if sparkles >= tier.sparkleCost {
            return .spentSparkles(tier.sparkleCost)
        }
        return .freeFallbackHold
    }

    @discardableResult
    mutating func unlock(_ tier: HintTier, for puzzleID: String) -> HintUnlockResult {
        let decision = canUnlock(tier, for: puzzleID)
        switch decision {
        case .spentSparkles(let cost):
            sparkles = max(0, sparkles - cost)
            highestTierByPuzzle[puzzleID] = tier
        case .freeFallbackHold:
            highestTierByPuzzle[puzzleID] = tier
        case .alreadyUnlocked, .lockedByPrerequisite:
            break
        }
        return decision
    }

    @discardableResult
    mutating func awardStarSolve(_ puzzleID: String) -> Int {
        guard rewardedStars.insert(puzzleID).inserted else { return 0 }
        sparkles += Self.starSolveReward
        return Self.starSolveReward
    }

    @discardableResult
    mutating func awardConstellationCrown(_ constellationKey: String) -> Int {
        guard rewardedConstellations.insert(constellationKey).inserted else { return 0 }
        sparkles += Self.constellationCrownReward
        return Self.constellationCrownReward
    }
}
