import Foundation

/// Transient local feedback. No readings or hint history are persisted.
struct OrbitGuidance {
    private var reference: [Double] = []
    private var experiments = 0
    private var near = false
    private var cooldown = 0.0
    private var stage = -1
    private(set) var bonus = 0

    mutating func sample(_ values: [Double], stage: Int, closeness: Double,
                         holding: Bool, dt: Double) -> Bool {
        cooldown = max(0, cooldown - dt)
        if self.stage != stage || values.count != reference.count {
            self.stage = stage
            reference = values
            experiments = 0
            near = closeness >= 0.8
            return false
        }
        if zip(reference, values).contains(where: { abs($0.0 - $0.1) >= 0.12 }) {
            reference = values
            experiments += 1
            if experiments == 3 { bonus = max(bonus, 12) }
            if experiments == 8 { bonus = max(bonus, 36) }
        }
        if closeness < 0.64 { near = false }
        guard !near, closeness >= 0.8 else { return false }
        near = true
        guard !holding, cooldown == 0, experiments > 0 else { return false }
        cooldown = 2
        return true
    }

    static func tier(seconds: Int, bonus: Int) -> Int {
        // Never accelerate the final hint highlight.
        seconds >= 120 ? 3 : min(2, DiscoveryCue.tier(Double(seconds + bonus)))
    }
}

struct InterruptedRound {
    let puzzle: String
    let round: UUID
    let peer: String
    let time: TimeInterval

    func matches(_ previous: UUID?, peer: String?, now: TimeInterval) -> Bool {
        round == previous && self.peer == peer && now >= time && now - time <= 30
    }
}
