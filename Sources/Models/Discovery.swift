import SwiftUI

/// A physical input, its live position and a destination band, all in the same units.
struct DiscoveryCue: Equatable {
    let icon: String
    let action: String
    let value: Double
    let band: ClosedRange<Double>

    init(_ icon: String, _ action: String, _ value: Double, _ band: ClosedRange<Double>,
         scale: ClosedRange<Double> = 0...1) {
        self.aligned = band.contains(value)
        self.icon = icon
        self.action = action
        func position(_ x: Double) -> Double {
            min(1, max(0, (x - scale.lowerBound) / (scale.upperBound - scale.lowerBound)))
        }
        self.value = position(value)
        self.band = position(band.lowerBound)...position(band.upperBound)
    }

    let aligned: Bool
    var midpoint: Double { (band.lowerBound + band.upperBound) / 2 }

    static func tier(_ seconds: Double) -> Int {
        seconds >= 120 ? 3 : seconds >= 60 ? 2 : seconds >= 20 ? 1 : 0
    }
}

/// Local projection only. No preference or guidance data crosses the peer connection.
struct DiscoveryInput {
    let a: TelemetryPacket
    let b: TelemetryPacket
    let role: PlayerRole
    let state: PuzzleSessionState
    let uwb: UWBState
    var origin: PreferenceSample? = nil
    var appearance: PreferenceSample? = nil

    private var first: Bool { role == .alpha }
    private var local: TelemetryPacket { first ? a : b }
    private var other: TelemetryPacket { first ? b : a }
    private var stage: Int { max(0, state.stage) }
    private typealias Cue = DiscoveryCue
    private typealias Band = ClosedRange<Double>

    private func light(_ range: Band) -> Cue {
        Cue("sun.max", "slider.horizontal.3", Double(local.screenBrightness), range)
    }
    private func volume(_ range: Band) -> Cue {
        Cue("speaker.wave.2", "plusminus", Double(local.outputVolume), range)
    }
    private func power(_ on: Bool) -> Cue {
        Cue("battery.25", on ? "bolt.fill" : "arrow.uturn.backward", local.isLowPowerMode ? 1 : 0, on ? 1...1 : 0...0)
    }
    private func charging() -> Cue { Cue("powerplug", "bolt.fill", local.isCharging ? 1 : 0, 1...1) }
    private func pitch(_ range: Band) -> Cue {
        Cue("iphone", "arrow.up.and.down", local.pitch, range, scale: -1.6...1.6)
    }
    private func roll(_ range: Band) -> Cue {
        Cue("rotate.3d", "arrow.left.and.right", local.roll, range, scale: -1.65...1.65)
    }
    private func face(_ up: Bool) -> Cue {
        Cue("rectangle.portrait", up ? "arrow.up" : "arrow.down", local.gravityZ,
            up ? -1 ... -0.75 : 0.65...1, scale: -1...1)
    }
    private func cover(_ on: Bool, _ action: String = "hand.raised") -> Cue {
        Cue("hand.raised.fill", action, local.isProximityCovered ? 1 : 0, on ? 1...1 : 0...0)
    }
    private func mic(_ range: Band) -> Cue {
        Cue("mic", "waveform", Double(local.micDecibels), range, scale: -65...0)
    }
    private func motion(_ range: Band) -> Cue {
        Cue("waveform.path", range.lowerBound == 0 ? "pause.fill" : "arrow.left.and.right",
            local.userAccelerationMagnitude, range, scale: 0...1.3)
    }
    private func magnet(_ range: Band) -> Cue {
        Cue("dot.radiowaves.left.and.right", "wave.3.right", local.magneticFieldMicroTesla, range, scale: 0...180)
    }
    private func height(_ target: Double) -> Cue {
        let start = first ? state.markerA : state.markerB
        return Cue("stairs", "arrow.up", local.relativeAltitudeMeters - start, target...2, scale: 0...1.2)
    }
    private func screenshot() -> Cue {
        Cue("viewfinder", "camera", local.didTakeScreenshot ? 1 : 0, 1...1)
    }
    private func distance(_ range: Band) -> Cue {
        Cue("arrow.left.and.right", "iphone", Double(uwb.distanceMeters ?? 0), range, scale: 0...2.4)
    }
    private func rotation(_ current: Double, _ target: Double) -> Cue {
        let error = atan2(sin(current - target), cos(current - target))
        return Cue("gyroscope", "arrow.triangle.2.circlepath", error, -0.42...0.42, scale: -Double.pi...Double.pi)
    }

