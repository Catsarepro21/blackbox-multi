import Foundation
import SwiftUI

/// Multi-light Blackbox-inspired solo and co-op puzzles with monotonic partial-win lock-in.
/// `PuzzleSessionState.counter` stores the active bitmask of lit targets (bits 0..<stageCount),
/// while `PuzzleSessionState.stage` mirrors `litCount` so existing stage chimes and HUD stay in sync.
enum BlackboxPuzzle: String, CaseIterable, CoopPuzzle, Sendable {
    // 6 Solo Multi-Light Puzzles (2 new constellations)
    case plumbTriad = "plumb-triad"
    case fourWinds = "four-winds"
    case threeVoices = "three-voices"
    case solstice = "solstice"
    case hushAndRoar = "hush-and-roar"
    case thermalLift = "thermal-lift"

    // 3 Co-Op Multi-Light Puzzles (1 new constellation, zero UWB required)
    case passTheLight = "pass-the-light"
    case oppositeWorlds = "opposite-worlds"
    case ghostFlip = "ghost-flip"

    var id: String { rawValue }

    var mode: PuzzleMode {
        switch self {
        case .passTheLight, .oppositeWorlds, .ghostFlip:
            return .coop
        default:
            return .solo
        }
    }

    var accentColor: Color {
        switch self {
        case .plumbTriad:     return Color(red: 1.00, green: 0.34, blue: 0.56) // Classic Blackbox pink
        case .fourWinds:      return Color(red: 0.36, green: 0.85, blue: 1.00) // Compass cyan
        case .threeVoices:    return Color(red: 1.00, green: 0.66, blue: 0.28) // Warm amber
        case .solstice:       return Color(red: 0.99, green: 0.84, blue: 0.36) // Solar gold
        case .hushAndRoar:    return Color(red: 0.64, green: 0.52, blue: 1.00) // Acoustic violet
        case .thermalLift:    return Color(red: 0.32, green: 0.92, blue: 0.74) // Thermal mint
        case .passTheLight:   return Color(red: 1.00, green: 0.88, blue: 0.62) // Starlight ivory
        case .oppositeWorlds: return Color(red: 1.00, green: 0.42, blue: 0.62) // Cross-wired coral
        case .ghostFlip:      return Color(red: 0.78, green: 0.66, blue: 1.00) // Eclipse lavender
        }
    }

    var stageCount: Int {
        switch self {
        case .fourWinds: return 4
        default: return 3
        }
    }

    var holdDuration: TimeInterval { 0.12 }

    var requiredCapabilities: SensorCapability {
        switch self {
        case .plumbTriad, .fourWinds, .thermalLift, .passTheLight, .ghostFlip:
            return .motion
        case .threeVoices, .solstice, .oppositeWorlds:
            return .screenAndVolume
        case .hushAndRoar:
            return .microphone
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
        case .plumbTriad:     return "triangle"
        case .fourWinds:      return "safari"
        case .threeVoices:    return "speaker.wave.3"
        case .solstice:       return "sun.max"
        case .hushAndRoar:    return "waveform"
        case .thermalLift:    return "wind"
        case .passTheLight:   return "arrow.left.arrow.right"
        case .oppositeWorlds: return "speaker.wave.2"
        case .ghostFlip:      return "arrow.triangle.2.circlepath"
        }
    }

    /// Poetic Tier-1 whisper (non-spoiling).
    var whisperHint: String {
        switch self {
        case .plumbTriad:     return "Gravity knows three sides of the glass."
        case .fourWinds:      return "Turn like a needle searching for every horizon."
        case .threeVoices:    return "Silence, thunder, and the calm between them."
        case .solstice:       return "Midnight, high noon, and dusk live in your thumb."
        case .hushAndRoar:    return "A secret, a shout, and a held breath."
        case .thermalLift:    return "Still air, a sudden gust, then climb."
        case .passTheLight:   return "Light has weight. Lean into the dark."
        case .oppositeWorlds: return "The buttons on your side aren't wired to you."
        case .ghostFlip:      return "Move like one shadow. Start with the table."
        }
    }

    /// Directional Tier-2 nudge.
    var nudgeHint: String {
        switch self {
        case .plumbTriad:     return "Rotate the phone through three distinct orientations—flat, sideways, and inverted—holding each briefly."
        case .fourWinds:      return "Spin slowly in a full circle, pausing at each of the four cardinal directions."
        case .threeVoices:    return "Use your volume buttons to lock mute, maximum, and middle volume."
        case .solstice:       return "Slide screen brightness all the way down, all the way up, and right in the middle."
        case .hushAndRoar:    return "Give the microphone a soft whisper, a loud clap or shout, and a quiet pause."
        case .thermalLift:    return "Hold the phone completely still, give it a crisp shake, and point its top edge skyward."
        case .passTheLight:   return "Tilt the bright phone toward your partner's while they lean in to catch the spill."
        case .oppositeWorlds: return "Press your volume buttons and watch your partner's beam move—guide each other into the rings."
        case .ghostFlip:      return "Knock the table together, flip both phones face-down blind, then snap face-up together."
        }
    }

