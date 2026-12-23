import SwiftUI

/// Each signal has an acceptance band and a wider approach band for visual feedback.
struct FieldPuzzle: CoopPuzzle {
    enum Signal: String, Sendable {
        case pitch, roll, light, sound, power, charge, cover, field, quiet, face, difference, mirror, balance, parallel

        var sensors: SensorCapability {
            switch self {
            case .light, .sound, .difference, .balance: return .screenAndVolume
            case .power, .charge: return .batteryAndPower
            case .cover: return .proximity
            case .field: return .magnetometer
            default: return .motion
            }
        }

        var shared: Bool {
            switch self {
            case .difference, .mirror, .balance, .parallel: return true
            default: return false
            }
        }

        func read(_ a: TelemetryPacket, _ b: TelemetryPacket) -> Double {
            switch self {
            case .pitch: return a.pitch
            case .roll: return a.roll
            case .light: return Double(a.screenBrightness)
            case .sound: return Double(a.outputVolume)
            case .power: return a.isLowPowerMode ? 1 : 0
            case .charge: return a.isCharging ? 1 : 0
            case .cover: return a.isProximityCovered ? 1 : 0
            case .field: return a.magneticFieldMicroTesla
            case .quiet: return a.userAccelerationMagnitude
            case .face: return a.gravityZ
            case .difference: return Double(abs(a.screenBrightness - b.screenBrightness))
            case .mirror: return abs(a.roll + b.roll)
            case .balance: return Double(a.screenBrightness + b.screenBrightness)
            case .parallel: return abs(a.pitch - b.pitch)
            }
        }
    }

    struct Target: Sendable {
        let signal: Signal
        let band: ClosedRange<Double>
        let beta: Bool
        init(_ signal: Signal, _ band: ClosedRange<Double>, _ beta: Bool = false) {
            self.signal = signal
            self.band = band
            self.beta = beta
        }

        func score(_ a: TelemetryPacket, _ b: TelemetryPacket) -> Double {
            let value = beta ? signal.read(b, a) : signal.read(a, b)
            let gap = max(0, band.lowerBound - value, value - band.upperBound)
            let scale = signal == .field ? 100.0 : (signal == .quiet ? 0.2 : 1)
            return max(0, 1 - gap / scale)
        }
    }

    let id: String
    let mode: PuzzleMode
    let symbol: String
    let hint: String
    let targets: [Target]
    let holdDuration: TimeInterval
    var glyph: String { symbol }
    var clue: String { hint }
    var accentColor: Color { mode == .solo ? SwissTheme.cobalt : SwissTheme.vermilion }
    var requiredCapabilities: SensorCapability {
        targets.reduce(SensorCapability()) { $0.union($1.signal.sensors) }
    }

    func requiredCapabilities(for role: PlayerRole) -> SensorCapability {
        guard mode == .coop else { return requiredCapabilities }
        return targets.reduce(into: SensorCapability()) { result, target in
            if target.signal.shared || target.beta == (role == .beta) {
                result.formUnion(target.signal.sensors)
            }
        }
    }

    init(_ id: String, _ mode: PuzzleMode, _ symbol: String, _ hint: String,
         _ duration: Double, _ targets: Target...) {
        self.id = id
        self.mode = mode
        self.symbol = symbol
        self.hint = hint
        self.holdDuration = duration
        self.targets = targets
    }

    func evaluate(alpha: TelemetryPacket, beta: TelemetryPacket, uwb: UWBState) -> PuzzleEvaluation {
        if id == "reserve" {
            let gap = abs(Double(alpha.screenBrightness) - Double(alpha.batteryLevel))
            return PuzzleEvaluation(isConditionMet: alpha.isLowPowerMode && Self.reserveBand(alpha.batteryLevel).contains(Double(alpha.screenBrightness)),
                                    closeness: alpha.isLowPowerMode ? min(1, 1.075 - gap) : 0)
        }
        let scores = targets.map { $0.score(alpha, beta) }
        return PuzzleEvaluation(isConditionMet: scores.allSatisfy { $0 == 1 },
                                closeness: scores.reduce(0, +) / Double(scores.count))
    }

    var stageCount: Int {
        switch id {
        case "keystone", "mirror", "anchor": return 3
        case "port", "blackout", "eclipse", "twins", "bookends", "right-angle": return 2
        default: return 1
        }
    }

    static let stars = [CGPoint(x: 0.5, y: 0.5), CGPoint(x: -0.5, y: 0.5), CGPoint(x: 0, y: -0.26)]
    static let captureRadius = 0.17

