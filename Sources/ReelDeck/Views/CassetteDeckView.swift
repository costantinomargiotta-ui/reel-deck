import DeckCore
import SwiftUI

/// Metà superiore della piastra a cassette CD-1.
struct CassetteDeckView: View {
    @ObservedObject var deck: DeckController

    var body: some View {
        ZStack {
            DeckHeader(model: "CD-1  STEREO CASSETTE DECK").position(x: 440, y: 44)
            ModeSelector(deck: deck).position(x: 750, y: 46)

            // Colonna sinistra: tipo di nastro
            VStack(alignment: .leading, spacing: 16) {
                Text("TAPE").engraved(11, tracking: 3)
                ForEach(TapeType.allCases, id: \.self) { type in
                    HStack(spacing: 12) {
                        LED(color: Palette.ledAmber, on: deck.tapeType == type, size: 10)
                        tapeTypeLabel(type).engraved(10, tracking: 2.5)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        deck.tapeType = type
                        deck.leverMoved()
                    }
                }
            }
            .position(x: 110, y: 205)

            VStack(alignment: .leading, spacing: 10) {
                Text("3 HEAD")
                Text("DUAL CAPSTAN")
                Text("DIRECT DRIVE")
            }
            .engraved(9, tracking: 3)
            .position(x: 118, y: 435)

            // Sportello con la cassetta
            CassetteWell(deck: deck)
                .frame(width: 508, height: 352)
                .position(x: 448, y: 322)
            Text("CD-1  ·  AUTO TAPE SELECT").engraved(8, tracking: 3).position(x: 448, y: 508)

            // Colonna destra: riduzione del rumore e spia
            VStack(spacing: 14) {
                LeverSwitch(label: "NR", isOn: $deck.nrOn, onToggle: deck.leverMoved)
                HStack(spacing: 8) {
                    LED(color: Palette.ledGreen, on: deck.nrOn, size: 10)
                    Text("NR ON").engraved(10, tracking: 2)
                }
                Text("NOISE REDUCTION").engraved(7.5, tracking: 2.5)
            }
            .position(x: 795, y: 262)

            HStack(spacing: 8) {
                LED(color: Palette.ledGreen, on: deck.isPlaying, size: 10)
                Text("PLAY").engraved(10, tracking: 2)
            }
            .position(x: 795, y: 445)
        }
    }

    private func tapeTypeLabel(_ type: TapeType) -> Text {
        switch type {
        case .normal: Text("NORMAL")
        case .chrome: Text("CrO") + Text("2").font(.system(size: 6, weight: .semibold)).baselineOffset(-3)
        case .metal: Text("METAL")
        }
    }
}

/// Il vano con la finestra e la cassetta (se caricata).
private struct CassetteWell: View {
    @ObservedObject var deck: DeckController

    var body: some View {
        ZStack {
            // Cornice cromata
            RoundedRectangle(cornerRadius: 16)
                .fill(LinearGradient(colors: [Color(white: 0.05), Color(white: 0.2)], startPoint: .top, endPoint: .bottom))
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(LinearGradient(colors: [Color(white: 0.98), Color(white: 0.55), Color(white: 0.9)],
                                             startPoint: .top, endPoint: .bottom), lineWidth: 7)
                .padding(5)
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(white: 0.09))
                .padding(18)

            if deck.isLoaded {
                Cassette(deck: deck)
                    .frame(width: 450, height: 292)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                Text("NO TAPE")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .tracking(4)
                    .foregroundStyle(Color(white: 0.3))
            }

            // Vetro dello sportello
            RoundedRectangle(cornerRadius: 8)
                .fill(LinearGradient(colors: [.white.opacity(0.1), .clear, .white.opacity(0.04)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .padding(18)
                .allowsHitTesting(false)
        }
        .animation(.easeInOut(duration: 0.35), value: deck.isLoaded)
    }
}

/// La cassetta vista dallo sportello: etichetta, finestra con il nastro, mozzi che girano.
private struct Cassette: View {
    @ObservedObject var deck: DeckController

    private let hubRadius: CGFloat = 25
    /// Raggio massimo del nastro avvolto attorno a un mozzo.
    private let packMax: CGFloat = 62

    var body: some View {
        let radii = DeckController.cassetteTape.radii(progress: deck.progress)
        GeometryReader { geo in
            let w = geo.size.width
            let leftHub = CGPoint(x: w * 0.3, y: 132)
            let rightHub = CGPoint(x: w * 0.7, y: 132)
            ZStack {
                // Guscio
                RoundedRectangle(cornerRadius: 10)
                    .fill(LinearGradient(colors: [Color(white: 0.2), Color(white: 0.12)], startPoint: .top, endPoint: .bottom))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(white: 0.3), lineWidth: 1))
                ForEach(0..<4, id: \.self) { i in
                    Circle().fill(Color(white: 0.35)).frame(width: 8, height: 8)
                        .position(x: i % 2 == 0 ? 14 : w - 14, y: i < 2 ? 14 : geo.size.height - 14)
                }

                // Etichetta
                CassetteLabel(type: deck.tapeType, title: deck.title)
                    .frame(width: w - 50, height: 186)
                    .position(x: w / 2, y: 112)

                // Finestra con il nastro
                Capsule()
                    .fill(Color(white: 0.1))
                    .frame(width: w * 0.62, height: 76)
                    .position(x: w / 2, y: 132)
                // Il nastro si vede solo attraverso la finestra, senza coprire l'etichetta.
                ZStack {
                    TapePack(radius: radii.supply * packMax).position(leftHub)
                    TapePack(radius: radii.takeUp * packMax).position(rightHub)
                }
                .mask(Capsule().frame(width: w * 0.62, height: 76).position(x: w / 2, y: 132))
                Capsule()
                    .fill(LinearGradient(colors: [.white.opacity(0.12), .clear], startPoint: .top, endPoint: .bottom))
                    .frame(width: w * 0.62, height: 76)
                    .position(x: w / 2, y: 132)
                    .allowsHitTesting(false)
                CassetteHub().frame(width: hubRadius * 2, height: hubRadius * 2)
                    .rotationEffect(.degrees(deck.supplyAngle)).position(leftHub)
                CassetteHub().frame(width: hubRadius * 2, height: hubRadius * 2)
                    .rotationEffect(.degrees(deck.takeUpAngle)).position(rightHub)

                // Parte inferiore trapezoidale con i fori
                Trapezoid()
                    .fill(Color(white: 0.17))
                    .overlay(Trapezoid().stroke(Color(white: 0.28), lineWidth: 1))
                    .frame(width: w * 0.58, height: 64)
                    .position(x: w / 2, y: geo.size.height - 36)
                HStack(spacing: 18) {
                    Circle().frame(width: 10, height: 10)
                    RoundedRectangle(cornerRadius: 2).frame(width: 20, height: 12)
                    RoundedRectangle(cornerRadius: 2).frame(width: 40, height: 14)
                    RoundedRectangle(cornerRadius: 2).frame(width: 20, height: 12)
                    Circle().frame(width: 10, height: 10)
                }
                .foregroundStyle(Color(white: 0.04))
                .position(x: w / 2, y: geo.size.height - 26)
                Circle().fill(Color(white: 0.3)).frame(width: 8, height: 8).position(x: w / 2, y: 218)
            }
        }
    }
}

