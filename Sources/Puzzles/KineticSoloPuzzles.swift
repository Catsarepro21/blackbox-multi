import Foundation
import SwiftUI

/// 18 original multi-stage, timing, rhythm, impulse, and gesture-driven solo puzzles.
struct KineticSoloPuzzle: CoopPuzzle {
    enum Mechanic: String, CaseIterable, Sendable {
        case pendulum
        case compassRose = "compass-rose"
        case heartbeat
        case staircase
        case whisperShout = "whisper-shout"
        case morseDash = "morse-dash"
        case coinFlip = "coin-flip"
        case shutter
        case dimmerSweep = "dimmer-sweep"
        case volumeLadder = "volume-ladder"
        case kineticJolt = "kinetic-jolt"
        case metronome
        case powerCycle = "power-cycle"
        case fluxSweep = "flux-sweep"
        case horizonSpin = "horizon-spin"
        case echoClap = "echo-clap"
        case covertOps = "covert-ops"
        case gravityWell = "gravity-well"
    }

    let mechanic: Mechanic
    var id: String { mechanic.rawValue }
    var mode: PuzzleMode { .solo }

    var accentColor: Color {
        switch mechanic {
        case .pendulum, .compassRose, .horizonSpin, .metronome, .gravityWell:
            return SwissTheme.cobalt
        case .heartbeat, .whisperShout, .morseDash, .echoClap, .kineticJolt:
            return SwissTheme.vermilion
        case .dimmerSweep, .volumeLadder, .powerCycle, .shutter, .coinFlip:
            return SwissTheme.ochre
        case .staircase, .fluxSweep, .covertOps:
            return SwissTheme.pine
        }
    }

    var requiredCapabilities: SensorCapability {
        switch mechanic {
        case .pendulum, .compassRose, .coinFlip, .kineticJolt, .metronome, .horizonSpin, .gravityWell:
            return [.motion]
        case .heartbeat, .morseDash:
            return [.proximity]
        case .staircase:
            return [.barometer]
        case .whisperShout, .echoClap:
            return [.microphone]
        case .shutter:
            return [.motion, .systemEvents]
        case .dimmerSweep, .volumeLadder:
            return [.screenAndVolume]
        case .powerCycle:
            return [.batteryAndPower, .screenAndVolume]
        case .fluxSweep:
            return [.magnetometer]
        case .covertOps:
            return [.proximity, .screenAndVolume, .motion, .systemEvents]
        }
    }

    var holdDuration: TimeInterval {
        switch mechanic {
        case .pendulum, .compassRose, .heartbeat, .morseDash, .coinFlip,
             .shutter, .dimmerSweep, .volumeLadder, .metronome, .fluxSweep,
             .horizonSpin, .echoClap, .staircase, .gravityWell:
            return 0.35
        case .whisperShout:
            return 0.30
        case .kineticJolt:
            return 0.90
        case .powerCycle:
            return 0.50
        case .covertOps:
            return 0.65
        }
    }

    var stageCount: Int {
        switch mechanic {
        case .pendulum, .compassRose, .metronome, .horizonSpin:
            return 4
        case .heartbeat, .staircase, .morseDash, .coinFlip, .dimmerSweep,
             .volumeLadder, .powerCycle, .fluxSweep, .gravityWell:
            return 3
        case .whisperShout, .shutter, .kineticJolt, .echoClap, .covertOps:
            return 2
        }
    }

    var glyph: String {
        switch mechanic {
        case .pendulum: return "metronome"
        case .compassRose: return "safari"
        case .heartbeat: return "waveform.path.ecg"
        case .staircase: return "stairs"
        case .whisperShout: return "speaker.wave.3"
        case .morseDash: return "ellipsis.rectangle"
        case .coinFlip: return "arrow.triangle.2.circlepath"
        case .shutter: return "camera.aperture"
        case .dimmerSweep: return "sun.min"
        case .volumeLadder: return "slider.vertical.3"
        case .kineticJolt: return "bolt.heart"
        case .metronome: return "tuningfork"
        case .powerCycle: return "power"
        case .fluxSweep: return "dot.radiowaves.left.and.right"
        case .horizonSpin: return "rotate.3d"
        case .echoClap: return "hands.clap"
        case .covertOps: return "eye.slash"
        case .gravityWell: return "cube.transparent"
        }
    }

