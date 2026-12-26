import SwiftUI

/// A signal is measured only on the phone assigned to it.
enum NovaSignal: String, Sendable {
    case bank, lift, face, still, shade, gain, veil, cell, cord, hush, snap, turn, pulse, echo, twin, inverse, blend, compass
    case slide, spin, flick, rub, mix, recall, crease, stamp, balance, shadow
    var hardware: SensorCapability {
        switch self {
        case .shade, .gain, .echo, .twin, .inverse, .blend: return .screenAndVolume
        case .veil: return .proximity
        case .cell, .cord: return .batteryAndPower
        case .hush: return .microphone
        case .snap: return .systemEvents
        case .slide, .spin, .flick, .rub, .mix, .recall, .crease, .stamp, .balance, .shadow: return []
        case .pulse: return []
        default: return .motion
        }
    }

    func reading(_ t: TelemetryPacket, _ other: TelemetryPacket, _ s: PuzzleSessionState) -> Double {
        switch self {
        case .slide, .spin, .flick, .rub, .mix, .recall, .crease, .stamp, .balance, .shadow: return t.localGesture == true ? 1 : 0
        case .bank: return t.roll
        case .lift: return t.pitch
        case .face: return t.gravityZ
        case .still: return t.userAccelerationMagnitude
        case .shade: return Double(t.screenBrightness)
        case .gain: return Double(t.outputVolume)
        case .veil: return t.isProximityCovered ? 1 : 0
        case .cell: return t.isLowPowerMode ? 1 : 0
        case .cord: return t.isCharging ? 1 : 0
        case .hush: return Double(t.micDecibels)
        case .snap: return t.didTakeScreenshot ? 1 : 0
        case .turn: return atan2(sin(t.yaw - s.markerA), cos(t.yaw - s.markerA))
        case .pulse: return s.totalElapsed.truncatingRemainder(dividingBy: 4) / 4
        case .echo: return Double(t.screenBrightness) - s.markerB
        case .twin: return Double(t.outputVolume - other.screenBrightness)
        case .inverse: return Double(t.screenBrightness + t.outputVolume)
        case .blend: return Double(t.screenBrightness - t.outputVolume)
        case .compass: return abs(t.roll) + abs(t.pitch)
        }
    }

    var scale: ClosedRange<Double> {
        switch self {
        case .bank, .lift: return -1.6...1.6
        case .face, .echo, .twin, .blend: return -1...1
        case .inverse, .compass: return 0...2
        case .turn: return -Double.pi...Double.pi
        case .hush: return -65...0
        default: return 0...1
        }
    }
    var icon: String {
        switch self {
        case .slide, .spin, .flick, .rub, .mix, .recall, .crease, .stamp, .balance, .shadow: return "hand.point.up.left.fill"
        case .bank: return "rotate.3d"
        case .lift, .face, .compass: return "iphone"
        case .still: return "waveform.path"
        case .shade, .echo: return "sun.max"
        case .gain, .twin, .inverse, .blend: return "speaker.wave.2"
        case .veil: return "hand.raised.fill"
        case .cell: return "battery.25"
        case .cord: return "powerplug"
        case .hush: return "mic"
        case .snap: return "viewfinder"
        case .turn: return "gyroscope"
        case .pulse: return "clock"
        }
    }
}

struct NovaGate: Sendable {
    let signal: NovaSignal
    let range: ClosedRange<Double>
    let partner: Bool
    init(_ signal: NovaSignal, _ low: Double, _ high: Double, _ partner: Bool = false) {
        self.signal = signal
        range = low...high
        self.partner = partner
    }
    func cue(_ a: TelemetryPacket, _ b: TelemetryPacket, _ s: PuzzleSessionState) -> DiscoveryCue {
        let x = signal.reading(partner ? b : a, partner ? a : b, s)
        var action = x < range.lowerBound ? "arrow.up" : "arrow.down"
        switch signal {
        case .bank, .turn: action = x < range.lowerBound ? "arrow.right" : "arrow.left"
        case .slide, .balance, .flick: action = "arrow.left.and.right"
        case .spin: action = "arrow.clockwise"
        case .rub: action = "scribble"
        case .recall: action = "eye"
        case .mix, .stamp, .shadow: action = "hand.tap"
        case .crease: action = "arrow.up.left"
        case .snap: action = "camera"
        case .still, .pulse: action = "pause.fill"
        case .twin, .blend, .inverse: action = "sun.max"
        case .veil: action = range.lowerBound == 1 ? "hand.raised" : "arrow.up"
        default: break
        }
        if range.contains(x) { action = "checkmark" }
        return DiscoveryCue(signal.icon, action, x, range, scale: signal.scale)
    }
}

struct NovaBeat: Sendable {
    let duration: Double
    let gates: [NovaGate]
    init(_ duration: Double, _ gates: NovaGate...) {
        self.duration = duration
        self.gates = gates
    }
}

