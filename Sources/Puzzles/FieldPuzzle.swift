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
    var accentColor: Color { mode == .solo ? SwissTheme.cobalt : SwissTheme.vermilion }
    var requiredCapabilities: SensorCapability {
        targets.reduce(SensorCapability()) { $0.union($1.signal.sensors) }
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
        let scores = targets.map { $0.score(alpha, beta) }
        return PuzzleEvaluation(isConditionMet: scores.allSatisfy { $0 == 1 },
                                closeness: scores.reduce(0, +) / Double(scores.count))
    }

    static let levels: [FieldPuzzle] = [
        .init("incline", .solo, "angle", "Raise the top edge about halfway to vertical.", 1.2,
              .init(.pitch, 0.65...0.90)),
        .init("port", .solo, "rotate.left", "Bank sideways about 40°. Try the opposite side if the ring shrinks.", 1.4,
              .init(.roll, -0.85 ... -0.55), .init(.pitch, -0.2...0.2)),
        .init("blackout", .solo, "moon.fill", "Lower both the light and media volume almost to zero.", 1.3,
              .init(.light, 0...0.12), .init(.sound, 0...0.08)),
        .init("sundial", .solo, "sun.max", "Lay the phone face up under a bright screen.", 1.5,
              .init(.face, -1.1 ... -0.96), .init(.light, 0.83...1)),
        .init("eclipse", .solo, "circle.lefthalf.filled", "Stand the phone upright and cover the top sensor.", 1.2,
              .init(.pitch, 1.2...1.6), .init(.cover, 1...1)),
        .init("reserve", .solo, "battery.25", "Conserve power and leave a quarter of the light.", 1.6,
              .init(.power, 1...1), .init(.light, 0.18...0.32)),
        .init("anchor", .solo, "powerplug", "Connect power. Keep the display upright and very still.", 2,
              .init(.charge, 1...1), .init(.pitch, 1.15...1.6), .init(.quiet, 0...0.055)),
        .init("keystone", .solo, "diamond", "Tilt forward about 30° and bank sideways about 30° at the same time.", 1.7,
              .init(.pitch, 0.4...0.65), .init(.roll, 0.4...0.65)),
        .init("north-star", .solo, "sparkle", "Find a stronger magnetic field while keeping the screen level and face up.", 1.5,
              .init(.field, 100...10000), .init(.face, -1.1 ... -0.93)),
        .init("twins", .coop, "equal.circle", "Match both screens near three quarters brightness.", 1.5,
              .init(.light, 0.68...0.82), .init(.difference, 0...0.05)),
        .init("see-saw", .coop, "scale.3d", "A goes brighter than two thirds. Together the displays add to one full screen.", 1.6,
              .init(.light, 0.68...1), .init(.balance, 0.94...1.06)),
        .init("mirror", .coop, "arrow.left.and.right", "Bank A about 40° and reflect its angle on B.", 1.4,
              .init(.roll, 0.55...0.85), .init(.mirror, 0...0.12)),
        .init("bookends", .coop, "book", "Raise both top edges to the same halfway angle.", 2,
              .init(.pitch, 0.65...0.9), .init(.parallel, 0...0.09)),
        .init("right-angle", .coop, "square.split.diagonal", "Keep A flat and face up. Raise B until the phones form a right angle.", 1.6,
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

extension CoopPuzzle {
    var levelTitle: String {
        id.replacingOccurrences(of: "solo-", with: "").replacingOccurrences(of: "-", with: " ").capitalized
    }
    var glyph: String {
        if let field = self as? FieldPuzzle { return field.symbol }
        return ["solo-contrast": "speaker.wave.2", "solo-polarity": "waveform.path.ecg",
                "solo-stillness": "hand.raised", "tether": "point.3.connected.trianglepath.dotted",
                "equivalent-exchange": "bolt", "blind-and-loud": "ear"][id] ?? "circle"
    }
    var clue: String {
        if let field = self as? FieldPuzzle { return field.hint }
        switch id {
        case "solo-contrast": return "Dim the screen. Raise media volume with playback paused and headphones disconnected."
        case "solo-polarity": return "Look for a change in magnetic field near a magnetic case."
        case "solo-stillness": return "Face down, covered and completely still."
        case "tether": return "Aim the phones at each other, upright and aligned about 1.5 m apart."
        case "equivalent-exchange": return "A charges brightly. B conserves power in near darkness."
        default: return "A rests face down with its sensor covered. B listens to a steady sound."
        }
    }
}
