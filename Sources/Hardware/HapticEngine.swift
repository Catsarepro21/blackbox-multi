import CoreHaptics
import Foundation

@MainActor
final class HapticEngine {
    private let supportsHaptics: Bool
    private var enabled: Bool { supportsHaptics && (UserDefaults.standard.object(forKey: "orbit.haptics") as? Bool) != false }
    private var engine: CHHapticEngine?
    private var continuousPlayer: CHHapticAdvancedPatternPlayer?
    private var isContinuousPlaying = false
    private var isEngineRunning = false

    init() {
        self.supportsHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics
    }

    func prepare() {
        guard enabled else { return }

        if engine == nil {
            do {
                let createdEngine = try CHHapticEngine()
                createdEngine.isAutoShutdownEnabled = true

                createdEngine.resetHandler = { [weak self] in
                    Task { @MainActor [weak self] in
                        self?.handleEngineReset()
                    }
                }

                createdEngine.stoppedHandler = { [weak self] _ in
                    Task { @MainActor [weak self] in
                        self?.isEngineRunning = false
                        self?.isContinuousPlaying = false
                        self?.continuousPlayer = nil
                    }
                }

                engine = createdEngine
            } catch {
                return
            }
        }

        if !isEngineRunning, let engine {
            do {
                try engine.start()
                isEngineRunning = true
            } catch {
                isEngineRunning = false
            }
        }
    }

    func updateProgress(_ progress: Double) {
        guard enabled else { return }

        let clamped = min(max(progress, 0.0), 1.0)
        guard clamped > 0.01 else {
            stopContinuous()
            return
        }

        prepare()
        guard let engine else { return }

        let intensity = Float(0.18 + 0.72 * clamped)
        let sharpness = Float(0.15 + 0.75 * clamped)

        if !isContinuousPlaying || continuousPlayer == nil {
            do {
                let event = CHHapticEvent(
                    eventType: .hapticContinuous,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
                    ],
                    relativeTime: 0,
                    duration: 30.0
                )
                let pattern = try CHHapticPattern(events: [event], parameters: [])
                let player = try engine.makeAdvancedPlayer(with: pattern)
                player.loopEnabled = true
                try player.start(atTime: CHHapticTimeImmediate)
                continuousPlayer = player
                isContinuousPlaying = true
            } catch {
                isContinuousPlaying = false
                continuousPlayer = nil
            }
        } else {
            let intensityParam = CHHapticDynamicParameter(
                parameterID: .hapticIntensityControl,
                value: intensity,
                relativeTime: 0
            )
            let sharpnessParam = CHHapticDynamicParameter(
                parameterID: .hapticSharpnessControl,
                value: sharpness,
                relativeTime: 0
            )
            try? continuousPlayer?.sendParameters(
                [intensityParam, sharpnessParam],
                atTime: CHHapticTimeImmediate
            )
        }
    }

    func playStageTick() {
        guard enabled else { return }
        prepare()
        guard let engine else { return }

        let tick = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.72),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.85)
            ],
            relativeTime: 0.0
        )

        do {
            let pattern = try CHHapticPattern(events: [tick], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // Ignore transient CoreHaptics playback errors on hardware transitions.
        }
    }

    func playLockedThud() {
        guard enabled else { return }
        prepare()
        guard let engine else { return }

        let thud = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.45),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.15)
            ],
            relativeTime: 0.0
        )

        do {
            let pattern = try CHHapticPattern(events: [thud], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // Ignore transient CoreHaptics playback errors on hardware transitions.
        }
    }

    func playOcclusionTremor() {
        guard enabled else { return }
        prepare()
        guard let engine else { return }

        let pulse1 = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.55),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.20)
            ],
            relativeTime: 0.0
        )

        let pulse2 = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.45),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.18)
            ],
            relativeTime: 0.12
        )

        do {
            let pattern = try CHHapticPattern(events: [pulse1, pulse2], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // Ignore transient CoreHaptics playback errors on hardware transitions.
        }
    }

    func playSolveSnap() {
        stopContinuous()

        guard enabled else { return }
        prepare()
        guard let engine else { return }

        let snap = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.95)
            ],
            relativeTime: 0.0
        )

        let decay = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.55),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.40)
            ],
            relativeTime: 0.04,
            duration: 0.22
        )

        let decayCurve = CHHapticParameterCurve(
            parameterID: .hapticIntensityControl,
            controlPoints: [
                CHHapticParameterCurve.ControlPoint(relativeTime: 0.04, value: 1.0),
                CHHapticParameterCurve.ControlPoint(relativeTime: 0.26, value: 0.0)
            ],
            relativeTime: 0.0
        )

        do {
            let pattern = try CHHapticPattern(events: [snap, decay], parameterCurves: [decayCurve])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // Ignore transient CoreHaptics playback errors on hardware transitions.
        }
    }

    func stopContinuous() {
        if isContinuousPlaying {
            try? continuousPlayer?.stop(atTime: CHHapticTimeImmediate)
            isContinuousPlaying = false
        }
        continuousPlayer = nil
    }

    // MARK: - Private Helpers

    private func handleEngineReset() {
        isEngineRunning = false
        isContinuousPlaying = false
        continuousPlayer = nil
        if let engine {
            do {
                try engine.start()
                isEngineRunning = true
            } catch {
                isEngineRunning = false
            }
        }
    }
}
