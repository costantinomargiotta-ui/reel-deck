import DeckCore
import SwiftUI

/// Metà superiore del registratore a bobine RD-1.
struct ReelDeckView: View {
    @ObservedObject var deck: DeckController

    private let leftReel = CGPoint(x: 225, y: 252)
    private let rightReel = CGPoint(x: 665, y: 252)
    private let reelRadius: CGFloat = 192

    var body: some View {
        let radii = DeckController.reelTape.radii(progress: deck.progress)
        let supply = deck.isLoaded ? radii.supply : DeckController.reelTape.hub
        let takeUp = deck.isLoaded ? radii.takeUp : DeckController.reelTape.hub

        ZStack {
            DeckHeader(model: "RD-1  STUDIO MASTER").position(x: 440, y: 44)
            ModeSelector(deck: deck).position(x: 750, y: 46)

            if deck.isLoaded {
                TapePath(left: leftReel, right: rightReel, leftPack: supply * reelRadius, rightPack: takeUp * reelRadius)
            }
            TapeTransportParts()

            Reel(packRadius: rounded(supply))
                .frame(width: reelRadius * 2, height: reelRadius * 2)
                .rotationEffect(.degrees(deck.supplyAngle))
                .shadow(color: .black.opacity(0.45), radius: 10, x: 4, y: 8)
                .position(leftReel)
            Reel(packRadius: rounded(takeUp))
                .frame(width: reelRadius * 2, height: reelRadius * 2)
                .rotationEffect(.degrees(deck.takeUpAngle + 40))
                .shadow(color: .black.opacity(0.45), radius: 10, x: 4, y: 8)
                .position(rightReel)
        }
    }

    /// Arrotonda il raggio per non ridisegnare il nastro a ogni fotogramma.
    private func rounded(_ r: Double) -> Double { (r * 400).rounded() / 400 }
}

// MARK: Bobina

/// Bobina metallica a tre razze con il nastro avvolto visibile dalle finestre.
struct Reel: View, Equatable {
    /// Raggio esterno del nastro avvolto, in frazione del raggio della bobina.
    var packRadius: Double

