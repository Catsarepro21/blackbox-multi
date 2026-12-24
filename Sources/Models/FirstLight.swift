import Foundation

/// Keyhole is the opening puzzle and the real second star of the first trio.
/// Two spring catches retain their light independently, in either order.
struct FirstLight {
    static let id = "keyhole"
    static let travel = 0.45
    static let limit = 1.09
    private(set) var left = false
    private(set) var right = false
    private(set) var bestLeft = 0.0
    private(set) var bestRight = 0.0
    private(set) var position = 0.0
    private(set) var holding = false
    private(set) var feedback = 0
    var complete: Bool { left && right }
    var count: Int { (left ? 1 : 0)+(right ? 1 : 0) }

    static func displacement(_ sample: TelemetryPacket) -> Double {
        guard sample.pitch.isFinite, sample.roll.isFinite else { return 0 }
        // Sideways gravity remains continuous even when roll wraps at ±pi.
        let x = sin(sample.roll)*cos(sample.pitch)
        return max(-1,min(1,x/travel))
    }

    mutating func sample(_ pose: TelemetryPacket) {
        guard !holding else { return }
        move(to:Self.displacement(pose))
    }

    mutating func drag(_ distance: Double) {
        guard distance.isFinite else { return }
        holding = true
        move(to:max(-1,min(1,distance/105)))
    }

    mutating func release() { holding = false }

    private mutating func move(to x: Double) {
        guard !complete else { return }
        position = x
        let previous = x<0 ? bestLeft : bestRight
        let extent = abs(x)
        guard extent > previous else { return }
        // Only new ground ticks. Jitter near a tooth cannot buzz continuously.
        if Int(extent*3) > Int(previous*3) { feedback += 1 }
        if x<0 {
            bestLeft = extent
            left = extent >= 1
        } else {
            bestRight = extent
            right = extent >= 1
        }
    }
}
