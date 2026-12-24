import Foundation

/// A rehearsal. Nothing here can award a puzzle, advance the map or ask for a microphone.
struct FirstLight {
    enum Act: Int, CaseIterable { case sling, flight, eclipse, sky, finished }
    private(set) var act: Act = .sling
    private(set) var tension = 0.0
    private(set) var offset = 0.0
    private(set) var collapse = 0.0
    private var baseline: Double?
    private var usingFinger = false

    static let releaseThreshold = 0.55
    static let pinchThreshold = 0.72

    mutating func pull(_ dy: Double) {
        guard act == .sling else { return }
        tension = min(1,max(0,dy/68))
    }

    mutating func launch() {
        guard act == .sling else { return }
        if tension >= Self.releaseThreshold { act = .flight }
        else { tension = 0 }
    }

    mutating func arrive() {
        guard act == .flight else { return }
        act = .eclipse
    }

    // Project gravity onto the short edge. Unlike roll alone, this stays
    // continuous across the upright attitude discontinuity.
    mutating func tilt(pitch: Double, roll: Double) {
        guard act == .eclipse, !usingFinger, pitch.isFinite, roll.isFinite else { return }
        let g = sin(roll)*cos(pitch)
        if let baseline { reveal((g-baseline)/0.34) }
        else { baseline = g }
    }

    mutating func sweep(_ dx: Double) {
        guard act == .eclipse else { return }
        usingFinger = true
        reveal(dx/84)
    }

    mutating func rebase() {
        guard act == .eclipse else { return }
        usingFinger = false
        baseline = nil
        offset = 0
    }

    private mutating func reveal(_ fraction: Double) {
        offset = max(-1,min(1,fraction))
        if abs(offset) >= 1 { act = .sky }
    }

    mutating func pinch(_ scale: Double, released: Bool) {
        guard act == .sky else { return }
        collapse = max(0,min(1,(1-scale)/(1-Self.pinchThreshold)))
        guard released else { return }
        if scale <= Self.pinchThreshold { act = .finished }
        else { collapse = 0 }
    }
}