    func cues(for puzzle: any CoopPuzzle) -> [DiscoveryCue] {
        if let bb = puzzle as? BlackboxPuzzle { return blackbox(bb) }
        if let outside = puzzle as? OutsidePuzzle {
            let icon = UIImage(systemName:outside.glyph) == nil ? "sparkle" : outside.glyph
            return [Cue(icon, outside.action, state.phase, 1...1)]
        }
        if let meta = puzzle as? MetaPuzzle {
            return [Cue(meta.glyph, meta.action, 0, 1...1)]
        }
        if let nova = puzzle as? NovaPuzzle {
            return nova.gates(state).filter { $0.partner == (!first && nova.mode == .coop) }
                .map { $0.cue(a,b,state) }
        }
        if let field = puzzle as? FieldPuzzle {
            switch field.id {
            case "sundial":
                return [light(0.55...1), face(true), Cue("gyroscope", "arrow.clockwise", state.phase, 1...1)]
            case "reserve": return [power(true), light(FieldPuzzle.reserveBand(a.batteryLevel))]
            case "anchor":
                if stage == 0 { return [charging()] }
                if stage == 1 { return [Cue("powerplug", "arrow.down", a.isCharging ? 1 : 0, 0...0)] }
                return [face(true), motion(0...0.075)]
            case "mirror": return [roll((stage == 1) == first ? -0.85 ... -0.35 : 0.35...0.85)]
            case "bookends": return stage == 0 ? [pitch(0.59...0.97)] : [face(false)]
            case "right-angle": return (stage == 0) == first ? [face(true)] : [pitch(1.29...1.6)]
            case "twins":
                let match = around(Double(other.screenBrightness), 0.065)
                if stage == 0 { return [light(match)] }
                let destination = state.markerA > 0.5 ? 0...(state.markerA - 0.32) : (state.markerA + 0.32)...1
                return [light(destination), light(match)]
            case "port": return [roll(stage == 0 ? -1.64 ... -0.52 : 0.42...1.65), pitch(-1.09...1.09)]
            case "keystone":
                let stars = FieldPuzzle.stars
                let i = stars.indices.first { state.counter & (1 << $0) == 0 } ?? 0
                return [roll(around(Double(stars[i].x), 0.11)), pitch(around(Double(stars[i].y), 0.11))]
            case "blackout" where stage == 1: return [light(0.4...1), volume(0...0.08)]
            case "eclipse" where stage == 1: return [cover(false, "arrow.up")]
            default: return field.targets.compactMap(fieldCue)
            }
        }
        if let settings = puzzle as? SettingsPuzzle { return switches(settings) }
        if let solo = puzzle as? KineticSoloPuzzle { return kinetic(solo.mechanic) }
        if let duo = puzzle as? KineticCoopPuzzle { return together(duo.mechanic) }
        switch puzzle.id {
        case "solo-contrast": return [light(0...0.15), volume(0.85...1)]
        case "solo-stillness": return [face(false), cover(true), motion(0...0.06)]
        case "solo-polarity": return [magnet(120...10000)]
        case "blind-and-loud": return first ? [face(false), cover(true)] : [mic(-18...0)]
        case "equivalent-exchange": return first ? [charging(), light(0.85...1)] : [power(true), light(0...0.15)]
        case "tether":
            return [distance(1.3...1.7), roll(-0.55...0.55), pitch(around(other.pitch, 0.55)),
                    Cue("scope", "arrow.left.and.right", Double(uwb.direction?.x ?? 1), -0.22...0.22, scale: -1...1)]
        default: return []
        }
    }

