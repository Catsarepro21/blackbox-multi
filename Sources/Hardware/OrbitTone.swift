import AVFoundation

@MainActor
final class OrbitTone {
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
        stop()
        let session = AVAudioSession.sharedInstance()
        guard !session.isOtherAudioPlaying else { return }
        do {
            let sound = try AVAudioPlayer(data: Self.wave(stage: stage))
            try session.setCategory(.ambient)
            try session.setActive(true)
            player = sound
            guard sound.play() else { stop(); return }
            cleanup = Task { [weak self] in
                do { try await Task.sleep(for: .milliseconds(520)) } catch { return }
                self?.stop()
            }
        } catch { stop() }
    }

    static func wave(stage: Int) -> Data {
        let rate = 22050
        let count = rate * 2 / 5
        var bytes = Data()
        func tag(_ s: String) { bytes.append(contentsOf: s.utf8) }
        func word(_ n: Int) {
            var v = UInt16(truncatingIfNeeded: n).littleEndian
            withUnsafeBytes(of: &v) { bytes.append(contentsOf: $0) }
        }
        func long(_ n: Int) { word(n); word(n >> 16) }
        tag("RIFF"); long(36 + count * 2); tag("WAVEfmt "); long(16)
        word(1); word(1); long(rate); long(rate * 2); word(2); word(16)
        tag("data"); long(count * 2)
        let frequency = [330.0, 392, 440, 494][max(0, stage) % 4]
        for i in 0..<count {
            let t = Double(i) / Double(rate)
            let phase = 2 * Double.pi * frequency * t
            let envelope = min(1, t * 100) * exp(-10 * t) * min(1, (0.4 - t) * 50)
            word(Int(2700 * envelope * (sin(phase) + 0.45 * sin(1.5 * phase))))
        }
        return bytes
    }
}
