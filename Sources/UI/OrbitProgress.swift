import SwiftUI

/// Progress is rebuilt from the original save, separately for each map.
struct OrbitProgress: Equatable {
    let count: Int
    let total: Int
    let open: Int
    let solved: Set<String>
    let crowns: Set<Int>
    let next: Int?

    init(ids: [String], solvedIDs: Set<String>, unavailable: Set<String> = []) {
        let won = solvedIDs.intersection(ids)
        let clusters = (ids.count + 2) / 3
        let remaining = ids.indices.filter { !won.contains(ids[$0]) && !unavailable.contains(ids[$0]) }
        var limit = min(clusters, 2 + (won.count + 1) / 2)
        // If every remaining open puzzle needs missing hardware, expose the next playable group.
        if let first = remaining.first { limit = max(limit, first / 3 + 1) }
        let visible = remaining.filter { $0 / 3 < limit }
        let newest = visible.last.map { $0 / 3 }
        next = visible.first { $0 / 3 == newest }
        count = won.count
        total = clusters
        open = limit
        solved = won
        crowns = Set((0..<clusters).filter { cluster in
            ids.dropFirst(cluster * 3).prefix(3).allSatisfy { won.contains($0) }
        })
    }

    func allows(_ id: String, cluster: Int) -> Bool {
        cluster < open || solved.contains(id)
    }
}

/// Each pearl represents one constellation. Completed triples acquire a gold halo.
struct OrbitTrail: View {
    let progress: OrbitProgress
    let duo: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                ForEach(0..<progress.total, id: \.self) { i in
                    let color = OrbitPalette.ordered[(i + (duo ? 2 : 0)) % OrbitPalette.ordered.count]
                    Circle()
                        .fill(i < progress.open ? color : Color.white.opacity(0.17))
                        .frame(width: 6, height: 6)
                        .overlay {
                            if progress.crowns.contains(i) {
                                Circle().stroke(OrbitPalette.solarAmber, lineWidth: 1).padding(-2)
                            }
                        }
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 26)
            .background(.black.opacity(0.87), in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.12)))
            .frame(height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Find next puzzle")
        .accessibilityValue("\(progress.count) solved. \(progress.open) of \(progress.total) constellations open. \(progress.crowns.count) complete.")
    }
}