/// Etichetta della cassetta con tipo di nastro, durata e titolo scritto a mano.
private struct CassetteLabel: View {
    var type: TapeType
    var title: String

    var body: some View {
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 4)
                .fill(LinearGradient(colors: [Color(white: 0.85), Color(white: 0.7)], startPoint: .top, endPoint: .bottom))
            VStack(spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(typeName).font(.system(size: 26, weight: .black)).tracking(4).foregroundStyle(Color(white: 0.92))
                    Text(typeNumber).font(.system(size: 10, weight: .bold)).tracking(2)
                        .foregroundStyle(Color(red: 0.85, green: 0.62, blue: 0.25))
                    Spacer()
                    Text("C-90").font(.system(size: 18, weight: .heavy).italic())
                        .foregroundStyle(Color(red: 0.88, green: 0.66, blue: 0.25))
                }
                .padding(.horizontal, 18)
                .frame(height: 46)
                .background(LinearGradient(colors: [Color(white: 0.22), Color(white: 0.12)], startPoint: .top, endPoint: .bottom))

                HStack(alignment: .bottom, spacing: 10) {
                    Text("A").font(.system(size: 20, weight: .heavy)).foregroundStyle(Color(white: 0.55))
                    Text(title.isEmpty ? " " : title)
                        .font(.custom("Marker Felt", size: 19))
                        .foregroundStyle(Color(red: 0.2, green: 0.2, blue: 0.5))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Spacer()
                }
                .padding(.horizontal, 18)
                .padding(.top, 1)
                Rectangle().fill(Color(white: 0.4)).frame(height: 0.6).padding(.horizontal, 60)
                Spacer()
                Text(biasText).font(.system(size: 8, weight: .bold)).tracking(3).foregroundStyle(Color(white: 0.35))
                    .padding(.bottom, 6)
                Rectangle().fill(Color(red: 0.8, green: 0.1, blue: 0.08)).frame(height: 4)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 4))
    }

    private var typeName: String {
        switch type {
        case .normal: "NORMAL"
        case .chrome: "CHROME"
        case .metal: "METAL"
        }
    }

    private var typeNumber: String {
        switch type {
        case .normal: "TYPE I"
        case .chrome: "TYPE II"
        case .metal: "TYPE IV"
        }
    }

    private var biasText: String {
        type == .normal ? "NORMAL BIAS  120µs  EQ" : "HIGH BIAS  70µs  EQ"
    }
}

/// Nastro avvolto attorno a un mozzo.
private struct TapePack: View {
    var radius: CGFloat

    var body: some View {
        Circle()
            .fill(RadialGradient(colors: [Palette.tapeDark, Palette.tape, Palette.tapeDark], center: .center,
                                 startRadius: 0, endRadius: max(1, radius)))
            .frame(width: radius * 2, height: radius * 2)
            .opacity(0.9)
    }
}

/// Mozzo bianco con i denti di trascinamento.
private struct CassetteHub: View {
    var body: some View {
        ZStack {
            Circle().fill(Color(white: 0.88))
            Circle().strokeBorder(Color(white: 0.6), lineWidth: 2)
            Circle().fill(Color(white: 0.12)).padding(8)
            ForEach(0..<6, id: \.self) { i in
                Rectangle()
                    .fill(Color(white: 0.88))
                    .frame(width: 3.5, height: 8)
                    .offset(y: -12)
                    .rotationEffect(.degrees(Double(i) * 60))
            }
        }
    }
}

private struct Trapezoid: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + rect.width * 0.08, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - rect.width * 0.08, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}