    var body: some View {
        Canvas { context, size in
            let R = min(size.width, size.height) / 2
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            func circle(_ r: CGFloat) -> Path {
                Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
            }

            // Fondo visto attraverso le finestre e nastro avvolto
            context.fill(circle(R * 0.97), with: .color(Color(white: 0.42)))
            let pack = R * packRadius
            context.fill(circle(pack), with: .radialGradient(
                Gradient(colors: [Palette.tapeDark, Palette.tape, Color(red: 0.42, green: 0.28, blue: 0.18), Palette.tapeDark]),
                center: c, startRadius: R * 0.28, endRadius: pack))
            var rings = Path()
            var r = R * 0.33
            while r < pack {
                rings.addPath(circle(r))
                r += 3.2
            }
            context.stroke(rings, with: .color(.black.opacity(0.08)), lineWidth: 0.6)

            // Flangia con tre finestre
            var flange = circle(R)
            for i in 0..<3 {
                flange.addPath(window(center: c, R: R, angle: Double(i) * 120 - 90))
            }
            context.fill(flange, with: .linearGradient(
                Gradient(colors: [Color(white: 0.93), Color(white: 0.72), Color(white: 0.88), Color(white: 0.66)]),
                startPoint: CGPoint(x: 0, y: 0), endPoint: CGPoint(x: size.width, y: size.height)),
                style: FillStyle(eoFill: true))
            // Riflesso a ventaglio dell'alluminio tornito
            var sheen = context
            sheen.clip(to: flange, style: FillStyle(eoFill: true))
            sheen.fill(circle(R), with: .conicGradient(
                Gradient(colors: [.white.opacity(0.35), .clear, .white.opacity(0.25), .clear, .white.opacity(0.35)]),
                center: c))
            for i in 0..<3 {
                context.stroke(window(center: c, R: R, angle: Double(i) * 120 - 90),
                               with: .color(.black.opacity(0.35)), lineWidth: 1.2)
            }
            context.stroke(circle(R - 0.5), with: .color(.black.opacity(0.3)), lineWidth: 1)
            context.stroke(circle(R - 6), with: .color(.white.opacity(0.5)), lineWidth: 0.8)

            // Tacche sul bordo
            for i in 0..<72 {
                let a = Double(i) * 5 * .pi / 180
                var tick = Path()
                let r1 = R - 9, r2 = R - (i % 6 == 0 ? 15 : 12)
                tick.move(to: CGPoint(x: c.x + r1 * cos(a), y: c.y + r1 * sin(a)))
                tick.addLine(to: CGPoint(x: c.x + r2 * cos(a), y: c.y + r2 * sin(a)))
                context.stroke(tick, with: .color(.black.opacity(0.35)), lineWidth: 0.7)
            }

            // Scritte lungo le razze
            for i in 0..<3 {
                let angle = Angle.degrees(Double(i) * 120 + 30 - 90)
                var t = context
                t.translateBy(x: c.x, y: c.y)
                t.rotate(by: angle)
                let label = Text("REEL DECK  ·  ¼ INCH  ·  10½")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(2)
                    .foregroundColor(Color(white: 0.25))
                t.draw(label, at: CGPoint(x: R * 0.6, y: 0))
            }

            // Mozzo
            context.fill(circle(R * 0.22), with: .linearGradient(
                Gradient(colors: [Color(white: 0.96), Color(white: 0.6)]),
                startPoint: CGPoint(x: c.x - R * 0.2, y: c.y - R * 0.2), endPoint: CGPoint(x: c.x + R * 0.2, y: c.y + R * 0.2)))
            context.stroke(circle(R * 0.22), with: .color(.black.opacity(0.3)), lineWidth: 1)
            context.fill(circle(R * 0.15), with: .color(Color(white: 0.3)))
            context.fill(circle(R * 0.13), with: .radialGradient(
                Gradient(colors: [Color(white: 0.25), Color(white: 0.08)]), center: c, startRadius: 0, endRadius: R * 0.13))
            // Perno a tre bracci
            for i in 0..<3 {
                let a = (Double(i) * 120 - 90) * .pi / 180
                var arm = Path()
                arm.move(to: c)
                arm.addLine(to: CGPoint(x: c.x + R * 0.11 * cos(a), y: c.y + R * 0.11 * sin(a)))
                context.stroke(arm, with: .color(Color(white: 0.92)), style: StrokeStyle(lineWidth: 7, lineCap: .round))
            }
            context.fill(circle(R * 0.035), with: .color(Color(white: 0.5)))
            // Tre viti sul mozzo
            for i in 0..<3 {
                let a = (Double(i) * 120 - 30) * .pi / 180
                let p = CGPoint(x: c.x + R * 0.19 * cos(a), y: c.y + R * 0.19 * sin(a))
                context.fill(Path(ellipseIn: CGRect(x: p.x - 4, y: p.y - 4, width: 8, height: 8)), with: .color(Color(white: 0.45)))
                context.stroke(Path(ellipseIn: CGRect(x: p.x - 4, y: p.y - 4, width: 8, height: 8)), with: .color(.black.opacity(0.5)), lineWidth: 0.8)
            }
        }
    }

    /// Finestra a settore con angoli arrotondati, centrata sull'angolo dato (gradi).
    private func window(center c: CGPoint, R: CGFloat, angle: Double) -> Path {
        let inner = R * 0.3, outer = R * 0.86, half = 40.0
        let a0 = Angle.degrees(angle - half), a1 = Angle.degrees(angle + half)
        var p = Path()
        p.addArc(center: c, radius: outer, startAngle: a0, endAngle: a1, clockwise: false)
        p.addArc(center: c, radius: inner, startAngle: a1 - .degrees(6), endAngle: a0 + .degrees(6), clockwise: true)
        p.closeSubpath()
        return p
    }
}

// MARK: Percorso del nastro

/// Nastro che scende dalle bobine, passa sui rulli e sulle testine.
private struct TapePath: View {
    var left: CGPoint
    var right: CGPoint
    var leftPack: CGFloat
    var rightPack: CGFloat

    static let leftRoller = CGPoint(x: 60, y: 556)
    static let leftGuide = CGPoint(x: 310, y: 528)
    static let rightGuide = CGPoint(x: 626, y: 528)
    static let rightRoller = CGPoint(x: 834, y: 556)

    var body: some View {
        Canvas { context, _ in
            var path = Path()
            path.move(to: tangent(from: Self.leftRoller, to: left, radius: leftPack, outerSide: -1))
            path.addLine(to: CGPoint(x: Self.leftRoller.x - 2, y: Self.leftRoller.y + 8))
            path.addLine(to: CGPoint(x: Self.leftGuide.x, y: Self.leftGuide.y + 9))
            path.addLine(to: CGPoint(x: Self.rightGuide.x, y: Self.rightGuide.y + 9))
            path.addLine(to: CGPoint(x: Self.rightRoller.x + 2, y: Self.rightRoller.y + 8))
            path.addLine(to: tangent(from: Self.rightRoller, to: right, radius: rightPack, outerSide: 1))
            context.stroke(path, with: .color(Palette.tapeDark), style: StrokeStyle(lineWidth: 2, lineJoin: .round))
        }
    }

