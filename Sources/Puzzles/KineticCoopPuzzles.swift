import Foundation
import SwiftUI

/// 18 original synchronized, relay, call-and-response, and UWB-choreographed 2-player co-op puzzles.
struct KineticCoopPuzzle: CoopPuzzle {
    enum Mechanic: String, CaseIterable, Sendable {
        case syncPulse = "sync-pulse"
        case passingBaton = "passing-baton"
        case duetEcho = "duet-echo"
        case waltz
        case counterSpin = "counter-spin"
        case lightWave = "light-wave"
        case accord
        case orbit
        case domino
        case volumeChorus = "volume-chorus"
        case flipFlop = "flip-flop"
        case powerHandoff = "power-handoff"
        case elevator
        case magneticBridge = "magnetic-bridge"
        case shutterDuo = "shutter-duo"
        case silentMarch = "silent-march"
        case prismLock = "prism-lock"
        case crescendo
    }

    let mechanic: Mechanic
    var id: String { mechanic.rawValue }
    var mode: PuzzleMode { .coop }

    var accentColor: Color {
        switch mechanic {
        case .accord, .orbit, .waltz, .counterSpin, .domino:
            return SwissTheme.cobalt
        case .syncPulse, .passingBaton, .duetEcho, .crescendo, .silentMarch:
            return SwissTheme.vermilion
        case .lightWave, .volumeChorus, .powerHandoff, .shutterDuo, .flipFlop:
            return SwissTheme.ochre
        case .elevator, .magneticBridge, .prismLock:
            return SwissTheme.pine
        }
    }

    var requiredCapabilities: SensorCapability {
        switch mechanic {
        case .syncPulse, .waltz, .counterSpin, .domino, .flipFlop:
            return [.motion]
        case .passingBaton:
            return [.proximity]
        case .duetEcho, .crescendo:
            return [.microphone]
        case .lightWave, .volumeChorus:
            return [.screenAndVolume]
        case .accord, .orbit:
            return [.uwb, .motion]
        case .powerHandoff:
            return [.batteryAndPower]
        case .elevator:
            return [.barometer]
        case .magneticBridge:
            return [.magnetometer]
        case .shutterDuo:
            return [.systemEvents]
        case .silentMarch:
            return [.motion, .microphone]
        case .prismLock:
            return [.motion, .screenAndVolume]
        }
    }

    var holdDuration: TimeInterval {
        switch mechanic {
        case .syncPulse, .passingBaton, .duetEcho, .waltz, .lightWave,
             .orbit, .domino, .volumeChorus, .flipFlop, .powerHandoff,
             .magneticBridge, .shutterDuo, .crescendo:
            return 0.35
        case .counterSpin, .elevator:
            return 0.80
        case .accord, .prismLock:
            return 1.0
        case .silentMarch:
            return 1.6
        }
    }

    var stageCount: Int {
        switch mechanic {
        case .passingBaton:
            return 4
        case .syncPulse, .duetEcho, .waltz, .lightWave, .accord, .orbit,
             .domino, .volumeChorus, .flipFlop, .powerHandoff, .prismLock, .crescendo:
            return 3
        case .counterSpin, .magneticBridge:
            return 2
        case .elevator, .shutterDuo, .silentMarch:
            return 1
        }
    }

    var glyph: String {
        switch mechanic {
        case .syncPulse: return "waveform.badge.plus"
        case .passingBaton: return "arrow.left.arrow.right"
        case .duetEcho: return "mic.and.signal.meter"
        case .waltz: return "figure.walk.motion"
        case .counterSpin: return "gearshape.2"
        case .lightWave: return "rays"
        case .accord: return "arrow.down.left.and.arrow.up.right"
        case .orbit: return "scope"
        case .domino: return "rectangle.portrait.on.rectangle.portrait"
        case .volumeChorus: return "hifispeaker.2"
        case .flipFlop: return "rectangle.2.swap"
        case .powerHandoff: return "bolt.batteryblock"
        case .elevator: return "arrow.up.and.down.square"
        case .magneticBridge: return "point.topleft.down.to.point.bottomright.curvepath"
        case .shutterDuo: return "camera.viewfinder"
        case .silentMarch: return "speaker.slash"
        case .prismLock: return "triangle"
        case .crescendo: return "chart.bar.fill"
        }
    }

