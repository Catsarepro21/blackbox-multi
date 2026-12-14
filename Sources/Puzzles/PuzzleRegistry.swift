import Foundation

enum PuzzleRegistry {
    static let all: [any CoopPuzzle] = [
        TetherPuzzle(),
        EquivalentExchangePuzzle(),
        BlindAndLoudPuzzle()
    ]

    static func puzzle(for id: String) -> (any CoopPuzzle)? {
        all.first { $0.id == id }
    }
}
