import DeckCore
import SwiftUI

/// Strumento VU con quadrante color crema, ago e spia PEAK.
struct VUMeterView: View {
    var channel: String
    /// Posizione dell'ago 0…1 sulla scala lineare in dB di `LevelScale`.
    var needle: Double

    var body: some View {
        ZStack {
            // Cornice cromata
            RoundedRectangle(cornerRadius: 14)
                .fill(LinearGradient(colors: [Color(white: 0.97), Color(white: 0.62), Color(white: 0.85)],
                                     startPoint: .top, endPoint: .bottom))
                .shadow(color: .black.opacity(0.45), radius: 4, y: 2)
            RoundedRectangle(cornerRadius: 9)
                .fill(Color(white: 0.08))
                .padding(9)
            Face(channel: channel, needle: needle)
                .clipShape(RoundedRectangle(cornerRadius: 5))
                .padding(14)
        }
    }

    private struct Face: View {
        var channel: String
        var needle: Double

        var body: some View {
            ZStack {
                RadialGradient(colors: [Color(red: 1.0, green: 0.95, blue: 0.78), Color(red: 0.95, green: 0.84, blue: 0.56),
                                        Color(red: 0.82, green: 0.66, blue: 0.36)],
                               center: UnitPoint(x: 0.5, y: 0.75), startRadius: 10, endRadius: 210)
                Canvas { context, size in
                    VUScale.draw(in: &context, size: size)
                }
                // Testi fissi
                Text("VU").font(.system(size: 34, weight: .medium, design: .serif))
                    .foregroundStyle(Color(white: 0.08))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .offset(y: 28)
                GeometryReader { geo in
                    let w = geo.size.width, h = geo.size.height
                    Text("REEL DECK").font(.system(size: 6.5, weight: .semibold)).tracking(1.5)
                        .foregroundStyle(Color(white: 0.3)).position(x: w / 2, y: h * 0.86)
                    Text(channel).font(.system(size: 17, weight: .medium)).foregroundStyle(Color(white: 0.15))
                        .position(x: 18, y: h - 18)
                    Text("−").font(.system(size: 16, weight: .light)).foregroundStyle(Color(white: 0.2))
                        .position(x: 16, y: 16)
                    Text("+").font(.system(size: 16, weight: .medium)).foregroundStyle(Color(red: 0.8, green: 0.1, blue: 0.05))
                        .position(x: w - 16, y: 16)
                    LED(color: Palette.ledRed, on: LevelScale.isPeak(needle: needle), size: 9)
                        .position(x: w - 22, y: h - 20)
                    Text("PEAK").font(.system(size: 5.5, weight: .bold)).tracking(1)
                        .foregroundStyle(Color(white: 0.3, opacity: 0.6)).position(x: w - 22, y: h - 8)
                    // Ago
                    let pivot = VUScale.pivot(in: geo.size)
                    let angle = VUScale.angle(forDeflection: VUScale.deflection(needle: needle))
                    Capsule()
                        .fill(Color(white: 0.08))
                        .frame(width: 1.8, height: VUScale.needleLength(in: geo.size))
                        .position(x: pivot.x, y: pivot.y - VUScale.needleLength(in: geo.size) / 2)
                        .rotationEffect(.degrees(angle), anchor: UnitPoint(x: pivot.x / w, y: pivot.y / h))
                        .shadow(color: .black.opacity(0.25), radius: 1.5, x: 2, y: 2)
                    // Copertura nera del perno
                    Ellipse()
                        .fill(LinearGradient(colors: [Color(white: 0.18), Color(white: 0.05)], startPoint: .top, endPoint: .bottom))
                        .frame(width: w * 0.4, height: h * 0.32)
                        .position(x: w / 2, y: h + h * 0.06)
                }
                // Riflesso del vetro
                LinearGradient(colors: [.white.opacity(0.22), .clear], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.45))
                    .allowsHitTesting(false)
            }
        }
    }
}

/// Geometria del quadrante. L'ago di un VU vero è proporzionale alla tensione, non ai dB:
/// per questo 0 VU sta a circa due terzi della scala.
enum VUScale {
    static let sweep = 96.0
    private static let low = pow(10.0, -20.0 / 20)
    private static let high = pow(10.0, 3.0 / 20)

