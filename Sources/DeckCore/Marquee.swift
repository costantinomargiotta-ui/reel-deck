/// Scorrimento del titolo sul display, carattere per carattere.
public enum Marquee {
    /// Spazio tra la fine del titolo e il suo ritorno.
    public static let gap = "     "

    /// I `width` caratteri visibili al passo `step`. I testi corti restano fermi.
    public static func window(_ text: String, width: Int, step: Int) -> String {
        guard width > 0 else { return "" }
        let chars = Array(text)
        if chars.count <= width {
            return text + String(repeating: " ", count: width - chars.count)
        }
        let loop = chars + Array(gap)
        let start = ((step % loop.count) + loop.count) % loop.count
        return String((0..<width).map { loop[(start + $0) % loop.count] })
    }
}