    var clue: String {
        switch mechanic {
        case .syncPulse:
            return "Shake both phones at the exact same moment three times in a row."
        case .passingBaton:
            return "Pass a cover back and forth across the top sensors: A, then B, then A, then B."
        case .duetEcho:
            return "A speaks while B stays quiet, then B replies while A is quiet, then sound together."
        case .waltz:
            return "Tilt both phones in unison: both left, both level, then both right."
        case .counterSpin:
            return "Rotate A clockwise and B counter-clockwise in opposite directions, then hold."
        case .lightWave:
            return "Pass brightness from A to B: A bright/B dark, both middle, then A dark/B bright."
        case .accord:
            return "Start far apart (1.8 m+), walk close together (< 0.75 m), then settle around 1.4 m."
        case .orbit:
            return "Keep roughly a meter apart and sweep around your partner from left to center to right."
        case .domino:
            return "Both stand upright. A tips flat first, then B tips flat right after."
        case .volumeChorus:
            return "Both start muted, A swells loud alone, then B joins loud together."
        case .flipFlop:
            return "A face down with B face up, swap positions together, then lay both face up and still."
        case .powerHandoff:
            return "Low Power Mode relay: A only, then both on, then B only."
        case .elevator:
            return "Lift both phones upward together by at least half a meter at the same pace."
        case .magneticBridge:
            return "Bring a magnet to A first, then pass the magnet over to B."
        case .shutterDuo:
            return "Take a screenshot on both phones within a second and a half of each other."
        case .silentMarch:
            return "Keep both phones moving steadily while keeping both microphones completely quiet."
        case .prismLock:
            return "Match a 45° tilt, then match bright screens above 70%, then freeze completely still."
        case .crescendo:
            return "Climb together in three steps: both quiet, both humming mid, then both loud."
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
        case .syncPulse:
            return stepSyncPulse(alpha, beta, dt: dt, state: &state)
        case .passingBaton:
            return stepPassingBaton(alpha, beta, dt: dt, state: &state)
        case .duetEcho:
            return stepDuetEcho(alpha, beta, dt: dt, state: &state)
        case .waltz:
            return stepWaltz(alpha, beta, dt: dt, state: &state)
        case .counterSpin:
            return stepCounterSpin(alpha, beta, dt: dt, state: &state)
        case .lightWave:
            return stepLightWave(alpha, beta, dt: dt, state: &state)
        case .accord:
            return stepAccord(alpha, beta, uwb: uwb, dt: dt, state: &state)
        case .orbit:
            return stepOrbit(alpha, beta, uwb: uwb, dt: dt, state: &state)
        case .domino:
            return stepDomino(alpha, beta, dt: dt, state: &state)
        case .volumeChorus:
            return stepVolumeChorus(alpha, beta, dt: dt, state: &state)
        case .flipFlop:
            return stepFlipFlop(alpha, beta, dt: dt, state: &state)
        case .powerHandoff:
            return stepPowerHandoff(alpha, beta, dt: dt, state: &state)
        case .elevator:
            return stepElevator(alpha, beta, dt: dt, state: &state)
        case .magneticBridge:
            return stepMagneticBridge(alpha, beta, dt: dt, state: &state)
        case .shutterDuo:
            return stepShutterDuo(alpha, beta, dt: dt, state: &state)
        case .silentMarch:
            return stepSilentMarch(alpha, beta, dt: dt, state: &state)
        case .prismLock:
            return stepPrismLock(alpha, beta, dt: dt, state: &state)
        case .crescendo:
            return stepCrescendo(alpha, beta, dt: dt, state: &state)
        }
    }

    // MARK: - Co-Op Mechanics

