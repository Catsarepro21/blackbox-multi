import Foundation

struct SyncPacket: Codable, Equatable, Sendable {
    var activePuzzleID: String?
    var roundID: UUID? = nil
    var closeness: Double = 0
    var progress: Double
    var isSolved: Bool
    var solvedIDs: Set<String>
    var isOccluded: Bool
    var hostHoveredPuzzleID: String?
    var timestamp: TimeInterval
    var markerA: Double = 0
    var markerB: Double = 0
    var stage: Int = 0
    var stageCount: Int = 1
    var phase: Double = 0
    var counter: Int = 0
    var flagA: Bool = false
    var flagB: Bool = false

    init(
        activePuzzleID: String? = nil,
        progress: Double = 0.0,
        isSolved: Bool = false,
        solvedIDs: Set<String> = [],
        isOccluded: Bool = false,
        hostHoveredPuzzleID: String? = nil,
        timestamp: TimeInterval = 0,
        stage: Int = 0,
        stageCount: Int = 1,
        phase: Double = 0,
        counter: Int = 0,
        flagA: Bool = false,
        flagB: Bool = false
    ) {
        self.activePuzzleID = activePuzzleID
        self.progress = progress
        self.isSolved = isSolved
        self.solvedIDs = solvedIDs
        self.isOccluded = isOccluded
        self.hostHoveredPuzzleID = hostHoveredPuzzleID
        self.timestamp = timestamp
        self.stage = stage
        self.stageCount = max(1, stageCount)
        self.phase = phase
        self.counter = counter
        self.flagA = flagA
        self.flagB = flagB
    }
}
