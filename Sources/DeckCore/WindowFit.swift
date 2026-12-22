/// Riduce in proporzione la finestra sugli schermi più piccoli del deck.
public enum WindowFit {
    /// Scala da applicare (mai oltre 1) perché `width` × `height` stia nello spazio disponibile.
    public static func scale(width: Double, height: Double, availableWidth: Double, availableHeight: Double) -> Double {
        guard width > 0, height > 0, availableWidth > 0, availableHeight > 0 else { return 1 }
        return min(1, availableWidth / width, availableHeight / height)
    }
}
