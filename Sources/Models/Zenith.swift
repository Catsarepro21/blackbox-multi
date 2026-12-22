import Foundation

/// The finale is independent of either multiplayer role. Its three lenses
/// remember alignment individually, then return the player to the start.
struct Zenith {
    static let unlockCount = 18
    static func unlocked(_ solved: Set<String>) -> Bool {
        PuzzleRegistry.all.lazy.filter { solved.contains($0.id) }.prefix(unlockCount).count == unlockCount
    }

    private(set) var stage = 0
    private(set) var dwell = 0.0
    private(set) var originalLight: Double?
    private(set) var values = [0.0, 0.0, 0.0]
    var finished: Bool { stage == 4 }
    var progress: Double { min(1, dwell / 0.5) }

    mutating func interrupt() { dwell = 0 }

    mutating func sample(_ t: TelemetryPacket, dt: Double) {
        guard !finished else { return }
        let light = Double(t.screenBrightness)
        if originalLight == nil { originalLight = light }
        let origin = originalLight ?? light
        let target = origin > 0.5 ? 0.23 : 0.77
        let offsets = [t.roll - 0.55, t.pitch - 0.78, (light - target) * 2]
        if stage < 3 {
            values = offsets.enumerated().map { $0.offset < stage ? 0 : $0.element }
        } else {
            values = [t.roll, t.pitch, (light - origin) * 2]
        }
        let aligned = stage < 3 ? abs(values[stage]) < 0.16 :
            (t.gravityZ < -0.9 && values.allSatisfy { abs($0) < 0.19 })
        dwell = aligned ? dwell + min(0.12, max(0, dt)) : 0
        if dwell >= 0.5 {
            if stage < 3 { values[stage] = 0 }
            stage += 1
            dwell = 0
        }
    }
}