    static func deflection(vu: Double) -> Double {
        (pow(10, vu / 20) - low) / (high - low)
    }

    /// Converte la posizione lineare in dB (0…1) nella deflessione reale dello strumento.
    static func deflection(needle: Double) -> Double {
        let vu = LevelScale.minVU + max(0, min(1, needle)) * (LevelScale.maxVU - LevelScale.minVU)
        return max(0, min(1, deflection(vu: vu)))
    }

    static func angle(forDeflection d: Double) -> Double { -sweep / 2 + d * sweep }

    static func pivot(in size: CGSize) -> CGPoint { CGPoint(x: size.width / 2, y: size.height * 1.12) }
    static func needleLength(in size: CGSize) -> CGFloat { size.height * 1.0 }
    static func radius(in size: CGSize) -> CGFloat { size.height * 0.82 }

    static func point(_ d: Double, radius r: CGFloat, size: CGSize) -> CGPoint {
        let a = angle(forDeflection: d) * .pi / 180
        let p = pivot(in: size)
        return CGPoint(x: p.x + r * sin(a), y: p.y - r * cos(a))
    }

    static func draw(in context: inout GraphicsContext, size: CGSize) {
        let r = radius(in: size)
        let ink = GraphicsContext.Shading.color(Color(white: 0.1))
        let red = GraphicsContext.Shading.color(Color(red: 0.82, green: 0.08, blue: 0.04))
        let zero = deflection(vu: 0)

        // Arco principale e zona rossa
        var arc = Path()
        for i in 0...60 {
            let pt = point(Double(i) / 60 * zero, radius: r, size: size)
            if i == 0 { arc.move(to: pt) } else { arc.addLine(to: pt) }
        }
        context.stroke(arc, with: ink, lineWidth: 1.2)
        var redArc = Path()
        for i in 0...30 {
            let pt = point(zero + Double(i) / 30 * (1 - zero), radius: r + 2.5, size: size)
            if i == 0 { redArc.move(to: pt) } else { redArc.addLine(to: pt) }
        }
        context.stroke(redArc, with: red, lineWidth: 6)

        // Tacche e numeri in VU
        let marks: [(Double, String)] = [(-20, "20"), (-10, "10"), (-7, "7"), (-5, "5"), (-3, "3"), (-2, "2"), (-1, "1"),
                                         (0, "0"), (1, "1"), (2, "2"), (3, "3")]
        for (vu, label) in marks {
            let d = deflection(vu: vu)
            var tick = Path()
            tick.move(to: point(d, radius: r, size: size))
            tick.addLine(to: point(d, radius: r + 7, size: size))
            context.stroke(tick, with: vu > 0 ? red : ink, lineWidth: 1.4)
            let text = Text(label).font(.system(size: 11, weight: .medium)).foregroundColor(vu > 0 ? Color(red: 0.82, green: 0.08, blue: 0.04) : Color(white: 0.1))
            context.draw(text, at: point(d, radius: r + 17, size: size))
        }
        // Tacche minori
        for vu in stride(from: -19.0, through: 2.5, by: 0.5) where vu > -7 || Int(vu) % 2 == 0 {
            let d = deflection(vu: vu)
            var tick = Path()
            tick.move(to: point(d, radius: r, size: size))
            tick.addLine(to: point(d, radius: r + 3.5, size: size))
            context.stroke(tick, with: vu > 0 ? red : ink, lineWidth: 0.7)
        }
        // Scala percentuale interna
        for pct in stride(from: 0, through: 100, by: 20) {
            let d = max(0, (Double(pct) / 100 - low) / (high - low))
            var tick = Path()
            tick.move(to: point(d, radius: r - 4, size: size))
            tick.addLine(to: point(d, radius: r - 10, size: size))
            context.stroke(tick, with: ink, lineWidth: 0.8)
            let text = Text("\(pct)").font(.system(size: 7)).foregroundColor(Color(white: 0.25))
            context.draw(text, at: point(d, radius: r - 18, size: size))
        }
    }
}
