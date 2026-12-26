import SwiftUI

/// Progress is rebuilt from the original save, separately for each map.
struct OrbitProgress: Equatable {
    let count: Int
    let total: Int
    let open: Int
    let solved: Set<String>
    let crowns: Set<Int>
    let next: Int?

    init(ids: [String], solvedIDs: Set<String>, unavailable: Set<String> = [], minimumOpen: Int = 4) {
        let won = solvedIDs.intersection(ids)
        let clusters = (ids.count + 2) / 3
        let remaining = ids.indices.filter { !won.contains(ids[$0]) && !unavailable.contains(ids[$0]) }
        // Saved floors use pre-insertion indices. Keep each existing trio available.
        let inserted = ids.contains(MetaPuzzle.dispatch.id) ? 1 : 0
        var limit = min(clusters, inserted + max(minimumOpen, 4 + (won.count + 1) / 2))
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

    // Map both old unlock frontiers onto the new order without granting solves.
    static func inheritedOpen(duo: Bool, saved: Set<String>) -> Int {
        let novaIDs = Set(NovaPuzzle.all.map(\.id))
        let items = Orbit.levels(duo).filter { !($0 is MetaPuzzle) }
        var floor = 4
        for legacyNova in [false, true] {
            let group = items.enumerated().filter { novaIDs.contains($0.element.id) == legacyNova }
            let count = group.filter { saved.contains($0.element.id) }.count
            let previous = 2 + (count + 1) / 2
            if let last = group.prefix(previous * 3).last {
                floor = max(floor, last.offset / 3 + 1)
            }
        }
        return floor
    }

    func allows(_ id: String, cluster: Int) -> Bool {
        cluster < open || solved.contains(id)
    }
}

/// Each pearl represents one constellation. Completed triples acquire a gold halo.
struct OrbitTrail: View {
    let progress: OrbitProgress
    let duo: Bool
    var highlighted: Int? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: progress.total > 16 ? 4 : 6) {
                ForEach(0..<progress.total, id: \.self) { i in
                    let color = OrbitPalette.ordered[(i + (duo ? 2 : 0)) % OrbitPalette.ordered.count]
                    Circle()
                        .fill(i < progress.open ? color : Color.white.opacity(0.17))
                        .frame(width: 5, height: 5)
                        .overlay {
                            if highlighted == i {
                                Circle().fill(Color.white).frame(width:7,height:7)
                                    .shadow(color:color,radius:4)
                            } else if progress.crowns.contains(i) {
                                Circle().stroke(OrbitPalette.solarAmber, lineWidth: 1).padding(-1.5)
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


struct FirstStarBeacon: View {
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var expand = false

    var body: some View {
        Circle().stroke(OrbitPalette.solarAmber,lineWidth:1.4)
            .frame(width:54,height:54)
            .scaleEffect(expand ? 1.36 : 1)
            .opacity(expand ? 0.18 : 1)
            .onAppear {
                if !reduced {
                    withAnimation(.easeInOut(duration:1.15).repeatForever()) { expand = true }
                }
            }
    }
}
