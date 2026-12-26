import Foundation

enum PuzzleRegistry {
    static let originals: [any CoopPuzzle] = [
        // 2-Player Co-Op Levels (3 original)
        TetherPuzzle(),
        EquivalentExchangePuzzle(),
        BlindAndLoudPuzzle(),
        // 1-Player Solo Levels (3 original)
        ContrastSoloPuzzle(),
        StillnessSoloPuzzle(),
        PolaritySoloPuzzle()
    ]
    + FieldPuzzle.levels.map { $0 as any CoopPuzzle }
    + SettingsPuzzle.allCases.map { $0 as any CoopPuzzle }
    + KineticSoloPuzzle.all.map { $0 as any CoopPuzzle }
    + KineticCoopPuzzle.all.map { $0 as any CoopPuzzle }
    + NovaPuzzle.all.map { $0 as any CoopPuzzle }
    + MetaPuzzle.allCases.map { $0 as any CoopPuzzle }

    static let all: [any CoopPuzzle] = originals.map { puzzle -> any CoopPuzzle in
        if let outside = OutsidePuzzle.index[puzzle.id] { return outside }
        return puzzle
    } + OutsidePuzzle.discoveries.map { $0 as any CoopPuzzle }
      + BlackboxPuzzle.allCases.map { $0 as any CoopPuzzle }

    static var coopPuzzles: [any CoopPuzzle] {
        all.filter { $0.mode == .coop }
    }

    static var soloPuzzles: [any CoopPuzzle] {
        all.filter { $0.mode == .solo }
    }

    private static let byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    static func puzzle(for id: String) -> (any CoopPuzzle)? {
        byID[id]
    }
}