struct NovaPuzzle: CoopPuzzle {
    let id: String
    let mode: PuzzleMode
    let shape: Int
    let clue: String
    let beats: [NovaBeat]
    var handsOn: Bool { mode == .solo && beats[0].gates[0].signal.hardware.isEmpty && beats[0].gates[0].signal != .pulse }
    var accentColor: Color { OrbitPalette.ordered[shape % OrbitPalette.ordered.count] }
    var stageCount: Int { beats.count }
    var holdDuration: Double { 0.1 }
    var glyph: String { beats[0].gates[0].signal.icon }
    var requiredCapabilities: SensorCapability { requiredCapabilities(for: .alpha).union(requiredCapabilities(for: .beta)) }
    func requiredCapabilities(for role: PlayerRole) -> SensorCapability {
        var result: SensorCapability = []
        for beat in beats {
            for gate in beat.gates where gate.partner == (role == .beta) { result.formUnion(gate.signal.hardware) }
        }
        return result
    }

    func gates(_ state: PuzzleSessionState) -> [NovaGate] {
        beats[min(beats.count-1, max(0,state.stage))].gates
    }

    func evaluate(alpha a: TelemetryPacket, beta b: TelemetryPacket, uwb: UWBState) -> PuzzleEvaluation {
        var state = PuzzleSessionState()
        return step(alpha: a, beta: b, uwb: uwb, deltaTime: 0, state: &state)
    }

    func step(alpha a: TelemetryPacket, beta b: TelemetryPacket, uwb: UWBState,
              deltaTime dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        s.stageCount = stageCount
        if s.flagB { return PuzzleEvaluation(isConditionMet: true, closeness: 1) }
        let elapsed = min(0.15, max(0, dt))
        s.totalElapsed += elapsed
        let beat = beats[s.stage]
        let cues = beat.gates.map { $0.cue(a, b, s) }
        // Screenshot notifications stay high for two seconds. Count the leading
        // edge once, so an early picture cannot drift into a later target.
        let fresh = beat.gates.allSatisfy { gate in
            guard gate.signal == .snap else { return true }
            return s.counter & (gate.partner ? 2 : 1) == 0
        }
        s.counter = (a.didTakeScreenshot ? 1 : 0) | (b.didTakeScreenshot ? 2 : 0)
        let aligned = fresh && cues.allSatisfy { $0.aligned }
        let justCovered = a.isProximityCovered && !s.flagA
        s.flagA = a.isProximityCovered
        let gap = cues.map { max(0, $0.band.lowerBound - $0.value, $0.value - $0.band.upperBound) }.max() ?? 1
        let instant = handsOn || beat.gates.contains { $0.signal == .snap }
        switch (id, s.stage) {
        case ("hourglass", 1):
            // A level glass pauses. Tipping back pours the sand in reverse.
            if aligned { s.stageElapsed += elapsed }
            else if a.pitch < -0.2 { s.stageElapsed = max(0, s.stageElapsed - elapsed * 1.4) }
        case ("breath", 1):
            // The balloon keeps air through short gaps and leaks faster if overblown.
            let rate = aligned ? 1.0 : (a.micDecibels > -17 ? -2 : -0.42)
            s.stageElapsed = max(0, s.stageElapsed + elapsed * rate)
        case ("firefly", 2), ("umbra", 2):
            s.stageElapsed = aligned && justCovered ? beat.duration : 0
        case ("snowglobe", 2):
            // Disturbances lift some settled snow, proportional to the impulse.
            if aligned { s.stageElapsed += elapsed }
            else if a.gravityZ > -0.65 { s.stageElapsed = 0 }
            else { s.stageElapsed = max(0, s.stageElapsed - 5*elapsed*a.userAccelerationMagnitude) }
        case ("kite", _), ("rudder", _), ("ratchet", _):
            // Fly through gates or click through detents without stopping at each one.
            s.stageElapsed = aligned ? beat.duration : 0
        case ("drawbridge", 1), ("conductor", 0):
            // Carry partial progress while the second player corrects their position.
            s.stageElapsed = max(0, s.stageElapsed + elapsed * (aligned ? 1 : -0.6))
        default:
            s.stageElapsed = aligned ? (instant ? beat.duration : s.stageElapsed + elapsed) : 0
        }
        s.phase = min(1, s.stageElapsed / beat.duration)
        if s.phase >= 1 {
            if s.stage == 0 {
                s.markerA = a.yaw
                s.markerB = Double(a.screenBrightness)
            }
            if s.stage == beats.count - 1 {
                s.flagB = true
            } else {
                s.stage += 1
                s.phase = 0
                s.stageElapsed = 0
            }
        }
        return PuzzleEvaluation(isConditionMet: s.flagB, closeness: max(0, 1 - gap * 2))
    }
}