    var clue: String {
        switch mechanic {
        case .pendulum:
            return "Swing left, right, left, right in steady beats without pausing too long."
        case .compassRose:
            return "Keep the phone flat and rotate smoothly through all four compass quarters."
        case .heartbeat:
            return "Cover and release the top sensor three times in a steady rhythm."
        case .staircase:
            return "Lift the phone steadily upward through three elevation steps."
        case .whisperShout:
            return "Hold complete silence to arm the chamber, then make a loud burst right away."
        case .morseDash:
            return "Cover briefly, then longer, then briefly again. Uncover fully between each."
        case .coinFlip:
            return "Start face up, flip completely face down briefly, then flip back face up."
        case .shutter:
            return "Stand the phone upright and take a screenshot."
        case .dimmerSweep:
            return "Sweep screen brightness low, then bright, then settle right in the middle."
        case .volumeLadder:
            return "Step media volume in order: low, middle, then high."
        case .kineticJolt:
            return "Give the phone a sharp shake, then freeze completely still."
        case .metronome:
            return "Tilt left and right in time with the oscillating beat bar four times."
        case .powerCycle:
            return "Switch Low Power Mode on, turn it back off, then brighten the screen."
        case .fluxSweep:
            return "Bring a magnet close until the field peaks, then pull it back away."
        case .horizonSpin:
            return "Roll the phone smoothly through a full 360° barrel turn."
        case .echoClap:
            return "Clap twice with a brief quiet gap between beats."
        case .covertOps:
            return "Cover the top sensor, then uncover with a dim, steady screen—or start screen recording."
        case .gravityWell:
            return "Cycle through three orientations in order: flat face up, upright, then face down."
        }
    }

    func evaluate(alpha: TelemetryPacket, beta: TelemetryPacket, uwb: UWBState) -> PuzzleEvaluation {
        var state = PuzzleSessionState(stageCount: stageCount)
        return step(alpha: alpha, beta: beta, uwb: uwb, deltaTime: 0, state: &state)
    }

    func step(
        alpha: TelemetryPacket,
        beta: TelemetryPacket,
        uwb: UWBState,
        deltaTime: TimeInterval,
        state: inout PuzzleSessionState
    ) -> PuzzleEvaluation {
        let dt = max(0, deltaTime)
        state.stageCount = stageCount
        state.totalElapsed += dt

        switch mechanic {
        case .pendulum:
            return stepPendulum(alpha, dt: dt, state: &state)
        case .compassRose:
            return stepCompassRose(alpha, dt: dt, state: &state)
        case .heartbeat:
            return stepHeartbeat(alpha, dt: dt, state: &state)
        case .staircase:
            return stepStaircase(alpha, dt: dt, state: &state)
        case .whisperShout:
            return stepWhisperShout(alpha, dt: dt, state: &state)
        case .morseDash:
            return stepMorseDash(alpha, dt: dt, state: &state)
        case .coinFlip:
            return stepCoinFlip(alpha, dt: dt, state: &state)
        case .shutter:
            return stepShutter(alpha, dt: dt, state: &state)
        case .dimmerSweep:
            return stepDimmerSweep(alpha, dt: dt, state: &state)
        case .volumeLadder:
            return stepVolumeLadder(alpha, dt: dt, state: &state)
        case .kineticJolt:
            return stepKineticJolt(alpha, dt: dt, state: &state)
        case .metronome:
            return stepMetronome(alpha, dt: dt, state: &state)
        case .powerCycle:
            return stepPowerCycle(alpha, dt: dt, state: &state)
        case .fluxSweep:
            return stepFluxSweep(alpha, dt: dt, state: &state)
        case .horizonSpin:
            return stepHorizonSpin(alpha, dt: dt, state: &state)
        case .echoClap:
            return stepEchoClap(alpha, dt: dt, state: &state)
        case .covertOps:
            return stepCovertOps(alpha, dt: dt, state: &state)
        case .gravityWell:
            return stepGravityWell(alpha, dt: dt, state: &state)
        }
    }

