import Foundation
import SwiftUI

/// Multi-light Blackbox-inspired solo and co-op puzzles with monotonic partial-win lock-in.
/// `PuzzleSessionState.counter` stores the active bitmask of lit targets (bits 0..<stageCount),
/// while `PuzzleSessionState.stage` mirrors `litCount` so existing stage chimes and HUD stay in sync.
enum BlackboxPuzzle: String, CaseIterable, CoopPuzzle, Sendable {
    // Original 6 Solo Multi-Light Puzzles
    case plumbTriad = "plumb-triad"
    case fourWinds = "four-winds"
    case threeVoices = "three-voices"
    case solstice = "solstice"
    case hushAndRoar = "hush-and-roar"
    case thermalLift = "thermal-lift"

    // 15 New Solo Multi-Light Puzzles (5 new constellations)
    case levelSpirit = "level-spirit"
    case pendulumArc = "pendulum-arc"
    case freefallCatch = "freefall-catch"
    case twilightDial = "twilight-dial"
    case powerTriad = "power-triad"
    case decibelLadder = "decibel-ladder"
    case blinkCode = "blink-code"
    case shadowHold = "shadow-hold"
    case lodestone = "lodestone"
    case shutterTrio = "shutter-trio"
    case hideAndSeek = "hide-and-seek"
    case silentEclipse = "silent-eclipse"
    case elevatorShaft = "elevator-shaft"
    case heartbeatTap = "heartbeat-tap"
    case northPole = "north-pole"

    // Original 3 Co-Op Multi-Light Puzzles (zero UWB required)
    case passTheLight = "pass-the-light"
    case oppositeWorlds = "opposite-worlds"
    case ghostFlip = "ghost-flip"

    // 6 New Co-Op Multi-Light Puzzles (2 new constellations, zero UWB required)
    case mirrorTilt = "mirror-tilt"
    case brightnessSeesaw = "brightness-seesaw"
    case duetWhisper = "duet-whisper"
    case powerRelay = "power-relay"
    case backToBack = "back-to-back"
    case blindVolume = "blind-volume"

    var id: String { rawValue }

    var mode: PuzzleMode {
        switch self {
        case .passTheLight, .oppositeWorlds, .ghostFlip,
             .mirrorTilt, .brightnessSeesaw, .duetWhisper,
             .powerRelay, .backToBack, .blindVolume:
            return .coop
        default:
            return .solo
        }
    }

    var accentColor: Color {
        switch self {
        case .plumbTriad, .blinkCode, .oppositeWorlds:
            return Color(red: 1.00, green: 0.34, blue: 0.56)
        case .fourWinds, .levelSpirit, .northPole, .mirrorTilt:
            return Color(red: 0.36, green: 0.85, blue: 1.00)
        case .threeVoices, .powerTriad, .powerRelay, .heartbeatTap:
            return Color(red: 1.00, green: 0.66, blue: 0.28)
        case .solstice, .twilightDial, .brightnessSeesaw, .passTheLight:
            return Color(red: 0.99, green: 0.84, blue: 0.36)
        case .hushAndRoar, .decibelLadder, .duetWhisper, .ghostFlip, .hideAndSeek:
            return Color(red: 0.64, green: 0.52, blue: 1.00)
        case .thermalLift, .freefallCatch, .elevatorShaft, .lodestone:
            return Color(red: 0.32, green: 0.92, blue: 0.74)
        case .pendulumArc, .shadowHold, .shutterTrio, .silentEclipse, .backToBack, .blindVolume:
            return Color(red: 0.52, green: 0.78, blue: 1.00)
        }
    }

    var stageCount: Int {
        switch self {
        case .fourWinds, .twilightDial: return 4
        default: return 3
        }
    }

    var holdDuration: TimeInterval { 0.12 }

    var requiredCapabilities: SensorCapability {
        switch self {
        case .plumbTriad, .fourWinds, .thermalLift, .passTheLight, .ghostFlip,
             .levelSpirit, .pendulumArc, .freefallCatch, .heartbeatTap, .mirrorTilt, .backToBack:
            return .motion
        case .threeVoices, .solstice, .oppositeWorlds, .twilightDial, .brightnessSeesaw:
            return .screenAndVolume
        case .hushAndRoar, .decibelLadder, .duetWhisper:
            return .microphone
        case .powerTriad, .powerRelay:
            return .batteryAndPower
        case .blinkCode:
            return .proximity
        case .shadowHold:
            return [.proximity, .motion]
        case .lodestone:
            return .magnetometer
        case .shutterTrio:
            return [.systemEvents, .motion]
        case .hideAndSeek:
            return .systemEvents
        case .silentEclipse, .blindVolume:
            return [.screenAndVolume, .proximity]
        case .elevatorShaft:
            return [.barometer, .motion]
        case .northPole:
            return [.motion, .magnetometer]
        }
    }

    func requiredCapabilities(for role: PlayerRole) -> SensorCapability {
        switch mode {
        case .solo:
            return role == .alpha ? requiredCapabilities : []
        case .coop:
            return requiredCapabilities
        }
    }

