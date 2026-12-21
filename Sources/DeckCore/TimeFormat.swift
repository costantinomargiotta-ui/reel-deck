public enum TimeFormat {
    /// Cifre del contatore a rulli MM:SS, limitate a 99:59.
    public static func counterDigits(_ seconds: Double) -> [Int] {
        let total = min(5999, wholeSeconds(seconds))
        let m = total / 60, s = total % 60
        return [m / 10, m % 10, s / 10, s % 10]
    }

    /// Tempo restante per il display, per esempio "-02:51". "--:--" quando la durata non è nota.
    public static func remaining(position: Double, duration: Double) -> String {
        guard duration.isFinite, duration > 0 else { return "--:--" }
        let pos = position.isFinite ? max(0, position) : 0
        let left = min(5999, wholeSeconds(duration - pos))
        return "-" + twoDigits(left / 60) + ":" + twoDigits(left % 60)
    }

    static func wholeSeconds(_ value: Double) -> Int {
        guard value.isFinite, value > 0 else { return 0 }
        return Int(min(value, 1_000_000).rounded(.down))
    }

    static func twoDigits(_ n: Int) -> String { n < 10 ? "0\(n)" : "\(n)" }
}
