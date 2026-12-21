import Foundation

/// Converte il livello RMS in posizione dell'ago su una scala da -20 a +3 VU.
public enum LevelScale {
    /// Livello RMS (dBFS) che corrisponde a 0 VU.
    public static let referenceDBFS: Double = -18
    public static let minVU: Double = -20
    public static let maxVU: Double = 3

    public static func needle(rms: Float) -> Double {
        guard rms.isFinite, rms > 0 else { return 0 }
        let vu = 20 * log10(Double(rms)) - referenceDBFS
        let clamped = min(maxVU, max(minVU, vu))
        return (clamped - minVU) / (maxVU - minVU)
    }

    /// La spia PEAK si accende poco sopra 0 VU.
    public static func isPeak(needle: Double) -> Bool { needle > 0.9 }
}
