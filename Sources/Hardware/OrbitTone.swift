import AVFoundation

@MainActor
final class OrbitTone {
    enum Cue: Equatable, Sendable {
        case stage(Int)
        case solve(streak: Int, crown: Bool)
        case nudge
        case tap
        case tapRecoil
        case lightLock(index: Int)
        case puzzleEnter
        case puzzleExit
        case constellationCrown
    }

    private var player: AVAudioPlayer?
    private var cleanup: Task<Void, Never>?

    func stop() {
        cleanup?.cancel()
        cleanup = nil
        guard let player else { return }
        player.stop()
        self.player = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    func play(stage: Int) {
        play(data: Self.wave(stage: stage), durationMs: 520)
    }

    func play(cue: Cue) {
        let durationMs: Int
        switch cue {
        case .stage: durationMs = 460
        case .solve(_, let crown): durationMs = crown ? 960 : 720
        case .nudge: durationMs = 280
        case .tap: durationMs = 150
        case .tapRecoil: durationMs = 220
        case .lightLock: durationMs = 520
        case .puzzleEnter: durationMs = 460
        case .puzzleExit: durationMs = 340
        case .constellationCrown: durationMs = 1200
        }
        play(data: Self.wave(cue: cue), durationMs: durationMs)
    }

    private func play(data: Data, durationMs: Int) {
        stop()
        let session = AVAudioSession.sharedInstance()
        guard !session.isOtherAudioPlaying else { return }
        do {
            let sound = try AVAudioPlayer(data: data)
            try session.setCategory(.ambient)
            try session.setActive(true)
            player = sound
            guard sound.play() else { stop(); return }
            cleanup = Task { [weak self] in
                do { try await Task.sleep(for: .milliseconds(durationMs)) } catch { return }
                self?.stop()
            }
        } catch { stop() }
    }

    /// Preserved 0.4s stage chime (44 + 8820 * 2 bytes) for compatibility.
    static func wave(stage: Int) -> Data {
        let rate = 22050
        let count = rate * 2 / 5
        var bytes = pcmHeader(rate: rate, sampleCount: count)
        let frequency = [330.0, 392, 440, 494][max(0, stage) % 4]
        for i in 0..<count {
            let t = Double(i) / Double(rate)
            let phase = 2 * Double.pi * frequency * t
            let envelope = min(1, t * 100) * exp(-10 * t) * min(1, (0.4 - t) * 50)
            appendWord(Int(2700 * envelope * (sin(phase) + 0.45 * sin(1.5 * phase))), to: &bytes)
        }
        return bytes
    }

    /// Unified Key-of-C harmonic palette inspired by Blackbox's spectral audio cues:
    /// C-major pentatonic chimes, musical-5th solve bloom, and 3-note crown arpeggio.
    static func wave(cue: Cue) -> Data {
        let rate = 22050
        let pentatonic = [523.25, 587.33, 659.25, 783.99, 880.00, 1046.50]

        let duration: Double
        switch cue {
        case .stage: duration = 0.36
        case .solve(_, let crown): duration = crown ? 0.85 : 0.62
        case .nudge: duration = 0.22
        case .tap: duration = 0.10
        case .tapRecoil: duration = 0.16
        case .lightLock: duration = 0.44
        case .puzzleEnter: duration = 0.38
        case .puzzleExit: duration = 0.28
        case .constellationCrown: duration = 1.05
        }

        let count = Int(Double(rate) * duration)
        var bytes = pcmHeader(rate: rate, sampleCount: count)

        for i in 0..<count {
            let t = Double(i) / Double(rate)
            let tailFade = min(1.0, max(0.0, (duration - t) * 35.0))
            let sample: Double

            switch cue {
            case .stage(let step):
                let root = pentatonic[max(0, step) % pentatonic.count]
                let env = min(1.0, t * 120.0) * exp(-9.5 * t) * tailFade
                let p = 2.0 * Double.pi * root * t
                sample = 2400.0 * env * (sin(p) + 0.35 * sin(1.5 * p) + 0.15 * sin(2.0 * p))

            case .solve(let streak, let crown):
                let base = pentatonic[max(0, streak) % 4]
                let fifth = base * 1.5
                let octave = base * 2.0
                let env1 = min(1.0, t * 80.0) * exp(-4.8 * t) * tailFade
                let t2 = max(0.0, t - 0.065)
                let env2 = t >= 0.065 ? min(1.0, t2 * 70.0) * exp(-4.2 * t2) * tailFade : 0.0
                var mix = 2100.0 * env1 * (sin(2.0 * Double.pi * base * t) + 0.25 * sin(2.0 * Double.pi * octave * t))
                mix += 1850.0 * env2 * sin(2.0 * Double.pi * fifth * t2)
                if crown {
                    let t3 = max(0.0, t - 0.15)
                    let env3 = t >= 0.15 ? min(1.0, t3 * 65.0) * exp(-3.4 * t3) * tailFade : 0.0
                    mix += 1700.0 * env3 * (sin(2.0 * Double.pi * octave * t3) + 0.3 * sin(2.0 * Double.pi * (octave * 1.25) * t3))
                }
                sample = mix

            case .nudge:
                let freq = 659.25 // E5 warm harmonic ping
                let env = min(1.0, t * 90.0) * exp(-14.0 * t) * tailFade
                let p = 2.0 * Double.pi * freq * t
                sample = 1400.0 * env * (sin(p) + 0.25 * sin(1.5 * p))

            case .tap:
                let freq = 523.25 // C5 soft spectral click
                let env = min(1.0, t * 240.0) * exp(-32.0 * t) * tailFade
                sample = 1200.0 * env * sin(2.0 * Double.pi * freq * t)

            case .tapRecoil:
                // Playful woody marimba double-tap (D4 -> C4) for "no touching" sensor recoil
                let env1 = min(1.0, t * 260.0) * exp(-28.0 * t)
                let p1 = 2.0 * Double.pi * 293.6648 * t
                var mix = 1650.0 * env1 * (sin(p1) + 0.28 * sin(3.98 * p1) + 0.08 * sin(9.2 * p1))
                if t >= 0.062 {
                    let t2 = t - 0.062
                    let env2 = min(1.0, t2 * 260.0) * exp(-26.0 * t2) * tailFade
                    let p2 = 2.0 * Double.pi * 261.6256 * t2
                    mix += 1450.0 * env2 * (sin(p2) + 0.25 * sin(3.98 * p2))
                }
                sample = mix

            case .lightLock(let index):
                // Ascending C-major bell chime (C5 -> E5 -> G5 -> B5) per partial light lock-in
                let notes = [523.2511, 659.2551, 783.9909, 987.7666]
                let f = notes[max(0, index) % notes.count]
                let env = min(1.0, t * 140.0) * exp(-6.8 * t) * tailFade
                let mod = 0.65 * exp(-18.0 * t) * sin(2.0 * Double.pi * (f * 2.0) * t)
                sample = 2350.0 * env * (sin(2.0 * Double.pi * f * t + mod) + 0.25 * sin(2.0 * Double.pi * (f * 1.5) * t))

            case .puzzleEnter:
                let f = 261.6256 + (523.2511 - 261.6256) * min(1.0, t / 0.28)
                let env = min(1.0, t * 45.0) * exp(-5.8 * t) * tailFade
                sample = 1550.0 * env * (sin(2.0 * Double.pi * f * t) + 0.28 * sin(2.0 * Double.pi * 783.9909 * t))

            case .puzzleExit:
                let f = 523.2511 - (523.2511 - 261.6256) * min(1.0, t / 0.24)
                let env = min(1.0, t * 55.0) * exp(-8.5 * t) * tailFade
                sample = 1250.0 * env * sin(2.0 * Double.pi * f * t)

            case .constellationCrown:
                // Warm Cmaj9 staggered bell arpeggio
                let chord = [523.2511, 659.2551, 783.9909, 987.7666, 1174.6591]
                var mix = 0.0
                for (n, f) in chord.enumerated() {
                    let onset = Double(n) * 0.075
                    if t >= onset {
                        let tn = t - onset
                        let env = min(1.0, tn * 90.0) * exp(-3.6 * tn) * tailFade
                        mix += 1150.0 * env * (sin(2.0 * Double.pi * f * tn) + 0.22 * sin(2.0 * Double.pi * (f * 2.0) * tn))
                    }
                }
                sample = mix
            }

            let clamped = max(-32000.0, min(32000.0, sample))
            appendWord(Int(clamped), to: &bytes)
        }
        return bytes
    }

    private static func pcmHeader(rate: Int, sampleCount: Int) -> Data {
        var bytes = Data()
        func tag(_ s: String) { bytes.append(contentsOf: s.utf8) }
        func long(_ n: Int) { appendWord(n, to: &bytes); appendWord(n >> 16, to: &bytes) }
        tag("RIFF"); long(36 + sampleCount * 2); tag("WAVEfmt "); long(16)
        appendWord(1, to: &bytes); appendWord(1, to: &bytes)
        long(rate); long(rate * 2)
        appendWord(2, to: &bytes); appendWord(16, to: &bytes)
        tag("data"); long(sampleCount * 2)
        return bytes
    }

    private static func appendWord(_ n: Int, to bytes: inout Data) {
        var v = UInt16(truncatingIfNeeded: n).littleEndian
        withUnsafeBytes(of: &v) { bytes.append(contentsOf: $0) }
    }
}