    var glyph: String {
        switch self {
        case .plumbTriad:       return "triangle"
        case .fourWinds:        return "safari"
        case .threeVoices:      return "speaker.wave.3"
        case .solstice:         return "sun.max"
        case .hushAndRoar:      return "waveform"
        case .thermalLift:      return "wind"
        case .levelSpirit:      return "level"
        case .pendulumArc:      return "metronome"
        case .freefallCatch:    return "arrow.down.to.line"
        case .twilightDial:     return "circle.lefthalf.filled"
        case .powerTriad:       return "bolt.batteryblock"
        case .decibelLadder:    return "chart.bar.fill"
        case .blinkCode:        return "eye"
        case .shadowHold:       return "moon.stars"
        case .lodestone:        return "dot.radiowaves.left.and.right"
        case .shutterTrio:      return "camera"
        case .hideAndSeek:      return "eye.slash"
        case .silentEclipse:    return "sun.min"
        case .elevatorShaft:    return "arrow.up.arrow.down"
        case .heartbeatTap:     return "heart.fill"
        case .northPole:        return "location.north"
        case .passTheLight:     return "arrow.left.arrow.right"
        case .oppositeWorlds:   return "speaker.wave.2"
        case .ghostFlip:        return "arrow.triangle.2.circlepath"
        case .mirrorTilt:       return "arrow.left.and.right"
        case .brightnessSeesaw: return "sun.max"
        case .duetWhisper:      return "music.mic"
        case .powerRelay:       return "bolt.fill"
        case .backToBack:       return "iphone"
        case .blindVolume:      return "speaker.wave.3"
        }
    }

    var whisperHint: String {
        switch self {
        case .plumbTriad:       return "Gravity knows three sides of the glass."
        case .fourWinds:        return "Turn like a needle searching for every horizon."
        case .threeVoices:      return "Silence, thunder, and the calm between them."
        case .solstice:         return "Midnight, high noon, and dusk live in your thumb."
        case .hushAndRoar:      return "A secret, a shout, and a held breath."
        case .thermalLift:      return "Still air, a sudden gust, then climb."
        case .levelSpirit:      return "Find true flat, then lean hard to both horizons."
        case .pendulumArc:      return "Tick left, tock right, and swing back home."
        case .freefallCatch:    return "Rise tall, take the drop, then freeze in midair."
        case .twilightDial:     return "Four corners where light and sound meet."
        case .powerTriad:       return "Conserve, release, and drink from the wall."
        case .decibelLadder:    return "Three rungs of voice, each louder than the last."
        case .blinkCode:        return "Three slow winks across the top edge."
        case .shadowHold:       return "Hide the eye flat, hide it sideways, then wake it."
        case .lodestone:        return "Draw iron close, pull away, then pull closer still."
        case .shutterTrio:      return "Three snapshots from three different worlds."
        case .hideAndSeek:      return "Look away three times; the shy stars bloom while you're gone."
        case .silentEclipse:    return "Darkness, silence, and a hand over the sun."
        case .elevatorShaft:    return "Climb toward the ceiling, dip low, then steady."
        case .heartbeatTap:     return "Knock three gentle heartbeats against the glass's back."
        case .northPole:        return "Stand upright, face true north, and breathe still."
        case .passTheLight:     return "Light has weight. Lean into the dark."
        case .oppositeWorlds:   return "The buttons on your side aren't wired to you."
        case .ghostFlip:        return "Move like one shadow. Start with the table."
        case .mirrorTilt:       return "Two wings banking in perfect formation."
        case .brightnessSeesaw: return "When one screen dims, the other must shine."
        case .duetWhisper:      return "First you, then me, then both in harmony."
        case .powerRelay:       return "Pass the yellow battery like a baton."
        case .backToBack:       return "Lean against each other, rise tall, then bow together."
        case .blindVolume:      return "Cover one pair of eyes while the other turns the dial."
        }
    }