    private func stepSyncPulse(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 3 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        let aHit = a.userAccelerationMagnitude >= 0.85
        let bHit = b.userAccelerationMagnitude >= 0.85
        let cooldown = state.stageElapsed < 0.25 && state.stage > 0
        state.stageElapsed += dt

        if !cooldown {
            if aHit {
                state.flagA = true
                state.markerA = state.totalElapsed
            }
            if bHit {
                state.flagB = true
                state.markerB = state.totalElapsed
            }
            if state.flagA && state.flagB {
                if abs(state.markerA - state.markerB) <= 0.45 {
                    state.stage += 1
                    state.counter = state.stage
                    state.stageElapsed = 0
                }
                state.flagA = false
                state.flagB = false
            } else if state.flagA && (state.totalElapsed - state.markerA > 0.50) {
                state.flagA = false
            } else if state.flagB && (state.totalElapsed - state.markerB > 0.50) {
                state.flagB = false
            }
        }
        let sub = (clamp01(a.userAccelerationMagnitude / 0.85) + clamp01(b.userAccelerationMagnitude / 0.85)) * 0.5
        state.phase = sub
        let solved = state.stage >= 3
        return PuzzleEvaluation(isConditionMet: solved, closeness: stageCloseness(stage: state.stage, total: 3, sub: sub))
    }

    private func stepPassingBaton(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 4 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        if state.stage > 0 {
            state.stageElapsed += dt
            if state.stageElapsed > 2.2 {
                state.stage = 0
                state.counter = 0
                state.stageElapsed = 0
            }
        }
        let wantA = state.stage.isMultiple(of: 2)
        state.flagA = a.isProximityCovered
        state.flagB = b.isProximityCovered
        let matched = wantA ? (a.isProximityCovered && !b.isProximityCovered) : (b.isProximityCovered && !a.isProximityCovered)
        if matched {
            state.stage += 1
            state.counter = state.stage
            state.stageElapsed = 0
        }
        state.phase = wantA ? (a.isProximityCovered ? 1 : 0) : (b.isProximityCovered ? 1 : 0)
        let solved = state.stage >= 4
        return PuzzleEvaluation(isConditionMet: solved, closeness: stageCloseness(stage: state.stage, total: 4, sub: state.phase))
    }