    private func fieldCue(_ t: FieldPuzzle.Target) -> Cue? {
        if !t.signal.shared && t.beta == first { return nil }
        switch t.signal {
        case .pitch: return pitch(t.band)
        case .roll: return roll(t.band)
        case .light: return light(t.band)
        case .sound: return volume(t.band)
        case .power: return power(true)
        case .charge: return charging()
        case .cover: return cover(true)
        case .field: return magnet(t.band)
        case .quiet: return motion(t.band)
        case .face: return Cue("rectangle.portrait", "arrow.up", local.gravityZ, t.band, scale: -1...1)
        case .difference: return first ? nil : light(around(Double(a.screenBrightness), t.band.upperBound))
        case .balance: return first ? nil : light(around(1 - Double(a.screenBrightness), t.band.upperBound - 1))
        case .mirror: return first ? nil : roll(around(-a.roll, t.band.upperBound))
        case .parallel:
            if t.band.lowerBound > 0 { return first ? nil : pitch(t.band) }
            return first ? nil : pitch(around(a.pitch, t.band.upperBound))
        }
    }

    private func around(_ center: Double, _ width: Double) -> Band {
        (center - width)...(center + width)
    }

    private func switches(_ puzzle: SettingsPuzzle) -> [Cue] {
        let i = min(max(0, a.settingsStep), puzzle.symbols.count - 1)
        let dark = appearance?.dark ?? false
        func theme(_ target: Bool) -> Cue {
            Cue("circle.lefthalf.filled", target ? "moon.fill" : "sun.max", dark ? 1 : 0, target ? 1...1 : 0...0)
        }
        switch puzzle {
        case .phase: return [theme((origin?.dark ?? false) != (i == 0))]
        case .scale: return [Cue("textformat.size", "slider.horizontal.3", appearance?.type != origin?.type ? 1 : 0, i == 0 ? 1...1 : 0...0)]
        case .reserve: return [power((origin?.power ?? false) != (i == 0))]
        case .horizon: return [light(i == 0 ? 0...0.15 : i == 1 ? 0.75...1 : around(Double(origin?.light ?? 0.5), 0.09))]
        case .hush: return [volume(i == 1 ? 0.025...0.18 : 0...0.01)]
        case .twilight: return i == 0 ? [theme(true)] : [theme(i == 1), light(i == 1 ? 0...0.2 : 0.5...1)]
        }
    }

    private func kinetic(_ m: KineticSoloPuzzle.Mechanic) -> [Cue] {
        let quarter = Double(min(4, stage + 1)) * .pi / 2
        switch m {
        case .pendulum: return [roll(stage.isMultiple(of: 2) ? -1.65 ... -0.75 : 0.75...1.65)]
        case .compassRose: return [face(true), rotation(a.yaw - state.markerA, quarter)]
        case .heartbeat: return [cover(!state.flagA, "heart.fill")]
        case .staircase: return [height(Double(min(3, stage + 1)) * 0.35)]
        case .whisperShout: return [mic(stage == 0 ? -65 ... -42 : -22...0)]
        case .morseDash:
            let long = stage == 1
            return [cover(!state.flagA, long ? "minus" : "circle.fill"),
                    Cue("timer", "hand.raised", state.markerA, long ? 0.53...1 : 0.04...0.52)]
        case .coinFlip: return [face(stage >= 2 || (stage == 0 && !state.flagA))]
        case .shutter: return stage == 0 ? [pitch(1.15...1.6)] : [pitch(1.15...1.6), screenshot()]
        case .dimmerSweep: return [light(stage == 0 ? 0...0.15 : stage == 1 ? 0.85...1 : 0.42...0.58)]
        case .volumeLadder: return [volume(stage == 0 ? 0...0.15 : stage == 1 ? 0.4...0.6 : 0.85...1)]
        case .kineticJolt: return [motion(stage == 0 ? 0.85...1.3 : 0...0.06)]
        case .metronome: return [roll(state.flagA ? -1.65 ... -0.45 : 0.45...1.65)]
        case .powerCycle: return stage < 2 ? [power(stage == 0)] : [power(false), light(0.78...1)]
        case .fluxSweep: return [magnet(stage == 0 ? 135...180 : stage == 1 ? 120...180 : 0...75)]
        case .horizonSpin: return [rotation(a.roll, quarter)]
        case .echoClap: return [mic(stage == 1 && !state.flagA ? -65 ... -35 : -22...0)]
        case .covertOps: return stage == 0 ? [cover(true)] : [cover(false), light(0...0.15), motion(0...0.08)]
        case .gravityWell: return stage == 0 ? [face(true), motion(0...0.1)] : stage == 1 ? [pitch(1.2...1.6)] : [face(false)]
        }
    }