    var nudgeHint: String {
        switch self {
        case .plumbTriad:       return "Rotate the phone through three orientations—flat, sideways, and inverted—holding each briefly."
        case .fourWinds:        return "Spin slowly in a full circle, pausing at each of the four cardinal directions."
        case .threeVoices:      return "Use your volume buttons to lock mute, maximum, and middle volume."
        case .solstice:         return "Slide screen brightness all the way down, all the way up, and right in the middle."
        case .hushAndRoar:      return "Give the microphone a soft whisper, a loud clap or shout, and a quiet pause."
        case .thermalLift:      return "Hold the phone completely still, give it a crisp shake, and point its top edge skyward."
        case .levelSpirit:      return "Hold the phone flat like a spirit level, then tilt steeply left and steeply right."
        case .pendulumArc:      return "Tilt left, then right, then left again like a swinging pendulum."
        case .freefallCatch:    return "Hold the phone upright, give it a quick downward jolt, then hold it completely still."
        case .twilightDial:     return "Visit all four combinations of low/high screen brightness and low/high volume."
        case .powerTriad:       return "Toggle Low Power Mode on, turn it off, and plug into a charger (in any order)."
        case .decibelLadder:    return "Make a soft sound, then a medium sound, then a loud sound."
        case .blinkCode:        return "Cover and uncover the top proximity sensor three times."
        case .shadowHold:       return "Cover the top sensor while flat, cover it while tilted sideways, then uncover while flat."
        case .lodestone:        return "Bring a magnet or MagSafe case near the phone, move it away, then bring it very close."
        case .shutterTrio:      return "Take three screenshots—one upright, one tilted sideways, and one flat."
        case .hideAndSeek:      return "Switch away from Orbit or lock the screen three times and return."
        case .silentEclipse:    return "Dim the screen, mute the volume, and cover the top proximity sensor at the same time."
        case .elevatorShaft:    return "Raise the phone high (or tilt upright), lower it (or tilt down), then hold level."
        case .heartbeatTap:     return "Give the phone three separate gentle taps or nudges with a brief pause between each."
        case .northPole:        return "Hold the phone upright, turn toward the north heading, and keep it steady."
        case .passTheLight:     return "Tilt the bright phone toward your partner's while they lean in to catch the spill."
        case .oppositeWorlds:   return "Press your volume buttons and watch your partner's beam move—guide each other into the rings."
        case .ghostFlip:        return "Knock the table together, flip both phones face-down blind, then snap face-up together."
        case .mirrorTilt:       return "Tilt both phones together to the left, hold both flat, then tilt both to the right."
        case .brightnessSeesaw: return "Set your screen brightnesses so they add up to 100% across three different balances."
        case .duetWhisper:      return "Phone A makes sound while B is quiet, then swap, then both make sound together."
        case .powerRelay:       return "Toggle Low Power Mode in sequence: A on, both on, then B only."
        case .backToBack:       return "Tilt phones in opposite directions, hold both upright, then flip both face-down."
        case .blindVolume:      return "A covers the sensor while B mutes, B covers while A maxes volume, then both match volume."
        }
    }

    var clue: String {
        switch self {
        case .plumbTriad:
            return "Light all three arcs in any order: rest flat face-up, tilt sideways into landscape, and flip face-down or upside-down."
        case .fourWinds:
            return "Turn the phone in a circle to face all four 90-degree compass headings, holding each for half a second."
        case .threeVoices:
            return "Lock three volume targets in any order: mute (0%), maximum (100%), and middle (~50%)."
        case .solstice:
            return "Lock three brightness targets in any order: dim below 10%, brighten above 90%, and pause near 50%."
        case .hushAndRoar:
            return "Unlock three acoustic lights in any order: whisper near the mic, make one loud clap or shout, and stay silent for 1.5s."
        case .thermalLift:
            return "Lock three motion lights in any order: hold dead-still for 1s, give a brisk shake, and point the top edge skyward."
        case .levelSpirit:
            return "In any order: balance dead flat face-up, tilt steeply left (>60°), and tilt steeply right (>60°)."
        case .pendulumArc:
            return "Swing in order: tilt left (>45°), then tilt right (>45°), then tilt left (>45°) again."
        case .freefallCatch:
            return "Step 1: Hold upright. Step 2: Give a brisk jolt/drop (>1.25g). Step 3: Hold completely still for 0.6s."
        case .twilightDial:
            return "Visit all 4 brightness + volume quadrants in any order: dark+quiet, dark+loud, bright+quiet, and bright+loud."
        case .powerTriad:
            return "In any order: enable Low Power Mode, disable Low Power Mode, and connect a charger."
        case .decibelLadder:
            return "Climb in order: soft hum (-42 to -28 dB), medium voice (-27 to -16 dB), then loud peak (above -15 dB)."
        case .blinkCode:
            return "Cover the top proximity sensor and uncover it three separate times."
        case .shadowHold:
            return "Step 1: Cover top sensor while flat. Step 2: Cover top sensor while tilted sideways. Step 3: Uncover while flat."
        case .lodestone:
            return "Step 1: Bring a magnet close (>115 µT). Step 2: Pull it away (<65 µT). Step 3: Bring it very close (>140 µT)."
        case .shutterTrio:
            return "Take 3 screenshots in any order: one upright, one tilted sideways, and one flat face-up."
        case .hideAndSeek:
            return "Leave Orbit (app switcher or lock screen) and return three separate times."
        case .silentEclipse:
            return "Simultaneously dim brightness below 15%, mute volume below 5%, and cover the top proximity sensor."
        case .elevatorShaft:
            return "Step 1: Raise phone or tilt upright. Step 2: Lower phone or tilt downward. Step 3: Hold level."
        case .heartbeatTap:
            return "Tap the back of the phone three distinct times, pausing briefly between each tap."
        case .northPole:
            return "Hold upright (pitch > 55°), face heading 0° (North), and keep the phone steady."
        case .passTheLight:
            return "Tilt phones toward each other (~25°) to pour starlight from A to B, pour it back to A, then level both 50/50."
        case .oppositeWorlds:
            return "A's volume buttons move B's bar and B's move A's. Align both bars inside the rings across 3 rounds (round 3 inverts)."
        case .ghostFlip:
            return "Step 1: Flat face-up, knock the table together. Step 2: Flip both face-down for 1.2s. Step 3: Flip both face-up together."
        case .mirrorTilt:
            return "Keep both phones at matching roll angles across 3 steps: both tilted left, both level, then both tilted right."
        case .brightnessSeesaw:
            return "Match brightness complements (sum ~100%) in 3 rounds: A dark + B bright, both ~50%, then A bright + B dark."
        case .duetWhisper:
            return "Round 1: A speaks while B is quiet. Round 2: B speaks while A is quiet. Round 3: Both speak together."
        case .powerRelay:
            return "Toggle Low Power Mode across 3 rounds: A on/B off, both on, then A off/B on."
        case .backToBack:
            return "Round 1: Tilt phones in opposite directions. Round 2: Hold both upright. Round 3: Flip both face-down."
        case .blindVolume:
            return "Round 1: A covers top sensor while B mutes volume. Round 2: B covers while A maxes volume. Round 3: Both uncover and match volume."
        }
    }

