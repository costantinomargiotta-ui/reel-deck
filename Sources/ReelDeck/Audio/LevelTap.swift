import AVFoundation

enum LevelTap {
    /// Valore RMS di ogni canale (il secondo uguale al primo se il segnale è mono).
    static func rms(of buffer: AVAudioPCMBuffer) -> (Float, Float) {
        guard let data = buffer.floatChannelData, buffer.frameLength > 0 else { return (0, 0) }
        let n = Int(buffer.frameLength)
        func channelRMS(_ c: Int) -> Float {
            var sum: Float = 0
            let p = data[c]
            for i in 0..<n { sum += p[i] * p[i] }
            return (sum / Float(n)).squareRoot()
        }
        let left = channelRMS(0)
        let right = buffer.format.channelCount > 1 ? channelRMS(1) : left
        return (left, right)
    }

    /// Installa la misura su un nodo. La chiusura gira sul thread audio, quindi è creata fuori dal MainActor.
    static func install(on node: AVAudioNode, report: @escaping @Sendable (Float, Float) -> Void) {
        node.installTap(onBus: 0, bufferSize: 1024, format: nil) { buffer, _ in
            let (l, r) = rms(of: buffer)
            DispatchQueue.main.async { report(l, r) }
        }
    }
}