    private func together(_ m: KineticCoopPuzzle.Mechanic) -> [Cue] {
        switch m {
        case .syncPulse: return [motion(0.85...1.3)]
        case .passingBaton: return [cover(first == stage.isMultiple(of: 2))]
        case .duetEcho: return [mic(stage >= 2 || first == (stage == 0) ? -20...0 : -65 ... -35)]
        case .waltz:
            let goal: Band = stage == 0 ? -1.65 ... -0.6 : stage == 1 ? -0.2...0.2 : 0.6...1.65
            return [roll(goal), Cue("equal", "person.2", abs(a.roll - b.roll), 0...0.25)]
        case .counterSpin:
            let delta = local.yaw - (first ? state.markerA : state.markerB)
            return [Cue("gyroscope", first ? "rotate.left" : "rotate.right", atan2(sin(delta),cos(delta)),
                        first ? 1.2...3.15 : -3.15 ... -1.2, scale: -3.15...3.15)]
        case .lightWave: return [light(stage == 1 ? 0.4...0.6 : first == (stage == 0) ? 0.8...1 : 0...0.2)]
        case .accord: return [distance(stage == 0 ? 1.8...2.4 : stage == 1 ? 0...0.75 : 1.2...1.6)]
        case .orbit:
            let x = Double(uwb.direction?.x ?? 0) * (first ? 1 : -1)
            return [distance(0.8...1.8), Cue("location", "arrow.left.and.right", x,
                    stage == 0 ? -1 ... -0.35 : stage == 1 ? -0.15...0.15 : 0.35...1, scale: -1...1)]
        case .domino: return [pitch(stage == 0 || (!first && stage == 1) ? 1.15...1.6 : -0.25...0.25)]
        case .volumeChorus: return [volume(stage == 0 ? 0...0.1 : stage == 1 && !first ? 0...0.2 : 0.8...1)]
        case .flipFlop: return stage >= 2 ? [face(true), motion(0...0.08)] : [face(first != (stage == 0))]
        case .powerHandoff: return [power(stage == 1 || first == (stage == 0))]
        case .elevator: return [height(0.55)]
        case .magneticBridge: return [magnet(first == (stage == 0) ? 110...180 : 0...75)]
        case .shutterDuo: return [screenshot()]
        case .silentMarch: return [motion(0.25...1.3), mic(-65 ... -32)]
        case .prismLock:
            var cues = [pitch(0.65...0.95), Cue("equal", "person.2", abs(a.pitch - b.pitch), 0...0.14)]
            if stage >= 1 {
                cues.append(light(0.7...1))
                let lightGap = Double(abs(a.screenBrightness - b.screenBrightness))
                if stage == 1 { cues.append(Cue("equal", "sun.max", lightGap, 0...0.08)) }
            }
            if stage >= 2 { cues.append(motion(0...0.07)) }
            return cues
        case .crescendo: return [mic(stage == 0 ? -65 ... -40 : stage == 1 ? -34 ... -18 : -18...0)]
        }
    }