    // MARK: - Solo Mechanics

    private func stepPendulum(_ a: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 4 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        if state.stage > 0 {
            state.stageElapsed += dt
            if state.stageElapsed > 2.6 {
                state.stage = 0
                state.stageElapsed = 0
                state.counter = 0
            }
        }
        let wantLeft = state.stage.isMultiple(of: 2)
        let targetHit = wantLeft ? (a.roll <= -0.75) : (a.roll >= 0.75)
        let sub = wantLeft ? clamp01(-a.roll / 0.75) : clamp01(a.roll / 0.75)
        state.phase = sub
        if targetHit {
            state.stage += 1
            state.counter = state.stage
            state.stageElapsed = 0
        }
        let solved = state.stage >= 4
        return PuzzleEvaluation(isConditionMet: solved, closeness: stageCloseness(stage: state.stage, total: 4, sub: sub))
    }

    private func stepCompassRose(_ a: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 4 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        if !state.flagA {
            state.markerA = a.yaw
            state.flagA = true
        }
        let isFlat = abs(a.pitch) <= 0.45 && a.gravityZ <= -0.65
        let rawDelta = positiveAngle(a.yaw - state.markerA)
        let needed = Double(state.stage + 1) * (.pi * 0.5)
        let withinQuarter = abs(shortestAngleDelta(rawDelta, needed)) <= 0.42
        let sub = isFlat ? clamp01(1.0 - abs(shortestAngleDelta(rawDelta, needed)) / (.pi * 0.5)) : 0
        state.phase = clamp01(rawDelta / (2.0 * .pi))
        if isFlat && withinQuarter {
            state.stage += 1
            state.counter = state.stage
        }
        let solved = state.stage >= 4
        return PuzzleEvaluation(isConditionMet: solved, closeness: stageCloseness(stage: state.stage, total: 4, sub: sub))
    }

    private func stepHeartbeat(_ a: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 3 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        if state.stage > 0 {
            state.stageElapsed += dt
            if state.stageElapsed > 2.0 {
                state.stage = 0
                state.counter = 0
                state.stageElapsed = 0
                state.flagA = false
            }
        }
        if a.isProximityCovered && !state.flagA {
            state.flagA = true
            let validGap = state.stage == 0 || (state.stageElapsed >= 0.20 && state.stageElapsed <= 1.6)
            if validGap {
                state.stage += 1
                state.counter = state.stage
                state.stageElapsed = 0
            } else {
                state.stage = 1
                state.counter = 1
                state.stageElapsed = 0
            }
        } else if !a.isProximityCovered {
            state.flagA = false
        }
        state.phase = a.isProximityCovered ? 1.0 : clamp01(1.0 - state.stageElapsed / 1.6)
        let solved = state.stage >= 3
        return PuzzleEvaluation(isConditionMet: solved, closeness: stageCloseness(stage: state.stage, total: 3, sub: a.isProximityCovered ? 0.8 : 0.2))
    }

    private func stepStaircase(_ a: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 3 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        if !state.flagA {
            state.markerA = a.relativeAltitudeMeters
            state.flagA = true
        }
        let climb = a.relativeAltitudeMeters - state.markerA
        let thresholds = [0.35, 0.70, 1.05]
        let target = thresholds[min(state.stage, 2)]
        let prev = state.stage == 0 ? 0.0 : thresholds[state.stage - 1]
        let sub = clamp01((climb - prev) / max(0.05, target - prev))
        state.phase = clamp01(climb / 1.05)
        if climb >= target {
            state.stage += 1
            state.counter = state.stage
        }
        let solved = state.stage >= 3
        return PuzzleEvaluation(isConditionMet: solved, closeness: stageCloseness(stage: state.stage, total: 3, sub: sub))
    }

