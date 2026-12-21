import XCTest
@testable import BlackboxMulti

final class ConstellationLayoutTests: XCTestCase {
    func testAll102PuzzlesHaveNonOverlapping2DCoordinates() {
        for duo in [false, true] {
            let ids = Orbit.levels(duo).map(\.id)
            let graph = ConstellationLayout.buildGraph(for: ids, duo: duo)
            XCTAssertEqual(graph.nodes.count, ids.count)
            XCTAssertFalse(graph.filaments.isEmpty)

            for i in 0..<graph.nodes.count {
                let a = graph.nodes[i].position
                XCTAssertTrue(a.x.isFinite && a.y.isFinite)
                for j in (i + 1)..<graph.nodes.count {
                    let b = graph.nodes[j].position
                    let dist = hypot(a.x - b.x, a.y - b.y)
                    XCTAssertGreaterThan(dist, 64.0, "Nodes \(graph.nodes[i].id) and \(graph.nodes[j].id) are too close (\(dist)pt)")
                }
            }
        }
    }

    func testScalesTo150FuturePuzzlesWithoutOverlap() {
        let syntheticIDs = (0..<156).map { "future-puzzle-\($0)" }
        for duo in [false, true] {
            let graph = ConstellationLayout.buildGraph(for: syntheticIDs, duo: duo)
            XCTAssertEqual(graph.nodes.count, 156)
            XCTAssertGreaterThan(graph.worldBounds.width, 1000)
            XCTAssertGreaterThan(graph.worldBounds.height, 1000)

            for i in 0..<graph.nodes.count {
                let a = graph.nodes[i].position
                for j in (i + 1)..<graph.nodes.count {
                    let b = graph.nodes[j].position
                    let dist = hypot(a.x - b.x, a.y - b.y)
                    XCTAssertGreaterThan(dist, 56.0, "150+ layout overlap between \(i) and \(j): \(dist)pt")
                }
            }
        }
    }

    func testAll7CompletionFamiliesAreRepresentedAcross102Puzzles() {
        let families = Set(PuzzleRegistry.all.map { CompletionFamily.family(for: $0.id) })
        XCTAssertEqual(families.count, CompletionFamily.allCases.count)
    }
}