    /// Explicit Tier-3 solution (used as `clue`).
    var clue: String {
        switch self {
        case .plumbTriad:
            return "Light all three arcs in any order: rest the phone flat face-up, tilt it sideways into landscape, and flip it face-down or upside-down, holding each for half a second."
        case .fourWinds:
            return "Turn the phone in a circle to face all four 90-degree compass headings, holding each cardinal direction for half a second until its diamond lights."
        case .threeVoices:
            return "Lock three volume targets in any order: turn media volume all the way down (0%), all the way up (100%), and near the middle (~50%)."
        case .solstice:
            return "Lock three brightness targets in any order: dim the screen below 10%, brighten it above 90%, and pause near 50%."
        case .hushAndRoar:
            return "Unlock three acoustic lights in any order: speak softly near the mic, make one loud clap or shout, and stay completely silent for 1.5 seconds."
        case .thermalLift:
            return "Lock three motion lights in any order: set the phone still for 1 second, give it a brisk shake, and tilt the top edge upright toward the sky."
        case .passTheLight:
            return "Tilt phones toward each other in opposite directions (~25 degrees) to pour all starlight from A to B, pour it back to A, then level both phones flat near 50/50."
        case .oppositeWorlds:
            return "A's volume buttons control B's bar and B's control A's. Align both bars inside the glowing rings across 3 rounds—on round 3, the polarity flips."
        case .ghostFlip:
            return "Step 1: With both phones flat face-up, knock the table together. Step 2: Flip both face-down and hold still for 1.2s. Step 3: Flip both face-up together."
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
        case .plumbTriad:
            return stepPlumbTriad(a, dt: dt, state: &s)
        case .fourWinds:
            return stepFourWinds(a, dt: dt, state: &s)
        case .threeVoices:
            return stepThreeVoices(a, dt: dt, state: &s)
        case .solstice:
            return stepSolstice(a, dt: dt, state: &s)
        case .hushAndRoar:
            return stepHushAndRoar(a, dt: dt, state: &s)
        case .thermalLift:
            return stepThermalLift(a, dt: dt, state: &s)
        case .passTheLight:
            return stepPassTheLight(a, b, dt: dt, state: &s)
        case .oppositeWorlds:
            return stepOppositeWorlds(a, b, dt: dt, state: &s)
        case .ghostFlip:
            return stepGhostFlip(a, b, dt: dt, state: &s)
        }
    }

    // MARK: - Solo Multi-Light Evaluators (Any-Order Bitmask in s.counter)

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

