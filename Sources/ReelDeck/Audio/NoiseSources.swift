import AVFoundation

/// Fruscio del nastro e crepitio del vinile, generati in tempo reale.
/// I valori vengono letti dal thread audio: sono semplici Float, una lettura "sporca" non fa danni.
final class NoiseSources: @unchecked Sendable {
    var hissLevel: Float = 0
    var crackleLevel: Float = 0
    /// Il rumore si sente solo mentre il nastro o il disco girano.
    var running = false

    private var hissState: Float = 0
    private var rumbleState: Float = 0
    private var clickEnvelope: Float = 0
    private var clickSign: Float = 1
    private var seed: UInt32 = 0x1234_5678

    /// Generatore pseudocasuale veloce e senza allocazioni, adatto al thread audio.
    private func random() -> Float {
        seed ^= seed << 13
        seed ^= seed >> 17
        seed ^= seed << 5
        return Float(seed) / Float(UInt32.max) * 2 - 1
    }

    func makeNode(format: AVAudioFormat) -> AVAudioSourceNode {
        AVAudioSourceNode(format: format) { [unowned self] _, _, frameCount, audioBufferList -> OSStatus in
            self.render(frameCount: Int(frameCount), into: UnsafeMutableAudioBufferListPointer(audioBufferList))
            return noErr
        }
    }

    private func render(frameCount: Int, into buffers: UnsafeMutableAudioBufferListPointer) {
        let hiss = running ? hissLevel : 0
        let crackle = running ? crackleLevel : 0
        for frame in 0..<frameCount {
            var sample: Float = 0
            if hiss > 0 {
                // Rumore bianco ammorbidito: il fruscio del nastro è più "soffice" del rumore puro.
                hissState += (random() - hissState) * 0.45
                sample += hissState * hiss
            }
            if crackle > 0 {
                if clickEnvelope < 0.01, random() > 0.9994 {
                    clickEnvelope = 0.4 + abs(random()) * 0.6
                    clickSign = random() > 0 ? 1 : -1
                }
                if clickEnvelope > 0.001 {
                    sample += clickSign * clickEnvelope * crackle * 6 * (0.6 + 0.4 * random())
                    clickEnvelope *= 0.82
                }
                // Brusio basso del solco.
                rumbleState += (random() - rumbleState) * 0.02
                sample += rumbleState * crackle * 0.8
            }
            for buffer in buffers {
                guard let data = buffer.mData?.assumingMemoryBound(to: Float.self) else { continue }
                data[frame] = sample
            }
        }
    }
}