    private func stepDuetEcho(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 3 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        let aLoud = a.micDecibels >= -20.0
        let bLoud = b.micDecibels >= -20.0
        let aQuiet = a.micDecibels <= -35.0
        let bQuiet = b.micDecibels <= -35.0
        let aNorm = clamp01((Double(a.micDecibels) + 55.0) / 35.0)
        let bNorm = clamp01((Double(b.micDecibels) + 55.0) / 35.0)
        state.flagA = aLoud
        state.flagB = bLoud

        if state.stage > 0 {
            state.stageElapsed += dt
            if state.stageElapsed > 2.8 {
                state.stage = 0
                state.stageElapsed = 0
            }
        }
        switch state.stage {
        case 0:
            state.phase = aNorm
            if aLoud && bQuiet {
                state.stage = 1
                state.stageElapsed = 0
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 3, sub: aNorm))
        case 1:
            state.phase = bNorm
            if bLoud && aQuiet {
                state.stage = 2
                state.stageElapsed = 0
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 1, total: 3, sub: bNorm))
        default:
            let sub = (aNorm + bNorm) * 0.5
            state.phase = sub
            if aLoud && bLoud {
                state.stage = 3
                return PuzzleEvaluation(isConditionMet: true, closeness: 1)
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 2, total: 3, sub: sub))
        }
    }

    private func stepWaltz(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 3 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        let syncGap = abs(a.roll - b.roll)
        let inSync = syncGap <= 0.25
        let avgRoll = (a.roll + b.roll) * 0.5
        let syncScore = clamp01(1.0 - max(0, syncGap - 0.25) / 0.8)

        switch state.stage {
        case 0:
            let sub = clamp01(-avgRoll / 0.60) * syncScore
            state.phase = sub
            if inSync && a.roll <= -0.60 && b.roll <= -0.60 { state.stage = 1 }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 3, sub: sub))
        case 1:
            let sub = clamp01(1.0 - abs(avgRoll) / 0.60) * syncScore
            state.phase = sub
            if inSync && abs(a.roll) <= 0.20 && abs(b.roll) <= 0.20 { state.stage = 2 }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 1, total: 3, sub: sub))
        default:
            let sub = clamp01(avgRoll / 0.60) * syncScore
            state.phase = sub
            if inSync && a.roll >= 0.60 && b.roll >= 0.60 {
                state.stage = 3
                return PuzzleEvaluation(isConditionMet: true, closeness: 1)
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 2, total: 3, sub: sub))
        }
    }

    private func stepCounterSpin(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if !state.flagA {
            state.markerA = a.yaw
            state.markerB = b.yaw
            state.flagA = true
        }
        let deltaA = shortestAngleDelta(a.yaw, state.markerA)
        let deltaB = shortestAngleDelta(b.yaw, state.markerB)
        // A rotates positive (or negative) >= 1.2 rad while B rotates opposite >= 1.2 rad
        let opposite = (deltaA >= 1.2 && deltaB <= -1.2) || (deltaA <= -1.2 && deltaB >= 1.2)
        let scoreA = clamp01(abs(deltaA) / 1.2)
        let scoreB = clamp01(abs(deltaB) / 1.2)
        let opposingBonus: Double = (deltaA * deltaB < 0) ? 1.0 : 0.35
        let sub = ((scoreA + scoreB) * 0.5) * opposingBonus
        state.phase = sub

        if state.stage == 0 {
            if opposite { state.stage = 1 }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 2, sub: sub))
        } else {
            return PuzzleEvaluation(isConditionMet: opposite, closeness: stageCloseness(stage: 1, total: 2, sub: sub))
        }
    }

    private func stepLightWave(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 3 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        let ba = Double(a.screenBrightness)
        let bb = Double(b.screenBrightness)
        switch state.stage {
        case 0:
            let sub = (clamp01(ba / 0.80) + clamp01(1.0 - max(0, bb - 0.20) / 0.80)) * 0.5
            state.phase = sub
            if ba >= 0.80 && bb <= 0.20 { state.stage = 1 }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 3, sub: sub))
        case 1:
            let sub = (clamp01(1.0 - max(0, abs(ba - 0.50) - 0.10) / 0.40) + clamp01(1.0 - max(0, abs(bb - 0.50) - 0.10) / 0.40)) * 0.5
            state.phase = sub
            if abs(ba - 0.50) <= 0.10 && abs(bb - 0.50) <= 0.10 { state.stage = 2 }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 1, total: 3, sub: sub))
        default:
            let sub = (clamp01(1.0 - max(0, ba - 0.20) / 0.80) + clamp01(bb / 0.80)) * 0.5
            state.phase = sub
            if ba <= 0.20 && bb >= 0.80 {
                state.stage = 3
                return PuzzleEvaluation(isConditionMet: true, closeness: 1)
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 2, total: 3, sub: sub))
        }
    }

    private func stepAccord(_ a: TelemetryPacket, _ b: TelemetryPacket, uwb: UWBState, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if uwb.isOccluded {
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: state.stage, total: 3, sub: state.phase), isOccluded: true)
        }
        guard let dist = uwb.distanceMeters else {
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: state.stage, total: 3, sub: 0))
        }
        let d = Double(dist)
        switch state.stage {
        case 0:
            let sub = clamp01(d / 1.80)
            state.phase = sub
            if d >= 1.80 { state.stage = 1 }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 3, sub: sub))
        case 1:
            let sub = clamp01((1.80 - d) / 1.05)
            state.phase = sub
            if d <= 0.75 { state.stage = 2 }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 1, total: 3, sub: sub))
        default:
            let gap = abs(d - 1.40)
            let sub = clamp01(1.0 - max(0, gap - 0.20) / 0.80)
            state.phase = sub
            let met = gap <= 0.20
            return PuzzleEvaluation(isConditionMet: met, closeness: stageCloseness(stage: 2, total: 3, sub: sub))
        }
    }

    private func stepOrbit(_ a: TelemetryPacket, _ b: TelemetryPacket, uwb: UWBState, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 3 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        if uwb.isOccluded || (uwb.distanceMeters != nil && uwb.direction == nil) {
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: state.stage, total: 3, sub: state.phase), isOccluded: true)
        }
        guard let dist = uwb.distanceMeters, let dir = uwb.direction else {
            return PuzzleEvaluation(isConditionMet: false, closeness: 0)
        }
        let inRange = dist >= 0.80 && dist <= 1.80
        let x = Double(dir.x)
        state.phase = clamp01((x + 0.5) / 1.0)
        guard inRange else {
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: state.stage, total: 3, sub: 0.2))
        }
        switch state.stage {
        case 0:
            if x <= -0.35 { state.stage = 1 }
        case 1:
            if abs(x) <= 0.15 { state.stage = 2 }
        default:
            if x >= 0.35 { state.stage = 3 }
        }
        let solved = state.stage >= 3
        return PuzzleEvaluation(isConditionMet: solved, closeness: stageCloseness(stage: state.stage, total: 3, sub: 0.5))
    }

    private func stepDomino(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 3 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        let aUp = a.pitch >= 1.15
        let bUp = b.pitch >= 1.15
        let aFlat = abs(a.pitch) <= 0.25
        let bFlat = abs(b.pitch) <= 0.25

        switch state.stage {
        case 0:
            let sub = (clamp01(a.pitch / 1.15) + clamp01(b.pitch / 1.15)) * 0.5
            state.phase = sub
            if aUp && bUp { state.stage = 1 }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 3, sub: sub))
        case 1:
            let sub = clamp01(1.0 - max(0, abs(a.pitch) - 0.25) / 1.0)
            state.phase = sub
            if aFlat && bUp {
                state.stage = 2
                state.stageElapsed = 0
            } else if bFlat && !aFlat {
                state.stage = 0
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 1, total: 3, sub: sub))
        default:
            state.stageElapsed += dt
            if state.stageElapsed > 1.8 {
                state.stage = 0
                state.stageElapsed = 0
                return PuzzleEvaluation(isConditionMet: false, closeness: 0)
            }
            let sub = clamp01(1.0 - max(0, abs(b.pitch) - 0.25) / 1.0)
            state.phase = sub
            if aFlat && bFlat {
                state.stage = 3
                return PuzzleEvaluation(isConditionMet: true, closeness: 1)
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 2, total: 3, sub: sub))
        }
    }

    private func stepVolumeChorus(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 3 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        let va = Double(a.outputVolume)
        let vb = Double(b.outputVolume)
        switch state.stage {
        case 0:
            let sub = (clamp01(1.0 - max(0, va - 0.10) / 0.90) + clamp01(1.0 - max(0, vb - 0.10) / 0.90)) * 0.5
            state.phase = sub
            if va <= 0.10 && vb <= 0.10 { state.stage = 1 }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 3, sub: sub))
        case 1:
            let sub = (clamp01(va / 0.80) + clamp01(1.0 - max(0, vb - 0.20) / 0.80)) * 0.5
            state.phase = sub
            if va >= 0.80 && vb <= 0.20 { state.stage = 2 }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 1, total: 3, sub: sub))
        default:
            let sub = (clamp01(va / 0.80) + clamp01(vb / 0.80)) * 0.5
            state.phase = sub
            if va >= 0.80 && vb >= 0.80 {
                state.stage = 3
                return PuzzleEvaluation(isConditionMet: true, closeness: 1)
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 2, total: 3, sub: sub))
        }
    }

    private func stepFlipFlop(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 3 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        let aDown = a.isFaceDown
        let bDown = b.isFaceDown
        let aUp = a.gravityZ <= -0.75
        let bUp = b.gravityZ <= -0.75
        state.flagA = aDown
        state.flagB = bDown

        switch state.stage {
        case 0:
            let sub = (aDown ? 0.5 : 0) + (bUp ? 0.5 : 0)
            state.phase = sub
            if aDown && bUp {
                state.stage = 1
                state.stageElapsed = 0
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 3, sub: sub))
        case 1:
            state.stageElapsed += dt
            if state.stageElapsed > 3.0 {
                state.stage = 0
                state.stageElapsed = 0
                return PuzzleEvaluation(isConditionMet: false, closeness: 0)
            }
            let sub = (aUp ? 0.5 : 0) + (bDown ? 0.5 : 0)
            state.phase = sub
            if aUp && bDown {
                state.stage = 2
                state.stageElapsed = 0
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 1, total: 3, sub: sub))
        default:
            let still = a.userAccelerationMagnitude <= 0.08 && b.userAccelerationMagnitude <= 0.08
            let sub = (aUp ? 0.4 : 0) + (bUp ? 0.4 : 0) + (still ? 0.2 : 0)
            state.phase = sub
            if aUp && bUp && still {
                state.stage = 3
                return PuzzleEvaluation(isConditionMet: true, closeness: 1)
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 2, total: 3, sub: sub))
        }
    }

    private func stepPowerHandoff(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 3 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        state.flagA = a.isLowPowerMode
        state.flagB = b.isLowPowerMode
        switch state.stage {
        case 0:
            let sub = (a.isLowPowerMode ? 0.5 : 0) + (!b.isLowPowerMode ? 0.5 : 0)
            state.phase = sub
            if a.isLowPowerMode && !b.isLowPowerMode { state.stage = 1 }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 3, sub: sub))
        case 1:
            let sub = (a.isLowPowerMode ? 0.5 : 0) + (b.isLowPowerMode ? 0.5 : 0)
            state.phase = sub
            if a.isLowPowerMode && b.isLowPowerMode { state.stage = 2 }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 1, total: 3, sub: sub))
        default:
            let sub = (!a.isLowPowerMode ? 0.5 : 0) + (b.isLowPowerMode ? 0.5 : 0)
            state.phase = sub
            if !a.isLowPowerMode && b.isLowPowerMode {
                state.stage = 3
                return PuzzleEvaluation(isConditionMet: true, closeness: 1)
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 2, total: 3, sub: sub))
        }
    }

    private func stepElevator(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if !state.flagA {
            state.markerA = a.relativeAltitudeMeters
            state.markerB = b.relativeAltitudeMeters
            state.flagA = true
        }
        let climbA = a.relativeAltitudeMeters - state.markerA
        let climbB = b.relativeAltitudeMeters - state.markerB
        let syncGap = abs(climbA - climbB)
        let scoreA = clamp01(climbA / 0.55)
        let scoreB = clamp01(climbB / 0.55)
        let syncScore = clamp01(1.0 - max(0, syncGap - 0.35) / 0.5)
        let closeness = ((scoreA + scoreB) * 0.5) * syncScore
        state.phase = closeness
        let met = climbA >= 0.55 && climbB >= 0.55 && syncGap <= 0.35
        return PuzzleEvaluation(isConditionMet: met, closeness: closeness)
    }

    private func stepMagneticBridge(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 2 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        let aStrong = a.magneticFieldMicroTesla >= 110.0
        let bStrong = b.magneticFieldMicroTesla >= 110.0
        let aCalm = a.magneticFieldMicroTesla <= 75.0
        let bCalm = b.magneticFieldMicroTesla <= 75.0
        state.flagA = aStrong
        state.flagB = bStrong

        if state.stage == 0 {
            let sub = clamp01((a.magneticFieldMicroTesla - 50.0) / 60.0)
            state.phase = sub
            if aStrong && bCalm { state.stage = 1 }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 2, sub: sub))
        } else {
            let sub = clamp01((b.magneticFieldMicroTesla - 50.0) / 60.0)
            state.phase = sub
            if bStrong && aCalm {
                state.stage = 2
                return PuzzleEvaluation(isConditionMet: true, closeness: 1)
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 1, total: 2, sub: sub))
        }
    }

    private func stepShutterDuo(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 1 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        if a.didTakeScreenshot {
            state.flagA = true
            state.markerA = state.totalElapsed
        }
        if b.didTakeScreenshot {
            state.flagB = true
            state.markerB = state.totalElapsed
        }
        if state.flagA && state.flagB {
            if abs(state.markerA - state.markerB) <= 1.5 {
                state.stage = 1
                state.phase = 1
                return PuzzleEvaluation(isConditionMet: true, closeness: 1)
            }
        }
        if state.flagA && (state.totalElapsed - state.markerA > 1.6) { state.flagA = false }
        if state.flagB && (state.totalElapsed - state.markerB > 1.6) { state.flagB = false }
        let closeness = (state.flagA ? 0.5 : 0) + (state.flagB ? 0.5 : 0)
        state.phase = closeness
        return PuzzleEvaluation(isConditionMet: false, closeness: closeness)
    }

    private func stepSilentMarch(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        let aMoving = a.userAccelerationMagnitude >= 0.25
        let bMoving = b.userAccelerationMagnitude >= 0.25
        let aQuiet = a.micDecibels <= -32.0
        let bQuiet = b.micDecibels <= -32.0
        state.flagA = aMoving && aQuiet
        state.flagB = bMoving && bQuiet

        let moveScore = (clamp01(a.userAccelerationMagnitude / 0.25) + clamp01(b.userAccelerationMagnitude / 0.25)) * 0.5
        let quietScore = (aQuiet && bQuiet) ? 1.0 : 0.25
        let closeness = moveScore * quietScore
        state.phase = closeness
        return PuzzleEvaluation(isConditionMet: aMoving && bMoving && aQuiet && bQuiet, closeness: closeness)
    }

    private func stepPrismLock(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        let angleOK = (0.65...0.95).contains(a.pitch) && (0.65...0.95).contains(b.pitch) && abs(a.pitch - b.pitch) <= 0.14
        let lightOK = a.screenBrightness >= 0.70 && b.screenBrightness >= 0.70 && abs(a.screenBrightness - b.screenBrightness) <= 0.08
        let stillOK = a.userAccelerationMagnitude <= 0.07 && b.userAccelerationMagnitude <= 0.07

        switch state.stage {
        case 0:
            let sub = (clamp01(1.0 - abs(a.pitch - 0.80) / 0.80) + clamp01(1.0 - abs(b.pitch - 0.80) / 0.80)) * 0.5
            state.phase = sub
            if angleOK { state.stage = 1 }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 3, sub: sub))
        case 1:
            if !angleOK {
                state.stage = 0
                return PuzzleEvaluation(isConditionMet: false, closeness: 0.2)
            }
            let sub = (clamp01(Double(a.screenBrightness) / 0.70) + clamp01(Double(b.screenBrightness) / 0.70)) * 0.5
            state.phase = sub
            if lightOK { state.stage = 2 }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 1, total: 3, sub: sub))
        default:
            if !angleOK || !lightOK {
                state.stage = angleOK ? 1 : 0
                return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: state.stage, total: 3, sub: 0.3))
            }
            let sub = stillOK ? 1.0 : 0.4
            state.phase = sub
            return PuzzleEvaluation(isConditionMet: stillOK, closeness: stageCloseness(stage: 2, total: 3, sub: sub))
        }
    }

    private func stepCrescendo(_ a: TelemetryPacket, _ b: TelemetryPacket, dt: TimeInterval, state: inout PuzzleSessionState) -> PuzzleEvaluation {
        if state.stage >= 3 {
            state.phase = 1
            return PuzzleEvaluation(isConditionMet: true, closeness: 1)
        }
        let aDB = a.micDecibels
        let bDB = b.micDecibels
        switch state.stage {
        case 0:
            if aDB <= -40.0 && bDB <= -40.0 {
                state.stageElapsed += dt
                state.phase = clamp01(state.stageElapsed / 0.40)
                if state.stageElapsed >= 0.40 {
                    state.stage = 1
                    state.stageElapsed = 0
                }
            } else {
                state.stageElapsed = 0
                state.phase = 0
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 0, total: 3, sub: state.phase))
        case 1:
            let mid = (-34.0 ... -18.0).contains(aDB) && (-34.0 ... -18.0).contains(bDB)
            if mid {
                state.stageElapsed += dt
                state.phase = clamp01(state.stageElapsed / 0.45)
                if state.stageElapsed >= 0.45 {
                    state.stage = 2
                    state.stageElapsed = 0
                }
            } else {
                state.stageElapsed = max(0, state.stageElapsed - dt)
                state.phase = clamp01(state.stageElapsed / 0.45)
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 1, total: 3, sub: state.phase))
        default:
            let loud = aDB >= -15.0 && bDB >= -15.0
            let sub = (clamp01((Double(aDB) + 35.0) / 20.0) + clamp01((Double(bDB) + 35.0) / 20.0)) * 0.5
            state.phase = sub
            if loud {
                state.stageElapsed += dt
                if state.stageElapsed >= 0.40 {
                    state.stage = 3
                    return PuzzleEvaluation(isConditionMet: true, closeness: 1)
                }
            }
            return PuzzleEvaluation(isConditionMet: false, closeness: stageCloseness(stage: 2, total: 3, sub: sub))
        }
    }

    static let all: [KineticCoopPuzzle] = Mechanic.allCases.map(KineticCoopPuzzle.init)
}
