import Foundation

extension FieldPuzzle {
    static func reserveBand(_ level: Float) -> ClosedRange<Double> {
        let charge = max(0, min(1, Double(level)))
        return max(0, charge - 0.075)...min(1, charge + 0.075)
    }

    /// Stage changes are latched. Only the host advances a shared sequence.
    func sequence(_ a: TelemetryPacket, _ b: TelemetryPacket, _ dt: Double,
                  _ s: inout PuzzleSessionState) -> PuzzleEvaluation? {
        func score(_ ok: Bool, _ value: Double) -> PuzzleEvaluation {
            PuzzleEvaluation(isConditionMet: ok, closeness: value)
        }
        func advance(_ aligned: Bool, _ distance: Double, dwell: Double = 0.24) -> PuzzleEvaluation {
            if s.stage == stageCount - 1 { return score(aligned, 1 - distance) }
            s.stageElapsed = aligned ? s.stageElapsed + min(0.15, max(0, dt)) : 0
            if s.stageElapsed >= dwell {
                s.stage += 1
                s.stageElapsed = 0
            }
            return score(false, 1 - distance)
        }
        switch id {
        case "sundial":
            let ready = a.gravityZ <= -0.87 && a.screenBrightness >= 0.55
            if ready && s.flagA {
                let delta = a.yaw - s.markerA
                let turn = atan2(sin(delta), cos(delta))
                if abs(turn) < 0.9 {
                    s.markerB += turn
                    s.phase = min(1, abs(s.markerB) / (.pi / 2))
                }
            }
            s.markerA = a.yaw
            s.flagA = ready
            if s.phase >= 1 { s.flagB = true }
            if s.flagB { s.phase = 1 }
            return score(s.flagB, ready ? s.phase : 0)
        case "anchor":
            if s.stage == 0 {
                return advance(a.isCharging, a.isCharging ? 0 : 1, dwell: 0.6)
            }
            if s.stage == 1 {
                return advance(!a.isCharging, a.isCharging ? 1 : 0, dwell: 0.12)
            }
            return score(a.gravityZ < -0.91 && a.userAccelerationMagnitude < 0.075,
                         -a.gravityZ - a.userAccelerationMagnitude)
        case "mirror":
            let sign: Double = s.stage == 1 ? -1 : 1
            let x = a.roll * sign, y = -b.roll * sign
            let error = max(abs(x - 0.6), abs(y - 0.6))
            return advance(error <= 0.25, error, dwell: 0.13)
        case "bookends":
            if s.stage == 0 {
                let error = max(abs(a.pitch - 0.78), abs(b.pitch - 0.78))
                return advance(error <= 0.19, error)
            }
            return score(a.gravityZ > 0.75 && b.gravityZ > 0.75, min(a.gravityZ, b.gravityZ))
        case "twins":
            // Either player can choose the first brightness. The second match must
            // cross to the other side of the dial, away from the first pair.
            let x = Double(a.screenBrightness), y = Double(b.screenBrightness)
            let gap = abs(x - y)
            let matched = gap <= 0.065
            if s.stage == 0 {
                let step = advance(matched, gap * 2, dwell: 0.45)
                if s.stage == 1 { s.markerA = (x + y) / 2 }
                return step
            }
            let movement = s.markerA > 0.5 ? s.markerA - max(x,y) : min(x,y) - s.markerA
            return score(matched && movement >= 0.32, min(1 - gap * 2, movement / 0.32))
        case "right-angle":
            let flat = s.stage == 0 ? a : b
            let vertical = s.stage == 0 ? b : a
            let error = max(1 + flat.gravityZ, abs(1.5 - vertical.pitch))
            return advance(flat.gravityZ < -0.94 && vertical.pitch >= 1.29, error)
        default: return nil
        }
    }
}
