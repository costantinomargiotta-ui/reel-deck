import Foundation

/// Inerzia dell'ago di un VU: raggiunge il 63% del valore in `riseTime` secondi.
public struct NeedleBallistics: Sendable {
    public let riseTime: Double
    public private(set) var value: Double = 0

    public init(riseTime: Double = 0.3) {
        self.riseTime = riseTime
    }

    public mutating func step(target: Double, dt: Double) -> Double {
        let goal = target.isFinite ? min(1, max(0, target)) : 0
        let k = dt > 0 ? 1 - exp(-dt / riseTime) : 0
        value += (goal - value) * k
        return value
    }
}
