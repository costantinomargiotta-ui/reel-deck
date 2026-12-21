import Foundation

public enum Progress {
    /// Avanzamento 0…1; 0 quando la durata non è nota.
    public static func of(position: Double, duration: Double) -> Double {
        guard duration.isFinite, duration > 0, position.isFinite else { return 0 }
        return min(1, max(0, position / duration))
    }

    static func clamp(_ p: Double) -> Double {
        p.isNaN ? 0 : min(1, max(0, p))
    }
}

/// Raggio del nastro avvolto sulle due bobine (o sui due mozzi della cassetta).
public struct TapeGeometry: Sendable {
    public let hub: Double
    public let full: Double

    public init(hub: Double, full: Double) {
        self.hub = hub
        self.full = full
    }

    /// L'area del nastro si conserva: quello che lascia una bobina si avvolge sull'altra.
    public func radii(progress: Double) -> (supply: Double, takeUp: Double) {
        let p = Progress.clamp(progress)
        let area = full * full - hub * hub
        return (sqrt(hub * hub + (1 - p) * area), sqrt(hub * hub + p * area))
    }
}

/// Angolo del braccio del giradischi, in gradi in senso orario dalla posizione di riposo.
public enum TonearmGeometry {
    public static let rest = 0.0
    public static let leadIn = 18.0
    public static let end = 38.0

    public static func angle(progress: Double, onRecord: Bool) -> Double {
        guard onRecord else { return rest }
        return leadIn + (end - leadIn) * Progress.clamp(progress)
    }
}