    /// Punto di tangenza sul nastro avvolto, dal lato esterno della bobina.
    private func tangent(from p: CGPoint, to c: CGPoint, radius r: CGFloat, outerSide: CGFloat) -> CGPoint {
        let dx = p.x - c.x, dy = p.y - c.y
        let d = sqrt(dx * dx + dy * dy)
        guard d > r else { return CGPoint(x: c.x + outerSide * r, y: c.y) }
        let base = atan2(dy, dx)
        let offset = acos(r / d)
        let a1 = base + offset, a2 = base - offset
        let p1 = CGPoint(x: c.x + r * cos(a1), y: c.y + r * sin(a1))
        let p2 = CGPoint(x: c.x + r * cos(a2), y: c.y + r * sin(a2))
        return (p1.x - p2.x) * outerSide > 0 ? p1 : p2
    }
}

// MARK: Rulli, bracci tenditori e testine

private struct TapeTransportParts: View {
    var body: some View {
        ZStack {
            // Bracci tenditori
            arm(from: CGPoint(x: 124, y: 502), to: TapePath.leftRoller)
            arm(from: CGPoint(x: 770, y: 502), to: TapePath.rightRoller)
            Roller(size: 34).position(x: 124, y: 502)
            Roller(size: 34).position(x: 770, y: 502)
            Roller(size: 40).position(TapePath.leftRoller)
            Roller(size: 40).position(TapePath.rightRoller)
            Roller(size: 30).position(TapePath.leftGuide)
            Roller(size: 30).position(TapePath.rightGuide)
            Roller(size: 16).position(x: 582, y: 536)

            // Blocco testine
            RoundedRectangle(cornerRadius: 8)
                .fill(LinearGradient(colors: [Color(white: 0.32), Color(white: 0.2)], startPoint: .top, endPoint: .bottom))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white.opacity(0.25), lineWidth: 0.8))
                .frame(width: 236, height: 68)
                .shadow(color: .black.opacity(0.4), radius: 3, y: 2)
                .position(x: 466, y: 575)
            HStack(spacing: 30) {
                ForEach(["ERASE", "REC", "PLAY"], id: \.self) { name in
                    VStack(spacing: 22) {
                        Head()
                        Text(name).font(.system(size: 9, weight: .bold)).tracking(2).foregroundStyle(Color(white: 0.75))
                    }
                }
            }
            .position(x: 448, y: 560)
            Text("REEL DECK  ·  3-HEAD").font(.system(size: 7.5, weight: .semibold)).tracking(3)
                .foregroundStyle(Color(white: 0.6)).position(x: 466, y: 600)
            // Capstan e pressore
            Circle()
                .fill(RadialGradient(colors: [Color(white: 0.4), Color(white: 0.05)], center: UnitPoint(x: 0.35, y: 0.3),
                                     startRadius: 0, endRadius: 16))
                .frame(width: 28, height: 28)
                .overlay(Circle().fill(Color(white: 0.85)).frame(width: 8, height: 8))
                .shadow(color: .black.opacity(0.5), radius: 2, y: 2)
                .position(x: 584, y: 560)
        }
    }

    private func arm(from a: CGPoint, to b: CGPoint) -> some View {
        Path { p in
            p.move(to: a)
            p.addLine(to: b)
        }
        .stroke(LinearGradient(colors: [Color(white: 0.95), Color(white: 0.6)], startPoint: .top, endPoint: .bottom),
                style: StrokeStyle(lineWidth: 12, lineCap: .round))
        .shadow(color: .black.opacity(0.35), radius: 2, y: 2)
    }
}

/// Rullo guida cromato.
private struct Roller: View {
    var size: CGFloat

    var body: some View {
        ZStack {
            Circle().fill(RadialGradient(colors: [.white, Color(white: 0.72), Color(white: 0.5)],
                                         center: UnitPoint(x: 0.35, y: 0.3), startRadius: 0, endRadius: size * 0.6))
            Circle().strokeBorder(Color.black.opacity(0.3), lineWidth: 1)
            Circle().fill(Color(white: 0.55)).frame(width: size * 0.32, height: size * 0.32)
                .overlay(Circle().stroke(Color.black.opacity(0.4), lineWidth: 0.8))
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.4), radius: 2, y: 2)
    }
}

/// Testina magnetica.
private struct Head: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4)
                .fill(LinearGradient(colors: [Color(white: 0.97), Color(white: 0.62)], startPoint: .top, endPoint: .bottom))
            Rectangle().fill(Color(white: 0.25)).frame(width: 2, height: 18)
        }
        .frame(width: 26, height: 30)
        .shadow(color: .black.opacity(0.4), radius: 2, y: 2)
    }
}
