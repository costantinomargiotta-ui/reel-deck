/// Adatta il deck allo spazio disponibile mantenendo le proporzioni.
public enum WindowFit {
    /// Scala da applicare (mai oltre `maximum`) perché `width` × `height` stia nello spazio disponibile.
    public static func scale(width: Double, height: Double, availableWidth: Double, availableHeight: Double,
                             maximum: Double = 1) -> Double {
        guard width > 0, height > 0, availableWidth > 0, availableHeight > 0 else { return 1 }
        return min(maximum, availableWidth / width, availableHeight / height)
    }
}