    private func blackbox(_ p: BlackboxPuzzle) -> [Cue] {
        switch p {
        case .plumbTriad:
            return stage == 0 ? [face(true)] : stage == 1 ? [roll(1.1...1.65)] : [face(false)]
        case .fourWinds:
            let quarter = Double(min(3, stage)) * .pi / 2
            return [rotation(a.yaw, quarter)]
        case .threeVoices:
            return [volume(stage == 0 ? 0...0.05 : stage == 1 ? 0.94...1 : 0.38...0.62)]
        case .solstice:
            return [light(stage == 0 ? 0...0.08 : stage == 1 ? 0.92...1 : 0.40...0.60)]
        case .hushAndRoar:
            return [mic(stage == 0 ? -42 ... -24 : stage == 1 ? -18...0 : -65 ... -46)]
        case .thermalLift:
            return stage == 0 ? [motion(0...0.045)] : stage == 1 ? [motion(1.15...1.3)] : [pitch(0.95...1.6)]
        case .passTheLight:
            return stage >= 2 ? [roll(-0.22...0.22)] : [roll(first ? 0.38...1.65 : -1.65 ... -0.38)]
        case .oppositeWorlds:
            return [volume(stage == 0 ? (first ? 0.66...0.84 : 0.16...0.34)
                         : stage == 1 ? (first ? 0.22...0.40 : 0.72...0.90)
                         : (first ? 0.73...0.89 : 0.36...0.52))]
        case .ghostFlip:
            return stage == 0 ? [face(true), motion(0.35...1.3)] : stage == 1 ? [face(false)] : [face(true)]
        case .levelSpirit:
            return stage == 0 ? [face(true)] : stage == 1 ? [roll(-1.65 ... -1.0)] : [roll(1.0...1.65)]
        case .pendulumArc:
            return stage == 1 ? [roll(0.75...1.65)] : [roll(-1.65 ... -0.75)]
        case .freefallCatch:
            return stage == 0 ? [pitch(1.05...1.6)] : stage == 1 ? [motion(1.2...1.8)] : [motion(0...0.05)]
        case .twilightDial:
            return stage == 0 ? [light(0...0.25), volume(0...0.25)]
                 : stage == 1 ? [light(0...0.25), volume(0.75...1)]
                 : stage == 2 ? [light(0.75...1), volume(0...0.25)]
                 : [light(0.75...1), volume(0.75...1)]
        case .powerTriad:
            return stage == 0 ? [power(true)] : stage == 1 ? [power(false)] : [power(false), charging()]
        case .decibelLadder:
            return [mic(stage == 0 ? -42 ... -28 : stage == 1 ? -27.5 ... -16 : -15.5...0)]
        case .blinkCode:
            return [cover(true)]
        case .shadowHold:
            return stage == 0 ? [cover(true), face(true)]
                 : stage == 1 ? [cover(true), roll(0.85...1.65)]
                 : [cover(false, "arrow.up"), face(true)]
        case .lodestone:
            return [magnet(stage == 0 ? 115...220 : stage == 1 ? 0...65 : 140...250)]
        case .shutterTrio:
            return stage == 0 ? [pitch(0.95...1.6), screenshot()]
                 : stage == 1 ? [roll(0.85...1.65), screenshot()]
                 : [face(true), screenshot()]
        case .hideAndSeek:
            return [Cue("lock.fill", "eye.slash", local.isLockedOrBackgrounded ? 1 : 0, 1...1)]
        case .silentEclipse:
            return stage == 0 ? [light(0...0.15)]
                 : stage == 1 ? [volume(0...0.05)]
                 : [light(0...0.15), volume(0...0.05), cover(true)]
        case .elevatorShaft:
            return stage == 0 ? [height(0.55)] : stage == 1 ? [height(-0.30)] : [face(true)]
        case .heartbeatTap:
            return [motion(0.35...1.2)]
        case .northPole:
            return stage == 0 ? [pitch(0.9...1.6)]
                 : stage == 1 ? [rotation(a.yaw, 0)]
                 : [pitch(0.9...1.6), rotation(a.yaw, 0), motion(0...0.06)]
        case .mirrorTilt:
            return stage == 0 ? [roll(-1.65 ... -0.70)]
                 : stage == 1 ? [roll(-0.20...0.20)]
                 : [roll(0.70...1.65)]
        case .brightnessSeesaw:
            return [light(stage == 0 ? (first ? 0...0.22 : 0.78...1)
                        : stage == 1 ? 0.40...0.60
                        : (first ? 0.78...1 : 0...0.22))]
        case .duetWhisper:
            return [mic(stage == 0 ? (first ? -24...0 : -65 ... -42)
                      : stage == 1 ? (first ? -65 ... -42 : -24...0)
                      : -24...0)]
        case .powerRelay:
            return [power(stage == 0 ? first : stage == 1 ? true : !first)]
        case .backToBack:
            return stage == 0 ? [roll(first ? -1.65 ... -0.65 : 0.65...1.65)]
                 : stage == 1 ? [pitch(1.0...1.6)]
                 : [face(false)]
        case .blindVolume:
            return stage == 0 ? (first ? [cover(true)] : [volume(0...0.08)])
                 : stage == 1 ? (first ? [volume(0.88...1)] : [cover(true)])
                 : [cover(false, "arrow.up"), volume(around(Double(other.outputVolume), 0.12))]
        }
    }
}