    private func stepPlumbTriad(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let flat = a.gravityZ <= -0.80 && abs(a.roll) < 0.45
        let sideways = abs(a.roll) >= 1.10
        let inverted = a.gravityZ >= 0.72 || a.pitch <= -0.95

        let activeTarget: Int? = flat ? 0 : (sideways ? 1 : (inverted ? 2 : nil))
        if let target = activeTarget, (mask & (1 << target)) == 0 {
            s.phase = min(1.0, s.phase + dt / 0.45)
            if s.phase >= 1.0 {
                _ = lockBit(target, mask: &mask)
                s.phase = 0
            }
        } else {
            s.phase = max(0, s.phase - dt * 1.5)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
    }

    private func stepFourWinds(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        // Normalize yaw to [0, 2π)
        let twoPi = Double.pi * 2
        let angle = (a.yaw.truncatingRemainder(dividingBy: twoPi) + twoPi).truncatingRemainder(dividingBy: twoPi)
        let headings = [0.0, Double.pi * 0.5, Double.pi, Double.pi * 1.5]
        let tol = 0.56 // ~32 degrees

        var bestIndex: Int? = nil
        var bestCloseness = 0.0
        for (i, h) in headings.enumerated() where (mask & (1 << i)) == 0 {
            let diff = abs(atan2(sin(angle - h), cos(angle - h)))
            let close = max(0.0, 1.0 - diff / (Double.pi * 0.5))
            bestCloseness = max(bestCloseness, close)
            if diff <= tol {
                bestIndex = i
            }
        }
        if let idx = bestIndex {
            s.phase = min(1.0, s.phase + dt / 0.45)
            if s.phase >= 1.0 {
                _ = lockBit(idx, mask: &mask)
                s.phase = 0
            }
        } else {
            s.phase = max(0, s.phase - dt * 1.4)
        }
        return bitmaskResult(mask: mask, total: 4, liveProgress: max(s.phase, bestCloseness * 0.65), state: &s)
    }

    private func stepThreeVoices(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let v = Double(a.outputVolume)
        let target: Int? = v <= 0.05 ? 0 : (v >= 0.94 ? 1 : ((0.38...0.62).contains(v) ? 2 : nil))
        if let idx = target, (mask & (1 << idx)) == 0 {
            s.phase = min(1.0, s.phase + dt / 0.35)
            if s.phase >= 1.0 {
                _ = lockBit(idx, mask: &mask)
                s.phase = 0
            }
        } else {
            s.phase = max(0, s.phase - dt * 1.8)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
    }

    private func stepSolstice(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let b = Double(a.screenBrightness)
        let target: Int? = b <= 0.08 ? 0 : (b >= 0.92 ? 1 : ((0.40...0.60).contains(b) ? 2 : nil))
        if let idx = target, (mask & (1 << idx)) == 0 {
            s.phase = min(1.0, s.phase + dt / 0.35)
            if s.phase >= 1.0 {
                _ = lockBit(idx, mask: &mask)
                s.phase = 0
            }
        } else {
            s.phase = max(0, s.phase - dt * 1.8)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
    }

    private func stepHushAndRoar(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let db = Double(a.micDecibels)
        let isWhisper = (-42.0 ... -24.0).contains(db)
        let isRoar = db > -18.0
        let isSilent = db < -46.0

        if isRoar && (mask & (1 << 1)) == 0 {
            _ = lockBit(1, mask: &mask)
            s.phase = 0
        } else if isWhisper && (mask & (1 << 0)) == 0 {
            s.phase = min(1.0, s.phase + dt / 0.55)
            if s.phase >= 1.0 {
                _ = lockBit(0, mask: &mask)
                s.phase = 0
            }
        } else if isSilent && (mask & (1 << 2)) == 0 {
            s.markerA = min(1.0, s.markerA + dt / 1.5)
            if s.markerA >= 1.0 {
                _ = lockBit(2, mask: &mask)
                s.markerA = 0
            }
        } else {
            s.phase = max(0, s.phase - dt * 1.4)
            if !isSilent { s.markerA = max(0, s.markerA - dt * 2.0) }
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: max(s.phase, s.markerA), state: &s)
    }

    private func stepThermalLift(_ a: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let still = a.userAccelerationMagnitude < 0.045
        let shake = a.userAccelerationMagnitude >= 1.15
        let skyward = a.pitch >= 0.95

        if shake && (mask & (1 << 1)) == 0 {
            _ = lockBit(1, mask: &mask)
        }
        if still && (mask & (1 << 0)) == 0 {
            s.markerA = min(1.0, s.markerA + dt / 0.85)
            if s.markerA >= 1.0 {
                _ = lockBit(0, mask: &mask)
                s.markerA = 0
            }
        } else if !still {
            s.markerA = max(0, s.markerA - dt * 2.5)
        }
        if skyward && (mask & (1 << 2)) == 0 {
            s.phase = min(1.0, s.phase + dt / 0.45)
            if s.phase >= 1.0 {
                _ = lockBit(2, mask: &mask)
                s.phase = 0
            }
        } else {
            s.phase = max(0, s.phase - dt * 1.5)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: max(s.phase, s.markerA), state: &s)
    }

    // MARK: - Co-Op Multi-Light Evaluators (No UWB, Multipeer Latency Tolerant)

    /// Pass the Light: s.markerA stores fluidA (0...1, initialized to 1.0 via !s.flagA).
    private func stepPassTheLight(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        if !s.flagA {
            s.flagA = true
            s.markerA = 1.0 // Phone A starts full, B starts empty
        }
        var mask = s.counter
        let tiltMin = 0.38
        let flatMax = 0.22
        let coupled = abs(a.roll) >= tiltMin && abs(b.roll) >= tiltMin && ((a.roll > 0 && b.roll < 0) || (a.roll < 0 && b.roll > 0))

        if coupled {
            let rate = 0.55 * dt
            if abs(a.roll) >= abs(b.roll) + 0.06 {
                s.markerA = max(0.0, s.markerA - rate)
            } else if abs(b.roll) >= abs(a.roll) + 0.06 {
                s.markerA = min(1.0, s.markerA + rate)
            } else {
                // Equal opposite tilt flows from fuller phone to emptier phone
                if s.markerA > 0.5 { s.markerA = max(0.0, s.markerA - rate) }
                else { s.markerA = min(1.0, s.markerA + rate) }
            }
        }

        let fluidA = s.markerA
        let fluidB = 1.0 - fluidA

        // Light 0: Pour into B (>= 0.90)
        if (mask & 1) == 0 && fluidB >= 0.90 {
            _ = lockBit(0, mask: &mask)
        }
        // Light 1: Pour back into A (>= 0.90) after Light 0
        if (mask & 1) != 0 && (mask & 2) == 0 && fluidA >= 0.90 {
            _ = lockBit(1, mask: &mask)
        }
        // Light 2: Balance 50/50 flat after Lights 0 and 1
        if (mask & 3) == 3 && (mask & 4) == 0 {
            let balanced = abs(fluidA - 0.5) <= 0.08 && abs(a.roll) <= flatMax && abs(b.roll) <= flatMax
            if balanced {
                s.phase = min(1.0, s.phase + dt / 0.85)
                if s.phase >= 1.0 {
                    _ = lockBit(2, mask: &mask)
                    s.phase = 0
                }
            } else {
                s.phase = max(0, s.phase - dt * 1.2)
            }
        }

        let live: Double
        if (mask & 1) == 0 { live = fluidB / 0.90 }
        else if (mask & 2) == 0 { live = fluidA / 0.90 }
        else { live = s.phase }
        return bitmaskResult(mask: mask, total: 3, liveProgress: live, state: &s)
    }

    /// Opposite Worlds: Phone A's volume drives Phone B's beam and vice versa across 3 rings (round 3 inverted).
    private func stepOppositeWorlds(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let round = min(2, mask.nonzeroBitCount)
        let inverted = (round == 2)
        let displayA = inverted ? (1.0 - Double(b.outputVolume)) : Double(b.outputVolume)
        let displayB = inverted ? (1.0 - Double(a.outputVolume)) : Double(a.outputVolume)

        let targets: [(Double, Double, Double)] = [
            (0.25, 0.75, 0.09),
            (0.81, 0.31, 0.09),
            (0.56, 0.19, 0.08)
        ]
        let (tA, tB, tol) = targets[round]
        let errA = abs(displayA - tA)
        let errB = abs(displayB - tB)
        let inZone = errA <= tol && errB <= tol

        if inZone {
            s.phase = min(1.0, s.phase + dt / 0.75)
            if s.phase >= 1.0 {
                _ = lockBit(round, mask: &mask)
                s.phase = 0
            }
        } else {
            s.phase = max(0, s.phase - dt * 0.6)
        }

        let closeness = max(0.0, 1.0 - (errA + errB))
        return bitmaskResult(mask: mask, total: 3, liveProgress: max(s.phase, closeness * 0.7), state: &s)
    }

    /// Ghost Flip: Knock table together -> flip both face-down blind -> snap face-up together.
    private func stepGhostFlip(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        var mask = s.counter
        let bothFaceUp = a.gravityZ <= -0.70 && b.gravityZ <= -0.70
        let bothFaceDown = a.gravityZ >= 0.70 && b.gravityZ >= 0.70

        if (mask & 1) == 0 {
            // Light 0: Simultaneous table knock while flat face-up
            if bothFaceUp {
                if a.userAccelerationMagnitude >= 0.35 { s.markerA = s.totalElapsed }
                if b.userAccelerationMagnitude >= 0.35 { s.markerB = s.totalElapsed }
                if s.markerA > 0 && s.markerB > 0 && abs(s.markerA - s.markerB) <= 0.38 {
                    _ = lockBit(0, mask: &mask)
                    s.markerA = 0
                    s.markerB = 0
                    s.phase = 0
                }
            }
            let live = (s.markerA > 0 || s.markerB > 0) ? 0.5 : (bothFaceUp ? 0.2 : 0.0)
            return bitmaskResult(mask: mask, total: 3, liveProgress: live, state: &s)
        } else if (mask & 2) == 0 {
            // Light 1: Flip both face-down and hold blind for 1.2s
            if bothFaceDown {
                s.phase = min(1.0, s.phase + dt / 1.2)
                if s.phase >= 1.0 {
                    _ = lockBit(1, mask: &mask)
                    s.phase = 0
                }
            } else {
                s.phase = max(0, s.phase - dt * 1.5)
            }
            return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
        } else if (mask & 4) == 0 {
            // Light 2: Snap both face-up together
            if bothFaceUp {
                s.phase = min(1.0, s.phase + dt / 0.20)
                if s.phase >= 1.0 {
                    _ = lockBit(2, mask: &mask)
                    s.phase = 0
                }
            }
            return bitmaskResult(mask: mask, total: 3, liveProgress: s.phase, state: &s)
        }
        return bitmaskResult(mask: mask, total: 3, liveProgress: 1.0, state: &s)
    }
}
