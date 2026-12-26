import CoreHaptics
import Foundation

@MainActor
final class HapticEngine {
    private let supportsHaptics: Bool
    private var enabled: Bool { supportsHaptics && (UserDefaults.standard.object(forKey: "orbit.haptics") as? Bool) != false }
    private var engine: CHHapticEngine?
    private var continuousPlayer: CHHapticAdvancedPatternPlayer?
    private var coverPlayer: CHHapticPatternPlayer?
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
        guard enabled else { stopContinuous(); return }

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

    func stopCover() {
        try? coverPlayer?.stop(atTime: CHHapticTimeImmediate)
        coverPlayer = nil
    }

    func playCover(_ cue: CoverCue) {
        guard enabled else { return }
        stopContinuous()
        stopCover()
        prepare()
        guard let engine, isEngineRunning else { return }

        func pulse(_ intensity: Float, _ sharpness: Float, at time: Double = 0,
                   duration: Double = 0) -> CHHapticEvent {
            let parameters = [
                CHHapticEventParameter(parameterID:.hapticIntensity,value:intensity),
                CHHapticEventParameter(parameterID:.hapticSharpness,value:sharpness)
            ]
            if duration > 0 {
                return CHHapticEvent(eventType:.hapticContinuous,parameters:parameters,
                                     relativeTime:time,duration:duration)
            }
            return CHHapticEvent(eventType:.hapticTransient,parameters:parameters,relativeTime:time)
        }
        let events: [CHHapticEvent]
        switch cue {
        case .detected: events = [pulse(0.64,0.20)]
        case .release: events = [pulse(0.91,0.73), pulse(1,0.94,at:0.082)]
        case .accepted: events = [pulse(0.90,1)]
        case .retry: events = [pulse(0.65,0.08,duration:0.16)]
        }
        do {
            let pattern = try CHHapticPattern(events:events,parameters:[])
            coverPlayer = try engine.makePlayer(with:pattern)
            try coverPlayer?.start(atTime:CHHapticTimeImmediate)
        } catch {
            coverPlayer = nil
            isEngineRunning = false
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
        stopCover()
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

    func playStarSelect() {
        guard enabled else { return }
        prepare()
        guard let engine else { return }

        let tap = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.42),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.72)
            ],
            relativeTime: 0.0
        )
        do {
            let pattern = try CHHapticPattern(events: [tap], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // Ignore transient CoreHaptics playback errors on hardware transitions.
        }
    }

    /// Precision safe-dial detent as closeness crosses 50% (1), 75% (2), and 90% (3).
    func playWarmthDetent(level: Int) {
        guard enabled else { return }
        prepare()
        guard let engine else { return }

        let clamped = max(1, min(3, level))
        let intensity: Float = [0.26, 0.42, 0.58][clamped - 1]
        let sharpness: Float = [0.36, 0.58, 0.78][clamped - 1]
        let tick = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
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

    /// Celebratory 3-pulse ascending burst when completing a 3-star constellation crown.
    func playCrownBurst() {
        stopCover()
        stopContinuous()

        guard enabled else { return }
        prepare()
        guard let engine else { return }

        let pulses: [(Double, Float, Float)] = [
            (0.00, 0.72, 0.65),
            (0.09, 0.88, 0.82),
            (0.18, 1.00, 0.96)
        ]
        let events = pulses.map { time, intensity, sharpness in
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
                ],
                relativeTime: time
            )
        }
        do {
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // Ignore transient CoreHaptics playback errors on hardware transitions.
        }
    }

    /// Playful double-tap recoil haptic when tapping a sensor-only puzzle canvas.
    func playTapRecoil() {
        guard enabled else { return }
        prepare()
        guard let engine else { return }
        let pulses: [(Double, Float, Float)] = [
            (0.00, 0.42, 0.35),
            (0.062, 0.30, 0.28)
        ]
        let events = pulses.map { time, intensity, sharpness in
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
                ],
                relativeTime: time
            )
        }
        do {
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {}
    }

    /// Crisp ascending lock-in tick when a partial light ignites on a multi-light puzzle.
    func playLightLock(index: Int) {
        guard enabled else { return }
        prepare()
        guard let engine else { return }
        let step = min(3, max(0, index))
        let intensity: Float = 0.62 + Float(step) * 0.11
        let sharpness: Float = 0.55 + Float(step) * 0.12
        let events = [
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
                ],
                relativeTime: 0
            ),
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: min(1.0, intensity + 0.15)),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: min(1.0, sharpness + 0.15))
                ],
                relativeTime: 0.055
            )
        ]
        do {
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {}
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
        coverPlayer = nil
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
