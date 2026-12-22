import DeckCore
import SwiftUI

// MARK: Colori

enum Palette {
    static let tape = Color(red: 0.36, green: 0.22, blue: 0.14)
    static let tapeDark = Color(red: 0.24, green: 0.14, blue: 0.09)
    static let engraving = Color(white: 0.33)
    static let vfd = Color(red: 1.0, green: 0.62, blue: 0.16)
    static let vfdDim = Color(red: 0.85, green: 0.48, blue: 0.12)
    static let ledGreen = Color(red: 0.35, green: 1.0, blue: 0.35)
    static let ledRed = Color(red: 1.0, green: 0.22, blue: 0.15)
    static let ledAmber = Color(red: 1.0, green: 0.62, blue: 0.15)
    static let ledOff = Color(red: 0.32, green: 0.26, blue: 0.2)
}

// MARK: Geometria

extension CGPoint {
    /// Punto a distanza `radius`, con l'angolo in radianti in senso orario da destra.
    /// I tipi espliciti evitano al compilatore di dover scegliere tra Double e CGFloat dentro le viste.
    func offset(radius: CGFloat, angle: Double) -> CGPoint {
        let dx: CGFloat = radius * CGFloat(cos(angle))
        let dy: CGFloat = radius * CGFloat(sin(angle))
        return CGPoint(x: x + dx, y: y + dy)
    }

    /// Come sopra, ma con l'angolo misurato dall'alto, come su un quadrante.
    func offset(radius: CGFloat, angleFromTop: Double) -> CGPoint {
        offset(radius: radius, angle: angleFromTop - Double.pi / 2)
    }
}

// MARK: Metallo spazzolato

/// Lamiera di alluminio spazzolato: righe orizzontali sottili su un fondo chiaro.
struct BrushedMetal: View {
    var body: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
                Gradient(colors: [Color(white: 0.86), Color(white: 0.78), Color(white: 0.84), Color(white: 0.76)]),
                startPoint: .zero, endPoint: CGPoint(x: size.width, y: size.height)))
            var seed: UInt64 = 42
            func next() -> Double {
                seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
                return Double(seed >> 33) / Double(1 << 31)
            }
            var y = 0.0
            while y < size.height {
                let light = next() > 0.5
                let opacity = 0.04 + next() * 0.09
                let x0 = next() * size.width * 0.3
                let length = size.width * (0.5 + next() * 0.7)
                var line = Path()
                line.move(to: CGPoint(x: x0 - size.width * 0.2, y: y))
                line.addLine(to: CGPoint(x: x0 + length, y: y))
                context.stroke(line, with: .color(light ? .white.opacity(opacity * 1.6) : .black.opacity(opacity)),
                               lineWidth: 0.5 + next() * 0.8)
                y += 0.7 + next() * 1.6
            }
        }
        .drawingGroup()
    }
}

/// Pannello di metallo con bordi arrotondati e quattro viti negli angoli.
struct MetalPlate<Content: View>: View {
    var content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        ZStack {
            BrushedMetal()
            content
            GeometryReader { geo in
                let inset: CGFloat = 16
                ForEach(0..<4, id: \.self) { i in
                    Screw(angle: Double(i) * 37 + 10)
                        .frame(width: 14, height: 14)
                        .position(x: i % 2 == 0 ? inset : geo.size.width - inset,
                                  y: i < 2 ? inset : geo.size.height - inset)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(
            LinearGradient(colors: [.white.opacity(0.9), .black.opacity(0.35)], startPoint: .top, endPoint: .bottom),
            lineWidth: 1.5))
        .shadow(color: .black.opacity(0.6), radius: 6, y: 3)
    }
}

/// Vite a croce.
struct Screw: View {
    var angle: Double = 20

    var body: some View {
        ZStack {
            Circle().fill(RadialGradient(colors: [Color(white: 0.75), Color(white: 0.35)],
                                         center: UnitPoint(x: 0.35, y: 0.3), startRadius: 0, endRadius: 9))
            Circle().strokeBorder(Color.black.opacity(0.5), lineWidth: 0.8)
            Group {
                Capsule().fill(Color(white: 0.2)).frame(width: 1.8)
                Capsule().fill(Color(white: 0.2)).frame(height: 1.8)
            }
            .padding(3)
            .rotationEffect(.degrees(angle))
        }
        .shadow(color: .black.opacity(0.4), radius: 1, y: 1)
    }
}

// MARK: Testo inciso

struct Engraved: ViewModifier {
    var size: CGFloat
    var tracking: CGFloat

    func body(content: Content) -> some View {
        content
            .font(.system(size: size, weight: .semibold, design: .default))
            .tracking(tracking)
            .foregroundStyle(Palette.engraving)
            .shadow(color: .white.opacity(0.8), radius: 0, x: 0, y: 1)
    }
}

extension View {
    func engraved(_ size: CGFloat = 10, tracking: CGFloat = 2.5) -> some View {
        modifier(Engraved(size: size, tracking: tracking))
    }
}

// MARK: Spie

struct LED: View {
    var color: Color
    var on: Bool
    var size: CGFloat = 10