    func step(alpha a: TelemetryPacket, beta b: TelemetryPacket, uwb: UWBState,
              deltaTime dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        state.stageCount = stageCount
        state.totalElapsed += max(0, dt)
        if let value = sequence(a, b, dt, &state) { return value }
        func result(_ ok: Bool, _ score: Double) -> PuzzleEvaluation {
            PuzzleEvaluation(isConditionMet: ok, closeness: score)
        }
        switch id {
        case "port":
            if state.stage == 0 {
                if a.roll <= -0.52 && abs(a.roll) < 1.65 && abs(a.pitch) < 1.1 { state.stage = 1 }
                return result(false, -a.roll / 0.52)
            }
            if (0.42...1.65).contains(a.roll) && abs(a.pitch) < 1.1 { state.flagA = true }
            if state.flagA { state.phase = min(1, state.phase + dt / 0.52) }
            return result(state.phase >= 1, state.flagA ? 1 : (a.roll + 0.52) / 0.94)
        case "keystone":
            var distance = Double.infinity
            for (i, star) in Self.stars.enumerated() where state.counter & (1 << i) == 0 {
                let gap = hypot(a.roll - Double(star.x), a.pitch - Double(star.y))
                distance = min(distance, gap)
                if gap <= Self.captureRadius {
                    state.counter |= 1 << i
                    state.stage = min(2, state.counter.nonzeroBitCount)
                }
            }
            return result(state.counter == 7, state.counter == 7 ? 1 : 1 - distance / 0.75)
        case "eclipse", "blackout":
            if state.stage == 0 {
                let initial = evaluate(alpha: a, beta: b, uwb: uwb)
                state.stageElapsed = initial.isConditionMet ? state.stageElapsed + dt : 0
                if state.stageElapsed >= 0.18 { state.stage = 1 }
                return result(false, initial.closeness)
            }
            if id == "eclipse" {
                return result(!a.isProximityCovered, a.isProximityCovered ? 0 : 1)
            }
            let bright = Double(a.screenBrightness)
            return result(bright >= 0.4 && a.outputVolume <= 0.08,
                          a.outputVolume <= 0.08 ? bright / 0.4 : 0)
        default: return evaluate(alpha: a, beta: b, uwb: uwb)
        }
    }

    static let levels: [FieldPuzzle] = [
        .init("incline", .solo, "angle", "Raise the top edge about halfway to vertical to join the cliffs.", 1.2,
              .init(.pitch, 0.65...0.90)),
        .init("port", .solo, "rotate.left", "Tip left to pull back the comet. Swing right to release it.", 0.15,
              .init(.roll, -0.85 ... -0.55), .init(.pitch, -0.2...0.2)),
        .init("blackout", .solo, "moon.fill", "Dim the screen and silence media. Then bring back only the light.", 0.35,
              .init(.light, 0...0.12), .init(.sound, 0...0.08)),
        .init("sundial", .solo, "sun.max", "Brighten the display, hold it face up and turn it a quarter turn like a dial.", 0.18,
              .init(.face, -1.1 ... -0.96), .init(.light, 0.83...1)),
        .init("eclipse", .solo, "circle.lefthalf.filled", "Stand the phone upright, cover the top sensor, then reveal the sun.", 0.25,
              .init(.pitch, 1.2...1.6), .init(.cover, 1...1)),
        .init("reserve", .solo, "battery.25", "In Low Power Mode, match the brightness slider to your remaining battery percentage.", 0.45,
              .init(.power, 1...1), .init(.light, 0.18...0.32)),
        .init("anchor", .solo, "powerplug", "Let the diamond fill on power. Disconnect, then rest the phone face up.", 0.55,
              .init(.charge, 1...1), .init(.pitch, 1.15...1.6), .init(.quiet, 0...0.055)),
        .init("keystone", .solo, "diamond", "Tilt the phone to collect all three stars in any order.", 0.12,
              .init(.pitch, 0.4...0.65), .init(.roll, 0.4...0.65)),
        .init("north-star", .solo, "sparkle", "Find a stronger magnetic field while keeping the screen level and face up.", 1.5,
              .init(.field, 100...10000), .init(.face, -1.1 ... -0.93)),
        .init("twins", .coop, "equal.circle", "Match the two displays. Move both toward the other end of the brightness scale and match again.", 0.45,
              .init(.light, 0.68...0.82), .init(.difference, 0...0.05)),
        .init("see-saw", .coop, "scale.3d", "A goes brighter than two thirds. Together the displays add to one full screen.", 1.6,
              .init(.light, 0.68...1), .init(.balance, 0.94...1.06)),
        .init("mirror", .coop, "arrow.left.and.right", "Make the two wings rise, dip, then rise together. Tilt in opposite directions.", 0.2,
              .init(.roll, 0.55...0.85), .init(.mirror, 0...0.12)),
        .init("bookends", .coop, "book", "Raise both phones halfway upright like book covers. Close both face down.", 0.36,
              .init(.pitch, 0.65...0.9), .init(.parallel, 0...0.09)),
        .init("right-angle", .coop, "square.split.diagonal", "Make an L with one phone flat and the other upright. Trade places.", 0.36,
              .init(.face, -1.1 ... -0.98), .init(.parallel, 1.38...1.75)),
        .init("night-watch", .coop, "moon.stars", "A covers its top sensor. B saves power and lowers the light.", 1.5,
              .init(.cover, 1...1), .init(.power, 1...1, true), .init(.light, 0...0.2, true)),
        .init("crossfade", .coop, "slider.horizontal.3", "A dims its screen with media volume at half. B shines brightly in silence.", 1.8,
              .init(.light, 0...0.2), .init(.sound, 0.42...0.58), .init(.light, 0.8...1, true), .init(.sound, 0...0.06, true)),
        .init("relay", .coop, "bolt.horizontal", "A stands upright on power. B lies still, face up.", 2.2,
              .init(.charge, 1...1), .init(.pitch, 1.3...1.6), .init(.face, -1.1 ... -0.95, true), .init(.quiet, 0...0.04, true)),
        .init("equilibrium", .coop, "gyroscope", "Match a 30° incline, bank in opposite directions and stay steady.", 2.4,
              .init(.pitch, 0.4...0.65), .init(.parallel, 0...0.13), .init(.roll, -0.7 ... -0.4),
              .init(.mirror, 0...0.13), .init(.quiet, 0...0.08), .init(.quiet, 0...0.08, true))
    ]
}
