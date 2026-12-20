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

    init(
        activePuzzleID: String? = nil,
        progress: Double = 0.0,
        isSolved: Bool = false,
        solvedIDs: Set<String> = [],
        isOccluded: Bool = false,
        hostHoveredPuzzleID: String? = nil,
        timestamp: TimeInterval = 0
    ) {
        self.activePuzzleID = activePuzzleID
        self.progress = progress
        self.isSolved = isSolved
        self.solvedIDs = solvedIDs
        self.isOccluded = isOccluded
        self.hostHoveredPuzzleID = hostHoveredPuzzleID
        self.timestamp = timestamp
    }
}