    private func stepWhisperShout(_ a: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 2 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        if state.stage == 0 {
            if a.micDecibels <= -42.0 {
                state.stageElapsed += dt
                let sub = clamp01(state.stageElapsed / 0.75)
                state.phase = sub
                if state.stageElapsed >= 0.75 {
                    state.stage = 1
                    state.stageElapsed = 0
                }
                return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 2, sub: sub))
            } else {
                state.stageElapsed = max(0, state.stageElapsed - dt * 1.5)
                state.phase = clamp01(state.stageElapsed / 0.75)
                return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 2, sub: state.phase))
            }
        } else {
            state.stageElapsed += dt
            if state.stageElapsed > 3.5 {
                state.stage = 0
                state.stageElapsed = 0
                state.phase = 0
                return PuzzleEvaluation(isConditionMet: false, closeness: 0)
            }
            let shoutNorm = clamp01((Double(a.micDecibels) + 42.0) / 26.0)
            state.phase = shoutNorm
            if a.micDecibels >= -22.0 {
                state.stage = 2
                return PuzzleEvaluation(isConditionMet: true, closeness: 1)
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 1, total: 2, sub: shoutNorm))
        }
    }

    private func stepMorseDash(_ a: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 3 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        // Short, long, short. The boundary leaves no unclassified interval.
        if a.isProximityCovered {
            if !state.flagA {
                state.flagA = true
                state.markerA = 0
            }
            state.markerA += dt
            state.stageElapsed = 0
            state.phase = clamp01(state.markerA / 0.8)
        } else {
            if state.flagA {
                let held = state.markerA
                state.flagA = false
                state.markerA = 0
                let matches: Bool
                switch state.stage {
                case 0, 2: matches = held >= 0.04 && held <= MorseTiming.shortLimit
                case 1: matches = held > MorseTiming.shortLimit
                default: matches = false
                }
                if matches {
                    state.stage += 1
                    state.counter = state.stage
                    state.stageElapsed = 0
                } else {
                    state.stage = 0
                    state.counter = 0
                    state.stageElapsed = 0
                }
            } else if state.stage > 0 {
                state.stageElapsed += dt
                if state.stageElapsed > 3.5 {
                    state.stage = 0
                    state.counter = 0
                    state.stageElapsed = 0
                }
            }
            state.phase = 0
        }
        let solved = state.stage >= 3
        return PuzzleEvaluation(isConditionMet: solved, closeness: stageCloseness(stage: state.stage, total: 3, sub: state.phase))
    }

    private func stepCoinFlip(_ a: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 3 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        let faceUp = a.gravityZ <= -0.75 && abs(a.roll) < 0.8
        let faceDown = a.isFaceDown
        switch state.stage {
        case 0:
            // Must first establish face-up AND begin tipping toward face-down
            if faceUp { state.flagA = true }
            if state.flagA && faceDown {
                state.stage = 1
                state.stageElapsed = 0
            }
            let sub = state.flagA ? clamp01((a.gravityZ + 0.75) / 1.4) : 0
            state.phase = sub
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 3, sub: sub))
        case 1:
            if faceDown {
                state.stageElapsed += dt
                let sub = clamp01(state.stageElapsed / 0.30)
                state.phase = sub
                if state.stageElapsed >= 0.30 {
                    state.stage = 2
                    state.stageElapsed = 0
                }
                return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 1, total: 3, sub: sub))
            } else {
                state.stage = 0
                state.stageElapsed = 0
                state.phase = 0
                return PuzzleEvaluation(isConditionMet: false, closeness: 0)
            }
        default:
            state.stageElapsed += dt
            if state.stageElapsed > 3.0 {
                state.stage = 0
                state.stageElapsed = 0
                state.flagA = false
                return PuzzleEvaluation(isConditionMet: false, closeness: 0)
            }
            let sub = clamp01((-a.gravityZ + 0.65) / 1.4)
            state.phase = sub
            if faceUp {
                state.stage = 3
                return PuzzleEvaluation(isConditionMet: true, closeness: 1)
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 2, total: 3, sub: sub))
        }
    }

    private func stepShutter(_ a: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 2 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        let upright = a.pitch >= 1.15
        let uprightScore = clamp01(a.pitch / 1.15)
        state.phase = uprightScore
        if state.stage == 0 {
            if upright {
                state.stage = 1
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 2, sub: uprightScore))
        } else {
            if !upright {
                state.stage = 0
                return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 2, sub: uprightScore))
            }
            if a.didTakeScreenshot {
                state.stage = 2
                state.phase = 1
                return PuzzleEvaluation(isConditionMet: true, closeness: 1)
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 1, total: 2, sub: 0.4))
        }
    }

    private func stepDimmerSweep(_ a: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 3 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        let b = Double(a.screenBrightness)
        state.phase = b
        switch state.stage {
        case 0:
            let sub = clamp01(1.0 - max(0, b - 0.15) / 0.85)
            if b <= 0.15 { state.stage = 1 }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 3, sub: sub))
        case 1:
            let sub = clamp01(b / 0.85)
            if b >= 0.85 { state.stage = 2 }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 1, total: 3, sub: sub))
        default:
            let gap = abs(b - 0.50)
            let sub = clamp01(1.0 - max(0, gap - 0.08) / 0.42)
            if gap <= 0.08 {
                state.stage = 3
                return PuzzleEvaluation(isConditionMet: true, closeness: 1)
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 2, total: 3, sub: sub))
        }
    }

    private func stepVolumeLadder(_ a: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 3 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        let v = Double(a.outputVolume)
        state.phase = v
        switch state.stage {
        case 0:
            let sub = clamp01(1.0 - max(0, v - 0.15) / 0.85)
            if v <= 0.15 { state.stage = 1 }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 3, sub: sub))
        case 1:
            let gap = abs(v - 0.50)
            let sub = clamp01(1.0 - max(0, gap - 0.10) / 0.40)
            if gap <= 0.10 { state.stage = 2 }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 1, total: 3, sub: sub))
        default:
            let sub = clamp01(v / 0.85)
            if v >= 0.85 {
                state.stage = 3
                return PuzzleEvaluation(isConditionMet: true, closeness: 1)
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 2, total: 3, sub: sub))
        }
    }

    private func stepKineticJolt(_ a: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage == 0 {
            let sub = clamp01(a.userAccelerationMagnitude / 1.1)
            state.phase = sub
            if a.userAccelerationMagnitude >= 0.85 {
                state.stage = 1
                state.stageElapsed = 0
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 2, sub: sub))
        } else {
            state.stageElapsed += dt
            if state.stageElapsed > 3.5 && a.userAccelerationMagnitude > 0.06 {
                state.stage = 0
                state.stageElapsed = 0
                return PuzzleEvaluation(isConditionMet: false, closeness: 0)
            }
            let still = a.userAccelerationMagnitude <= 0.06
            let sub = clamp01(1.0 - max(0, a.userAccelerationMagnitude - 0.06) / 0.5)
            state.phase = sub
            return PuzzleEvaluation(isConditionMet: still, closeness: stageCloseness(stage: 1, total: 2, sub: sub))
        }
    }

    private func stepMetronome(_ a: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 4 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        // Beat oscillates every 1.2s: even beats = left (roll <= -0.45), odd beats = right (roll >= 0.45)
        let period = 1.2
        let beatIndex = Int(floor(state.totalElapsed / period))
        let beatPhase = (state.totalElapsed.truncatingRemainder(dividingBy: period)) / period
        let wantLeft = beatIndex.isMultiple(of: 2)
        state.phase = beatPhase
        state.flagA = wantLeft

        if beatIndex != Int(state.markerA) {
            // New beat started: check if previous beat was hit
            if !state.flagB && state.stage > 0 {
                state.stage = 0
                state.counter = 0
            }
            state.markerA = Double(beatIndex)
            state.flagB = false
        }

        let aligned = wantLeft ? (a.roll <= -0.45) : (a.roll >= 0.45)
        if aligned && !state.flagB {
            state.flagB = true
            state.stage += 1
            state.counter = state.stage
        }
        let sub = wantLeft ? clamp01(-a.roll / 0.45) : clamp01(a.roll / 0.45)
        let solved = state.stage >= 4
        return PuzzleEvaluation(isConditionMet: solved, closeness: stageCloseness(stage: state.stage, total: 4, sub: sub))
    }

    private func stepPowerCycle(_ a: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 3 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        switch state.stage {
        case 0:
            if a.isLowPowerMode {
                state.stageElapsed += dt
                state.phase = clamp01(state.stageElapsed / 0.35)
                if state.stageElapsed >= 0.35 {
                    state.stage = 1
                    state.stageElapsed = 0
                }
            } else {
                state.stageElapsed = 0
                state.phase = 0
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 3, sub: state.phase))
        case 1:
            if !a.isLowPowerMode {
                state.stage = 2
                state.phase = 0.5
            } else {
                state.phase = 0.2
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 1, total: 3, sub: state.phase))
        default:
            let sub = clamp01(Double(a.screenBrightness) / 0.78)
            state.phase = sub
            if !a.isLowPowerMode && a.screenBrightness >= 0.78 {
                state.stage = 3
                return PuzzleEvaluation(isConditionMet: true, closeness: 1)
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 2, total: 3, sub: sub))
        }
    }

    private func stepFluxSweep(_ a: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 3 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        let f = a.magneticFieldMicroTesla
        state.markerA = max(state.markerA, f)
        switch state.stage {
        case 0:
            let sub = clamp01((f - 50.0) / 85.0)
            state.phase = sub
            if f >= 135.0 {
                state.stage = 1
                state.stageElapsed = 0
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 3, sub: sub))
        case 1:
            if f >= 120.0 {
                state.stageElapsed += dt
                state.phase = clamp01(state.stageElapsed / 0.35)
                if state.stageElapsed >= 0.35 {
                    state.stage = 2
                }
            } else {
                state.stage = 0
                state.stageElapsed = 0
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 1, total: 3, sub: state.phase))
        default:
            let sub = clamp01((135.0 - f) / 60.0)
            state.phase = sub
            if f <= 75.0 {
                state.stage = 3
                return PuzzleEvaluation(isConditionMet: true, closeness: 1)
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 2, total: 3, sub: sub))
        }
    }

    private func stepHorizonSpin(_ a: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 4 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        // Checkpoints: roll near +pi/2, +-pi, -pi/2, then back to 0
        let checkpoints = [Double.pi * 0.5, Double.pi, -Double.pi * 0.5, 0.0]
        let target = checkpoints[state.stage]
        let dist = abs(shortestAngleDelta(a.roll, target))
        let sub = clamp01(1.0 - dist / (.pi * 0.5))
        state.phase = sub
        if dist <= 0.42 {
            state.stage += 1
            state.counter = state.stage
        }
        let solved = state.stage >= 4
        return PuzzleEvaluation(isConditionMet: solved, closeness: stageCloseness(stage: state.stage, total: 4, sub: sub))
    }

    private func stepEchoClap(_ a: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 2 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        let isLoud = a.micDecibels >= -22.0
        let isQuiet = a.micDecibels <= -35.0
        state.phase = clamp01((Double(a.micDecibels) + 60.0) / 42.0)

        if state.stage == 0 {
            if isLoud {
                state.stage = 1
                state.stageElapsed = 0
                state.flagA = false // waiting for quiet valley
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 2, sub: state.phase))
        } else {
            state.stageElapsed += dt
            if state.stageElapsed > 2.2 {
                state.stage = 0
                state.stageElapsed = 0
                state.flagA = false
                return PuzzleEvaluation(isConditionMet: false, closeness: 0)
            }
            if isQuiet { state.flagA = true }
            if state.flagA && isLoud && state.stageElapsed >= 0.20 {
                state.stage = 2
                return PuzzleEvaluation(isConditionMet: true, closeness: 1)
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 1, total: 2, sub: state.flagA ? 0.65 : 0.3))
        }
    }

    private func stepCovertOps(_ a: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if a.isScreenCaptured {
            state.stage = 2
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        if state.stage == 0 {
            if a.isProximityCovered {
                state.stageElapsed += dt
                state.phase = clamp01(state.stageElapsed / 0.50)
                if state.stageElapsed >= 0.50 {
                    state.stage = 1
                    state.stageElapsed = 0
                }
            } else {
                state.stageElapsed = 0
                state.phase = 0
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 2, sub: state.phase))
        } else {
            let uncovered = !a.isProximityCovered
            let dim = a.screenBrightness <= 0.15
            let still = a.userAccelerationMagnitude <= 0.08
            let score = (uncovered ? 0.34 : 0) + clamp01(1.0 - max(0, Double(a.screenBrightness) - 0.15) / 0.85) * 0.33 + clamp01(1.0 - max(0, a.userAccelerationMagnitude - 0.08) / 0.3) * 0.33
            state.phase = score
            let met = uncovered && dim && still
            return PuzzleEvaluation(isConditionMet: met, closeness: stageCloseness(stage: 1, total: 2, sub: score))
        }
    }

    private func stepGravityWell(_ a: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 3 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        switch state.stage {
        case 0:
            // Must be flat face-up AND slightly moved/held for 0.25s so default idle (0s) does not instant-skip
            let flatUp = a.gravityZ <= -0.90 && abs(a.pitch) <= 0.20 && abs(a.roll) <= 0.20
            if flatUp && a.userAccelerationMagnitude <= 0.10 {
                state.stageElapsed += dt
                state.phase = clamp01(state.stageElapsed / 0.25)
                if state.stageElapsed >= 0.25 {
                    state.stage = 1
                    state.stageElapsed = 0
                }
            } else {
                state.stageElapsed = 0
                state.phase = 0
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 3, sub: state.phase))
        case 1:
            let upright = a.pitch >= 1.20
            let sub = clamp01(a.pitch / 1.20)
            state.phase = sub
            if upright {
                state.stage = 2
                state.stageElapsed = 0
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 1, total: 3, sub: sub))
        default:
            let down = a.isFaceDown
            let sub = clamp01((a.gravityZ + 1.0) / 1.65)
            state.phase = sub
            if down {
                state.stage = 3
                return PuzzleEvaluation(isConditionMet: true, closeness: 1)
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 2, total: 3, sub: sub))
        }
    }

    static let all: [KineticSoloPuzzle] = Mechanic.allCases.map(KineticSoloPuzzle.init)
}

// MARK: - Shared Math Helpers

func clamp01(_ value: Double) -> Double {
    guard !value.isNaN else { return 0 }
    return min(1.0, max(0.0, value))
}

func stageCloseness(stage: Int, total: Int, sub: Double) -> Double {
    guard total > 0 else { return clamp01(sub) }
    if stage >= total { return 1.0 }
    return clamp01((Double(stage) + clamp01(sub)) / Double(total))
}

func shortestAngleDelta(_ a: Double, _ b: Double) -> Double {
    var diff = (a - b).truncatingRemainder(dividingBy: 2.0 * .pi)
    if diff > .pi { diff -= 2.0 * .pi }
    if diff < -.pi { diff += 2.0 * .pi }
    return diff
}

func positiveAngle(_ value: Double) -> Double {
    let mod = value.truncatingRemainder(dividingBy: 2.0 * .pi)
    return mod < 0 ? mod + 2.0 * .pi : mod
}
