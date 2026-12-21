import AVFoundation

/// Rumori meccanici della plancia.
enum MechSound: CaseIterable {
    /// Tasto di trasporto premuto.
    case button
    /// Deviatore a leva o selettore.
    case lever
    /// Caricamento o espulsione.
    case load
}

enum MechSynth {
    /// Sintetizza un breve buffer: un clic di rumore smorzato e un tonfo grave.
    static func buffer(for sound: MechSound, format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let rate = format.sampleRate
        let (length, clicks, thump): (Double, [Double], Float) = {
            switch sound {
            case .button: (0.09, [0], 0.5)
            case .lever: (0.07, [0, 0.018], 0.25)
            case .load: (0.32, [0, 0.11, 0.2], 0.8)
            }
        }()
        let frames = AVAudioFrameCount(length * rate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let channels = buffer.floatChannelData else { return nil }
        buffer.frameLength = frames
        var seed: UInt32 = 0xBEEF
        func noise() -> Float {
            seed = seed &* 1_664_525 &+ 1_013_904_223
            return Float(seed) / Float(UInt32.max) * 2 - 1
        }
        for i in 0..<Int(frames) {
            let t = Double(i) / rate
            var v: Float = 0
            for start in clicks where t >= start {
                let local = t - start
                v += noise() * Float(exp(-local * 380)) * 0.35
                v += Float(sin(2 * Double.pi * 95 * local) * exp(-local * 45)) * thump * 0.4
            }
            for c in 0..<Int(format.channelCount) { channels[c][i] = v }
        }
        return buffer
    }
}