    func evaluate(alpha: TelemetryPacket, beta: TelemetryPacket, uwb: UWBState) -> PuzzleEvaluation {
        var state = PuzzleSessionState(stageCount: stageCount)
        return step(alpha: alpha, beta: beta, uwb: uwb, deltaTime: 0.5, state: &state)
    }

    func step(
        alpha a: TelemetryPacket,
        beta b: TelemetryPacket,
        uwb: UWBState,
        deltaTime: TimeInterval,
        state s: inout PuzzleSessionState
    ) -> PuzzleEvaluation {
        s.stageCount = stageCount
        let dt = min(0.15, max(0.0, deltaTime))
        s.totalElapsed += dt
        s.stageElapsed += dt

        switch self {
        case .plumbTriad:       return stepPlumbTriad(a, dt: dt, state: &s)
        case .fourWinds:        return stepFourWinds(a, dt: dt, state: &s)
        case .threeVoices:      return stepThreeVoices(a, dt: dt, state: &s)
        case .solstice:         return stepSolstice(a, dt: dt, state: &s)
        case .hushAndRoar:      return stepHushAndRoar(a, dt: dt, state: &s)
        case .thermalLift:      return stepThermalLift(a, dt: dt, state: &s)
        case .levelSpirit:      return stepLevelSpirit(a, dt: dt, state: &s)
        case .pendulumArc:      return stepPendulumArc(a, dt: dt, state: &s)
        case .freefallCatch:    return stepFreefallCatch(a, dt: dt, state: &s)
        case .twilightDial:     return stepTwilightDial(a, dt: dt, state: &s)
        case .powerTriad:       return stepPowerTriad(a, dt: dt, state: &s)
        case .decibelLadder:    return stepDecibelLadder(a, dt: dt, state: &s)
        case .blinkCode:        return stepBlinkCode(a, dt: dt, state: &s)
        case .shadowHold:       return stepShadowHold(a, dt: dt, state: &s)
        case .lodestone:        return stepLodestone(a, dt: dt, state: &s)
        case .shutterTrio:      return stepShutterTrio(a, dt: dt, state: &s)
        case .hideAndSeek:      return stepHideAndSeek(a, dt: dt, state: &s)
        case .silentEclipse:    return stepSilentEclipse(a, dt: dt, state: &s)
        case .elevatorShaft:    return stepElevatorShaft(a, dt: dt, state: &s)
        case .heartbeatTap:     return stepHeartbeatTap(a, dt: dt, state: &s)
        case .northPole:        return stepNorthPole(a, dt: dt, state: &s)
        case .passTheLight:     return stepPassTheLight(a, b, dt: dt, state: &s)
        case .oppositeWorlds:   return stepOppositeWorlds(a, b, dt: dt, state: &s)
        case .ghostFlip:        return stepGhostFlip(a, b, dt: dt, state: &s)
        case .mirrorTilt:       return stepMirrorTilt(a, b, dt: dt, state: &s)
        case .brightnessSeesaw: return stepBrightnessSeesaw(a, b, dt: dt, state: &s)
        case .duetWhisper:      return stepDuetWhisper(a, b, dt: dt, state: &s)
        case .powerRelay:       return stepPowerRelay(a, b, dt: dt, state: &s)
        case .backToBack:       return stepBackToBack(a, b, dt: dt, state: &s)
        case .blindVolume:      return stepBlindVolume(a, b, dt: dt, state: &s)
        }
    }

    // MARK: - Helpers

    private func lockBit(_ bit: Int, mask: inout Int) -> Bool {
        let flag = 1 << bit
        if (mask & flag) != 0 { return false }
        mask |= flag
        return true
    }

    private func bitmaskResult(mask: Int, total: Int, liveProgress: Double, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        let full = (1 << total) - 1
        let clamped = mask & full
        s.counter = clamped
        let lit = clamped.nonzeroBitCount
        s.stage = lit
        let solved = (clamped == full)
        let closeness = solved ? 1.0 : min(0.99, (Double(lit) + min(1.0, max(0.0, liveProgress))) / Double(total))
        return PuzzleEvaluation(isConditionMet: solved, closeness: closeness)
    }

    private func stepHoldBit(_ active: Bool, bit: Int, hold: Double, dt: TimeInterval, mask: inout Int, state s: inout PuzzleSessionState) {
        guard (mask & (1 << bit)) == 0 else { return }
        if active {
            s.phase = min(1.0, s.phase + dt / hold)
            if s.phase >= 1.0 {
                _ = lockBit(bit, mask: &mask)
                s.phase = 0
            }
        } else {
            s.phase = max(0, s.phase - dt * 1.5)
        }
    }

    // MARK: - Original 6 Solo Evaluators

