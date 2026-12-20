import Foundation

/// Per-round mutable state for multi-stage, rhythmic, impulse, and timed puzzles.
/// Owned by `PuzzleEngine`, reset on enter/exit, and synced to guests via `SyncPacket`.
struct PuzzleSessionState: Codable, Equatable, Sendable {
    var stage: Int = 0
    var stageCount: Int = 1
    var stageElapsed: TimeInterval = 0
    var totalElapsed: TimeInterval = 0
    var phase: Double = 0
    var counter: Int = 0
    var markerA: Double = 0
    var markerB: Double = 0
    var flagA: Bool = false
    var flagB: Bool = false

    init(
        stage: Int = 0,
        stageCount: Int = 1,
        stageElapsed: TimeInterval = 0,
        totalElapsed: TimeInterval = 0,
        phase: Double = 0,
        counter: Int = 0,
        markerA: Double = 0,
        markerB: Double = 0,
        flagA: Bool = false,
        flagB: Bool = false
    ) {
        self.stage = stage
        self.stageCount = max(1, stageCount)
        self.stageElapsed = stageElapsed
        self.totalElapsed = totalElapsed
        self.phase = phase
        self.counter = counter
        self.markerA = markerA
        self.markerB = markerB
        self.flagA = flagA
        self.flagB = flagB
    }
}