    var body: some View {
        ZStack {
            Circle().fill(Color.black.opacity(0.6)).frame(width: size + 3, height: size + 3)
            Circle()
                .fill(on ? AnyShapeStyle(RadialGradient(colors: [.white, color, color.opacity(0.8)],
                                                         center: UnitPoint(x: 0.4, y: 0.35),
                                                         startRadius: 0, endRadius: size * 0.6))
                         : AnyShapeStyle(RadialGradient(colors: [Palette.ledOff.opacity(0.9), Palette.ledOff, .black.opacity(0.7)],
                                                         center: UnitPoint(x: 0.4, y: 0.35),
                                                         startRadius: 0, endRadius: size * 0.6)))
                .frame(width: size, height: size)
                .shadow(color: on ? color.opacity(0.9) : .clear, radius: on ? 6 : 0)
        }
    }
}

// MARK: Deviatore a leva

/// Deviatore a levetta con dado esagonale, come TAPE, MECH, NR, CRACKLE.
struct LeverSwitch: View {
    var label: String?
    @Binding var isOn: Bool
    var onToggle: () -> Void = {}

    var body: some View {
        VStack(spacing: 8) {
            if let label {
                Text(label).engraved(11)
            }
            HStack(alignment: .center, spacing: 6) {
                ZStack {
                    // Dado esagonale
                    Hexagon()
                        .fill(LinearGradient(colors: [Color(white: 0.95), Color(white: 0.6)], startPoint: .top, endPoint: .bottom))
                        .overlay(Hexagon().stroke(Color.black.opacity(0.35), lineWidth: 1))
                        .frame(width: 32, height: 28)
                        .offset(y: 10)
                    Circle()
                        .fill(Color(white: 0.15))
                        .frame(width: 10, height: 10)
                        .offset(y: 10)
                    // Levetta
                    Capsule()
                        .fill(LinearGradient(colors: [Color(white: 0.95), Color(white: 0.55)], startPoint: .leading, endPoint: .trailing))
                        .frame(width: 7, height: 26)
                        .overlay(alignment: isOn ? .top : .bottom) {
                            Circle()
                                .fill(RadialGradient(colors: [.white, Color(white: 0.6)], center: .topLeading, startRadius: 0, endRadius: 8))
                                .frame(width: 10, height: 10)
                                .offset(y: isOn ? -3 : 3)
                        }
                        .offset(y: isOn ? -2 : 20)
                        .shadow(color: .black.opacity(0.4), radius: 1, y: 1)
                }
                .frame(width: 34, height: 50)
                VStack {
                    Text("ON").engraved(7, tracking: 1)
                    Spacer()
                    Text("OFF").engraved(7, tracking: 1).opacity(0.7)
                }
                .frame(height: 50)
            }
            .contentShape(Rectangle())
            .onTapGesture {
                withAnimation(.spring(response: 0.18, dampingFraction: 0.6)) { isOn.toggle() }
                onToggle()
            }
        }
    }
}

struct Hexagon: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height * 1.15) / 2
        for i in 0..<6 {
            let a = Double(i) * .pi / 3
            let pt = CGPoint(x: c.x + r * cos(a), y: c.y + r * sin(a) * rect.height / rect.width)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}

// MARK: Selettore di modalità

/// REEL · CASSETTE · VINYL con cursore a slitta.
struct ModeSelector: View {
    @ObservedObject var deck: DeckController

    var body: some View {
        VStack(alignment: .trailing, spacing: 6) {
            HStack(spacing: 18) {
                ForEach(DeckMode.allCases, id: \.self) { mode in
                    Text(mode.label)
                        .engraved(10, tracking: 2)
                        .opacity(deck.mode == mode ? 1 : 0.55)
                        .fontWeight(deck.mode == mode ? .bold : .semibold)
                        .onTapGesture { select(mode) }
                }
            }
            GeometryReader { geo in
                let index = CGFloat(DeckMode.allCases.firstIndex(of: deck.mode) ?? 0)
                let knob: CGFloat = 26
                let travel = geo.size.width - knob
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(white: 0.12))
                        .overlay(Capsule().stroke(Color.white.opacity(0.6), lineWidth: 0.5).offset(y: 1))
                    RoundedRectangle(cornerRadius: 3)
                        .fill(LinearGradient(colors: [Color(white: 0.97), Color(white: 0.7)], startPoint: .top, endPoint: .bottom))
                        .overlay(Rectangle().fill(Color(white: 0.4)).frame(width: 1.5, height: 12))
                        .frame(width: knob, height: 22)
                        .shadow(color: .black.opacity(0.5), radius: 2, y: 1)
                        .offset(x: travel * index / 2)
                }
                .frame(height: 22)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onEnded { value in
                    let slot = Int((value.location.x / geo.size.width * 3).rounded(.down))
                    select(DeckMode.allCases[max(0, min(2, slot))])
                })
            }
            .frame(width: 210, height: 22)
        }
    }

    private func select(_ mode: DeckMode) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) { deck.mode = mode }
    }
}

/// Intestazione centrata in alto: "REEL DECK" e la sigla del modello.
struct DeckHeader: View {
    var model: String

    var body: some View {
        VStack(spacing: 4) {
            Text("REEL DECK")
                .font(.system(size: 22, weight: .heavy))
                .tracking(9)
                .foregroundStyle(Color(white: 0.2))
                .shadow(color: .white.opacity(0.8), radius: 0, y: 1)
            Text(model).engraved(9, tracking: 3.5)
        }
    }
}