    private func stepPlumbTriad(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let flat = a.gravityZ <= -0.80 && abs(a.roll) < 0.45
        let sideways = abs(a.roll) >= 1.10
        let inverted = a.gravityZ >= 0.72 || a.pitch <= -0.95
        let target: Int? = flat ? 0 : (sideways ? 1 : (inverted ? 2 : nil))
        if let t = target, (mask & (1 << t)) == 0 {
            stepHoldBit(true, bit: t, hold: 0.45, dt: dt, mask: &mask, state: &s)
        } else {
            s.phase = max(0, s.phase - dt * 1.5)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
    }

    private func stepFourWinds(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let twoPi = Double.pi * 2
        let angle = (a.yaw.truncatingRemainder(dividingBy: twoPi) + twoPi).truncatingRemainder(dividingBy: twoPi)
        let headings = [0.0, Double.pi * 0.5, Double.pi, Double.pi * 1.5]
        var bestIndex: Int? = nil
        var bestClose = 0.0
        for (i, h) in headings.enumerated() where (mask & (1 << i)) == 0 {
            let diff = abs(atan2(sin(angle - h), cos(angle - h)))
            bestClose = max(bestClose, max(0.0, 1.0 - diff / (Double.pi * 0.5)))
            if diff <= 0.56 { bestIndex = i }
        }
        if let idx = bestIndex {
            stepHoldBit(true, bit: idx, hold: 0.45, dt: dt, mask: &mask, state: &s)
        } else {
            s.phase = max(0, s.phase - dt * 1.4)
        }
        return bitmaskResult(mask: mask, total: 4, liveProgress: max(s.phase, bestClose * 0.65), state: &s)
    }

    private func stepThreeVoices(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let v = Double(a.outputVolume)
        let target: Int? = v <= 0.05 ? 0 : (v >= 0.94 ? 1 : ((0.38...0.62).contains(v) ? 2 : nil))
        if let t = target, (mask & (1 << t)) == 0 {
            stepHoldBit(true, bit: t, hold: 0.35, dt: dt, mask: &mask, state: &s)
        } else {
            s.phase = max(0, s.phase - dt * 1.8)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
    }

    private func stepSolstice(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let b = Double(a.screenBrightness)
        let target: Int? = b <= 0.08 ? 0 : (b >= 0.92 ? 1 : ((0.40...0.60).contains(b) ? 2 : nil))
        if let t = target, (mask & (1 << t)) == 0 {
            stepHoldBit(true, bit: t, hold: 0.35, dt: dt, mask: &mask, state: &s)
        } else {
            s.phase = max(0, s.phase - dt * 1.8)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
    }

    private func stepHushAndRoar(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let db = Double(a.micDecibels)
        if db > -18.0 && (mask & 2) == 0 {
            _ = lockBit(1, mask: &mask); s.phase = 0
        } else if (-42.0 ... -24.0).contains(db) && (mask & 1) == 0 {
            stepHoldBit(true, bit: 0, hold: 0.55, dt: dt, mask: &mask, state: &s)
        } else if db < -46.0 && (mask & 4) == 0 {
            s.markerA = min(1.0, s.markerA + dt / 1.5)
            if s.markerA >= 1.0 { _ = lockBit(2, mask: &mask); s.markerA = 0 }
        } else {
            s.phase = max(0, s.phase - dt * 1.4)
            if db >= -46.0 { s.markerA = max(0, s.markerA - dt * 2.0) }
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: max(s.phase, s.markerA), state: &s)
    }

    private func stepThermalLift(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        if a.userAccelerationMagnitude >= 1.15 && (mask & 2) == 0 { _ = lockBit(1, mask: &mask) }
        if a.userAccelerationMagnitude < 0.045 && (mask & 1) == 0 {
            s.markerA = min(1.0, s.markerA + dt / 0.85)
            if s.markerA >= 1.0 { _ = lockBit(0, mask: &mask); s.markerA = 0 }
        } else {
            s.markerA = max(0, s.markerA - dt * 2.5)
        }
        if a.pitch >= 0.95 && (mask & 4) == 0 {
            stepHoldBit(true, bit: 2, hold: 0.45, dt: dt, mask: &mask, state: &s)
        } else {
            s.phase = max(0, s.phase - dt * 1.5)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: max(s.phase, s.markerA), state: &s)
    }

    // MARK: - 15 New Solo Multi-Light Evaluators

    private func stepLevelSpirit(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let flat = abs(a.pitch) <= 0.16 && abs(a.roll) <= 0.16 && a.gravityZ <= -0.90
        let left = a.roll <= -1.00
        let right = a.roll >= 1.00
        let target: Int? = flat ? 0 : (left ? 1 : (right ? 2 : nil))
        if let t = target, (mask & (1 << t)) == 0 {
            stepHoldBit(true, bit: t, hold: 0.40, dt: dt, mask: &mask, state: &s)
        } else {
            s.phase = max(0, s.phase - dt * 1.5)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
    }

    private func stepPendulumArc(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        if (mask & 1) == 0 {
            stepHoldBit(a.roll <= -0.75, bit: 0, hold: 0.25, dt: dt, mask: &mask, state: &s)
        } else if (mask & 2) == 0 {
            stepHoldBit(a.roll >= 0.75, bit: 1, hold: 0.25, dt: dt, mask: &mask, state: &s)
        } else if (mask & 4) == 0 {
            stepHoldBit(a.roll <= -0.75, bit: 2, hold: 0.25, dt: dt, mask: &mask, state: &s)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
    }

    private func stepFreefallCatch(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        if (mask & 1) == 0 {
            stepHoldBit(a.pitch >= 1.05, bit: 0, hold: 0.35, dt: dt, mask: &mask, state: &s)
        } else if (mask & 2) == 0 {
            if a.userAccelerationMagnitude >= 1.20 { _ = lockBit(1, mask: &mask); s.phase = 0 }
        } else if (mask & 4) == 0 {
            stepHoldBit(a.userAccelerationMagnitude < 0.05, bit: 2, hold: 0.55, dt: dt, mask: &mask, state: &s)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
    }

    private func stepTwilightDial(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let dark = a.screenBrightness <= 0.25
        let bright = a.screenBrightness >= 0.75
        let quiet = a.outputVolume <= 0.25
        let loud = a.outputVolume >= 0.75
        let target: Int? = (dark && quiet) ? 0 : (dark && loud) ? 1 : (bright && quiet) ? 2 : (bright && loud) ? 3 : nil
        if let t = target, (mask & (1 << t)) == 0 {
            stepHoldBit(true, bit: t, hold: 0.30, dt: dt, mask: &mask, state: &s)
        } else {
            s.phase = max(0, s.phase - dt * 1.5)
        }
        return bitmaskResult(mask: mask, total: 4, liveProgress: s.phase, state: &s)
    }

    private func stepPowerTriad(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        if a.isLowPowerMode && (mask & 1) == 0 { _ = lockBit(0, mask: &mask) }
        if !a.isLowPowerMode && (mask & 2) == 0 && (mask & 1) != 0 { _ = lockBit(1, mask: &mask) }
        if a.isCharging && (mask & 4) == 0 { _ = lockBit(2, mask: &mask) }
        return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
    }

    private func stepDecibelLadder(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let db = Double(a.micDecibels)
        if (mask & 1) == 0 {
            stepHoldBit((-42.0 ... -28.0).contains(db), bit: 0, hold: 0.35, dt: dt, mask: &mask, state: &s)
        } else if (mask & 2) == 0 {
            stepHoldBit((-27.5 ... -16.0).contains(db), bit: 1, hold: 0.35, dt: dt, mask: &mask, state: &s)
        } else if (mask & 4) == 0 {
            stepHoldBit(db > -15.5, bit: 2, hold: 0.20, dt: dt, mask: &mask, state: &s)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
    }

    private func stepBlinkCode(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        if a.isProximityCovered && !s.flagA {
            s.flagA = true
            let nextBit = mask.nonzeroBitCount
            if nextBit < 3 { _ = lockBit(nextBit, mask: &mask) }
        } else if !a.isProximityCovered {
            s.flagA = false
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: a.isProximityCovered ? 0.6 : 0.0, state: &s)
    }

    private func stepShadowHold(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        if (mask & 1) == 0 {
            stepHoldBit(a.isProximityCovered && a.gravityZ <= -0.75, bit: 0, hold: 0.35, dt: dt, mask: &mask, state: &s)
        } else if (mask & 2) == 0 {
            stepHoldBit(a.isProximityCovered && abs(a.roll) >= 0.85, bit: 1, hold: 0.35, dt: dt, mask: &mask, state: &s)
        } else if (mask & 4) == 0 {
            stepHoldBit(!a.isProximityCovered && a.gravityZ <= -0.75, bit: 2, hold: 0.35, dt: dt, mask: &mask, state: &s)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
    }

    private func stepLodestone(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let mag = a.magneticFieldMicroTesla
        if (mask & 1) == 0 {
            stepHoldBit(mag >= 115.0, bit: 0, hold: 0.30, dt: dt, mask: &mask, state: &s)
        } else if (mask & 2) == 0 {
            stepHoldBit(mag <= 65.0, bit: 1, hold: 0.30, dt: dt, mask: &mask, state: &s)
        } else if (mask & 4) == 0 {
            stepHoldBit(mag >= 140.0, bit: 2, hold: 0.30, dt: dt, mask: &mask, state: &s)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
    }

    private func stepShutterTrio(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        if a.didTakeScreenshot && !s.flagA {
            s.flagA = true
            let bit: Int
            if a.pitch >= 0.85 { bit = 0 }
            else if abs(a.roll) >= 0.85 { bit = 1 }
            else { bit = 2 }
            _ = lockBit(bit, mask: &mask)
        } else if !a.didTakeScreenshot {
            s.flagA = false
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: 0, state: &s)
    }

    private func stepHideAndSeek(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        if a.isLockedOrBackgrounded {
            s.flagA = true
        } else if s.flagA {
            s.flagA = false
            let nextBit = mask.nonzeroBitCount
            if nextBit < 3 { _ = lockBit(nextBit, mask: &mask) }
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: s.flagA ? 0.7 : 0.0, state: &s)
    }

    private func stepSilentEclipse(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let dim = a.screenBrightness <= 0.15
        let mute = a.outputVolume <= 0.05
        let covered = a.isProximityCovered
        if dim { _ = lockBit(0, mask: &mask) }
        if mute { _ = lockBit(1, mask: &mask) }
        if dim && mute && covered {
            stepHoldBit(true, bit: 2, hold: 0.35, dt: dt, mask: &mask, state: &s)
        } else {
            s.phase = max(0, s.phase - dt * 1.5)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
    }

    private func stepElevatorShaft(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let high = a.relativeAltitudeMeters >= 0.55 || a.pitch >= 1.10
        let low = a.relativeAltitudeMeters <= -0.30 || a.pitch <= -0.55
        let level = abs(a.pitch) <= 0.25 && abs(a.roll) <= 0.25
        if (mask & 1) == 0 {
            stepHoldBit(high, bit: 0, hold: 0.35, dt: dt, mask: &mask, state: &s)
        } else if (mask & 2) == 0 {
            stepHoldBit(low, bit: 1, hold: 0.35, dt: dt, mask: &mask, state: &s)
        } else if (mask & 4) == 0 {
            stepHoldBit(level, bit: 2, hold: 0.35, dt: dt, mask: &mask, state: &s)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
    }

    private func stepHeartbeatTap(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        if a.userAccelerationMagnitude < 0.12 {
            s.flagA = true // settled, ready for next tap
        } else if s.flagA && a.userAccelerationMagnitude >= 0.35 {
            s.flagA = false
            let nextBit = mask.nonzeroBitCount
            if nextBit < 3 { _ = lockBit(nextBit, mask: &mask) }
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: min(1.0, a.userAccelerationMagnitude / 0.35) * 0.5, state: &s)
    }

    private func stepNorthPole(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let upright = a.pitch >= 0.90
        let northDiff = abs(atan2(sin(a.yaw), cos(a.yaw)))
        let facingNorth = northDiff <= 0.45
        let steady = a.userAccelerationMagnitude < 0.06
        if upright { _ = lockBit(0, mask: &mask) }
        if upright && facingNorth { _ = lockBit(1, mask: &mask) }
        if (mask & 3) == 3 {
            stepHoldBit(upright && facingNorth && steady, bit: 2, hold: 0.50, dt: dt, mask: &mask, state: &s)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
    }

    // MARK: - Original 3 Co-Op Evaluators

    private func stepPassTheLight(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        if !s.flagA { s.flagA = true; s.markerA = 1.0 }
        var mask = s.counter
        let coupled = abs(a.roll) >= 0.38 && abs(b.roll) >= 0.38 && ((a.roll > 0 && b.roll < 0) || (a.roll < 0 && b.roll > 0))
        if coupled {
            let rate = 0.55 * dt
            if abs(a.roll) >= abs(b.roll) + 0.06 { s.markerA = max(0.0, s.markerA - rate) }
            else if abs(b.roll) >= abs(a.roll) + 0.06 { s.markerA = min(1.0, s.markerA + rate) }
            else if s.markerA > 0.5 { s.markerA = max(0.0, s.markerA - rate) }
            else { s.markerA = min(1.0, s.markerA + rate) }
        }
        let fluidA = s.markerA
        let fluidB = 1.0 - fluidA
        if (mask & 1) == 0 && fluidB >= 0.90 { _ = lockBit(0, mask: &mask) }
        if (mask & 1) != 0 && (mask & 2) == 0 && fluidA >= 0.90 { _ = lockBit(1, mask: &mask) }
        if (mask & 3) == 3 && (mask & 4) == 0 {
            let balanced = abs(fluidA - 0.5) <= 0.08 && abs(a.roll) <= 0.22 && abs(b.roll) <= 0.22
            stepHoldBit(balanced, bit: 2, hold: 0.85, dt: dt, mask: &mask, state: &s)
        }
        let live = (mask & 1) == 0 ? fluidB / 0.90 : ((mask & 2) == 0 ? fluidA / 0.90 : s.phase)
        return bitmaskResult(mask: mask, total: 3, liveProgress: live, state: &s)
    }

    private func stepOppositeWorlds(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let round = min(2, mask.nonzeroBitCount)
        let inv = (round == 2)
        let dA = inv ? (1.0 - Double(b.outputVolume)) : Double(b.outputVolume)
        let dB = inv ? (1.0 - Double(a.outputVolume)) : Double(a.outputVolume)
        let targets: [(Double, Double, Double)] = [(0.25, 0.75, 0.09), (0.81, 0.31, 0.09), (0.56, 0.19, 0.08)]
        let (tA, tB, tol) = targets[round]
        let errA = abs(dA - tA), errB = abs(dB - tB)
        stepHoldBit(errA <= tol && errB <= tol, bit: round, hold: 0.75, dt: dt, mask: &mask, state: &s)
        return bitmaskResult(mask: mask, total: 3, liveProgress: max(s.phase, max(0, 1.0 - (errA + errB)) * 0.7), state: &s)
    }

    private func stepGhostFlip(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let bothUp = a.gravityZ <= -0.70 && b.gravityZ <= -0.70
        let bothDown = a.gravityZ >= 0.70 && b.gravityZ >= 0.70
        if (mask & 1) == 0 {
            if bothUp {
                if a.userAccelerationMagnitude >= 0.35 { s.markerA = s.totalElapsed }
                if b.userAccelerationMagnitude >= 0.35 { s.markerB = s.totalElapsed }
                if s.markerA > 0 && s.markerB > 0 && abs(s.markerA - s.markerB) <= 0.38 {
                    _ = lockBit(0, mask: &mask); s.markerA = 0; s.markerB = 0; s.phase = 0
                }
            }
            return bitmaskResult(mask: mask, total: 3, liveProgress: (s.markerA > 0 || s.markerB > 0) ? 0.5 : 0.0, state: &s)
        } else if (mask & 2) == 0 {
            stepHoldBit(bothDown, bit: 1, hold: 1.2, dt: dt, mask: &mask, state: &s)
        } else if (mask & 4) == 0 {
            stepHoldBit(bothUp, bit: 2, hold: 0.20, dt: dt, mask: &mask, state: &s)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
    }

    // MARK: - 6 New Co-Op Multi-Light Evaluators

    private func stepMirrorTilt(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let synced = abs(a.roll - b.roll) <= 0.28
        if (mask & 1) == 0 {
            stepHoldBit(synced && a.roll <= -0.70, bit: 0, hold: 0.45, dt: dt, mask: &mask, state: &s)
        } else if (mask & 2) == 0 {
            stepHoldBit(synced && abs(a.roll) <= 0.20, bit: 1, hold: 0.45, dt: dt, mask: &mask, state: &s)
        } else if (mask & 4) == 0 {
            stepHoldBit(synced && a.roll >= 0.70, bit: 2, hold: 0.45, dt: dt, mask: &mask, state: &s)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
    }

    private func stepBrightnessSeesaw(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let bA = Double(a.screenBrightness), bB = Double(b.screenBrightness)
        let sumOK = abs((bA + bB) - 1.0) <= 0.18
        if (mask & 1) == 0 {
            stepHoldBit(sumOK && bA <= 0.22 && bB >= 0.78, bit: 0, hold: 0.40, dt: dt, mask: &mask, state: &s)
        } else if (mask & 2) == 0 {
            stepHoldBit(sumOK && (0.38...0.62).contains(bA), bit: 1, hold: 0.40, dt: dt, mask: &mask, state: &s)
        } else if (mask & 4) == 0 {
            stepHoldBit(sumOK && bA >= 0.78 && bB <= 0.22, bit: 2, hold: 0.40, dt: dt, mask: &mask, state: &s)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
    }

    private func stepDuetWhisper(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let aLoud = a.micDecibels > -28, aQuiet = a.micDecibels < -44
        let bLoud = b.micDecibels > -28, bQuiet = b.micDecibels < -44
        if (mask & 1) == 0 {
            stepHoldBit(aLoud && bQuiet, bit: 0, hold: 0.40, dt: dt, mask: &mask, state: &s)
        } else if (mask & 2) == 0 {
            stepHoldBit(bLoud && aQuiet, bit: 1, hold: 0.40, dt: dt, mask: &mask, state: &s)
        } else if (mask & 4) == 0 {
            stepHoldBit(aLoud && bLoud, bit: 2, hold: 0.40, dt: dt, mask: &mask, state: &s)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
    }

    private func stepPowerRelay(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        if (mask & 1) == 0 {
            stepHoldBit(a.isLowPowerMode && !b.isLowPowerMode, bit: 0, hold: 0.30, dt: dt, mask: &mask, state: &s)
        } else if (mask & 2) == 0 {
            stepHoldBit(a.isLowPowerMode && b.isLowPowerMode, bit: 1, hold: 0.30, dt: dt, mask: &mask, state: &s)
        } else if (mask & 4) == 0 {
            stepHoldBit(!a.isLowPowerMode && b.isLowPowerMode, bit: 2, hold: 0.30, dt: dt, mask: &mask, state: &s)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
    }

    private func stepBackToBack(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let opposite = abs(a.roll) >= 0.65 && abs(b.roll) >= 0.65 && abs(a.roll + b.roll) <= 0.30
        let bothUpright = a.pitch >= 1.0 && b.pitch >= 1.0
        let bothFaceDown = a.gravityZ >= 0.72 && b.gravityZ >= 0.72
        if (mask & 1) == 0 {
            stepHoldBit(opposite, bit: 0, hold: 0.40, dt: dt, mask: &mask, state: &s)
        } else if (mask & 2) == 0 {
            stepHoldBit(bothUpright, bit: 1, hold: 0.40, dt: dt, mask: &mask, state: &s)
        } else if (mask & 4) == 0 {
            stepHoldBit(bothFaceDown, bit: 2, hold: 0.40, dt: dt, mask: &mask, state: &s)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
    }

    private func stepBlindVolume(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        if (mask & 1) == 0 {
            stepHoldBit(a.isProximityCovered && b.outputVolume <= 0.06, bit: 0, hold: 0.35, dt: dt, mask: &mask, state: &s)
        } else if (mask & 2) == 0 {
            stepHoldBit(b.isProximityCovered && a.outputVolume >= 0.94, bit: 1, hold: 0.35, dt: dt, mask: &mask, state: &s)
        } else if (mask & 4) == 0 {
            stepHoldBit(!a.isProximityCovered && !b.isProximityCovered && abs(a.outputVolume - b.outputVolume) <= 0.12,
                        bit: 2, hold: 0.45, dt: dt, mask: &mask, state: &s)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
    }
}
