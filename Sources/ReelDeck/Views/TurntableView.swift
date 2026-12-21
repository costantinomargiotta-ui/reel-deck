import DeckCore
import SwiftUI

/// Metà superiore del giradischi TD-1.
struct TurntableView: View {
    @ObservedObject var deck: DeckController

    private let platterCenter = CGPoint(x: 335, y: 330)
    private let pivot = CGPoint(x: 745, y: 178)

    var body: some View {
        ZStack {
            DeckHeader(model: "TD-1  DIRECT DRIVE TURNTABLE").position(x: 440, y: 44)
            ModeSelector(deck: deck).position(x: 750, y: 46)

            // Piatto e disco
            PlatterRim()
                .frame(width: 530, height: 530)
                .rotationEffect(.degrees(deck.platterAngle))
                .shadow(color: .black.opacity(0.5), radius: 10, x: 3, y: 8)
                .position(platterCenter)
            Group {
                if deck.isLoaded {
                    Record(title: deck.title, artist: deck.artist, speed: deck.speed)
                        .frame(width: 462, height: 462)
                        .rotationEffect(.degrees(deck.platterAngle))
                        .overlay(VinylSheen().allowsHitTesting(false))
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                } else {
                    Mat().frame(width: 462, height: 462)
                }
            }
            .position(platterCenter)
            .animation(.easeInOut(duration: 0.4), value: deck.isLoaded)

            // Luce stroboscopica
            StrobeLight().position(x: 122, y: 515)
            Text("STROBE").engraved(8, tracking: 3).position(x: 62, y: 578)

            // Braccio
            ArmBase().position(pivot)
            Circle()
                .fill(RadialGradient(colors: [Color(white: 0.9), Color(white: 0.45)], center: .topLeading, startRadius: 0, endRadius: 12))
                .frame(width: 22, height: 22)
                .overlay(Circle().fill(Color(white: 0.2)).frame(width: 10, height: 6))
                .shadow(color: .black.opacity(0.4), radius: 2, y: 2)
                .position(x: 717, y: 494)
            Tonearm()
                .frame(width: 900, height: 900)
                .rotationEffect(.degrees(armAngle), anchor: .center)
                .position(pivot)
                .animation(.spring(response: 1.1, dampingFraction: 0.9), value: deck.tonearmDown)
                .allowsHitTesting(false)

            // Anti-skate
            Circle()
                .fill(AngularGradient(colors: [Color(white: 0.95), Color(white: 0.6), Color(white: 0.95)], center: .center))
                .frame(width: 26, height: 26)
                .overlay(Capsule().fill(Color(white: 0.3)).frame(width: 2, height: 9).offset(y: -6))
                .shadow(color: .black.opacity(0.4), radius: 2, y: 1)
                .position(x: 836, y: 142)
            Text("ANTI-SKATE").engraved(7, tracking: 2).position(x: 836, y: 172)

            // Leva CUE: alza e abbassa il braccio (pausa e ripresa).
            VStack(spacing: 8) {
                Text("CUE").engraved(10, tracking: 3)
                CueLever(up: !deck.isPlaying) { deck.command(.play) }
            }
            .position(x: 826, y: 262)

            // Velocità
            VStack(spacing: 8) {
                Text("SPEED").engraved(10, tracking: 3)
                HStack(spacing: 12) {
                    speedButton(.rpm33, label: "33")
                    speedButton(.rpm45, label: "45")
                }
                Text("RPM").engraved(8, tracking: 3)
            }
            .position(x: 818, y: 372)

            LeverSwitch(label: "CRACKLE", isOn: $deck.crackleOn, onToggle: deck.leverMoved)
                .position(x: 826, y: 478)

            HStack(spacing: 8) {
                LED(color: Palette.ledGreen, on: deck.isPlaying, size: 10)
                Text("PLAY").engraved(10, tracking: 2)
            }
            .position(x: 810, y: 580)
        }
    }

    /// Angolo del braccio: 0 = rivolto verso il basso, positivo = verso il centro del disco.
    private var armAngle: Double {
        let angle = TonearmGeometry.angle(progress: deck.progress, onRecord: deck.tonearmDown)
        if angle == TonearmGeometry.rest { return 5 }
        return 40 + (angle - TonearmGeometry.leadIn) * 0.9
    }

    private func speedButton(_ speed: TurntableSpeed, label: String) -> some View {
        VStack(spacing: 8) {
            LED(color: Palette.ledGreen, on: deck.speed == speed, size: 9)
            Text(label)
                .font(.system(size: 17, weight: .heavy))
                .foregroundStyle(Color(white: 0.25))
                .frame(width: 46, height: 38)
                .background(RoundedRectangle(cornerRadius: 6).fill(
                    LinearGradient(colors: deck.speed == speed ? [Color(white: 0.75), Color(white: 0.85)] : [Color(white: 0.97), Color(white: 0.75)],
                                   startPoint: .top, endPoint: .bottom)))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.black.opacity(0.25), lineWidth: 0.8))
                .shadow(color: .black.opacity(deck.speed == speed ? 0.2 : 0.5), radius: 2, y: deck.speed == speed ? 1 : 3)
                .offset(y: deck.speed == speed ? 1 : 0)
                .onTapGesture {
                    deck.speed = speed
                    deck.leverMoved()
                }
        }
    }
}

// MARK: Piatto

/// Bordo del piatto con i punti stroboscopici.
private struct PlatterRim: View {
    var body: some View {
        Canvas { context, size in
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let R = min(size.width, size.height) / 2
            func circle(_ r: CGFloat) -> Path { Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)) }
            context.fill(circle(R), with: .linearGradient(Gradient(colors: [Color(white: 0.85), Color(white: 0.5), Color(white: 0.8)]),
                                                          startPoint: .zero, endPoint: CGPoint(x: size.width, y: size.height)))
            context.fill(circle(R - 3), with: .color(Color(white: 0.12)))
            // Due file di punti stroboscopici
            for (row, radius) in [(0, R - 9.0), (1, R - 19.0)] {
                let count = row == 0 ? 180 : 167
                for i in 0..<count {
                    let a = Double(i) / Double(count) * 2 * .pi
                    let p = CGPoint(x: c.x + radius * cos(a), y: c.y + radius * sin(a))
                    context.fill(Path(CGRect(x: p.x - 1.6, y: p.y - 2.6, width: 3.2, height: 5.2)),
                                 with: .color(Color(white: 0.82)))
                }
            }
            context.stroke(circle(R - 27), with: .color(Color(white: 0.5)), lineWidth: 1)
        }
        .drawingGroup()
    }
}

/// Tappetino di gomma quando non c'è il disco.
private struct Mat: View {
    var body: some View {
        ZStack {
            Circle().fill(Color(white: 0.16))
            ForEach(1..<9, id: \.self) { i in
                Circle().stroke(Color(white: 0.22), lineWidth: 2).padding(CGFloat(i) * 24)
            }
            Circle().fill(RadialGradient(colors: [.white, Color(white: 0.55)], center: .topLeading, startRadius: 0, endRadius: 10))
                .frame(width: 14, height: 14)
        }
    }
}

/// Disco nero con solchi ed etichetta rossa.
private struct Record: View {
    var title: String
    var artist: String
    var speed: TurntableSpeed

    var body: some View {
        ZStack {
            Canvas { context, size in
                let c = CGPoint(x: size.width / 2, y: size.height / 2)
                let R = min(size.width, size.height) / 2
                func circle(_ r: CGFloat) -> Path { Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)) }
                context.fill(circle(R), with: .color(Color(white: 0.04)))
                var r = R - 6
                var i = 0
                while r > R * 0.36 {
                    // Pause tra i brani: solchi più chiari e spaziati.
                    let gap = i % 34 == 0
                    context.stroke(circle(r), with: .color(Color(white: gap ? 0.2 : (i % 2 == 0 ? 0.1 : 0.07))), lineWidth: gap ? 1.6 : 0.8)
                    r -= gap ? 3 : 1.6
                    i += 1
                }
            }
            RecordLabel(title: title, artist: artist, speed: speed)
                .frame(width: 152, height: 152)
        }
        .drawingGroup()
    }
}

private struct RecordLabel: View {
    var title: String
    var artist: String
    var speed: TurntableSpeed

    var body: some View {
        ZStack {
            Circle().fill(RadialGradient(colors: [Color(red: 0.78, green: 0.14, blue: 0.12), Color(red: 0.55, green: 0.06, blue: 0.05)],
                                         center: .center, startRadius: 10, endRadius: 80))
            Circle().stroke(Color(red: 0.95, green: 0.75, blue: 0.55).opacity(0.7), lineWidth: 0.8).padding(7)
            CurvedText(text: "REEL DECK RECORDS", radius: 56, fontSize: 8.5)
            Text("STEREO").font(.system(size: 6.5, weight: .bold)).tracking(1.5).foregroundStyle(.white.opacity(0.8))
                .offset(x: -42, y: -16).rotationEffect(.degrees(-12))
            Text(speed == .rpm45 ? "45 RPM" : "33⅓ RPM").font(.system(size: 6.5, weight: .bold)).foregroundStyle(.white.opacity(0.8))
                .offset(x: 44, y: 8).rotationEffect(.degrees(-12))
            VStack(spacing: 1) {
                Text(title.isEmpty ? "After Hours" : title)
                    .font(.system(size: 11, weight: .heavy))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text(artist.isEmpty ? " " : artist)
                    .font(.system(size: 7.5, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            .foregroundStyle(.white)
            .frame(width: 96)
            .offset(y: 26)
            .rotationEffect(.degrees(-12))
            Text("SIDE A").font(.system(size: 6.5, weight: .bold)).tracking(1.5).foregroundStyle(.white.opacity(0.8))
                .offset(x: -6, y: 54).rotationEffect(.degrees(-12))
            Circle().fill(RadialGradient(colors: [.white, Color(white: 0.55)], center: .topLeading, startRadius: 0, endRadius: 10))
                .frame(width: 14, height: 14)
        }
    }
}

/// Testo disposto lungo un arco, lettera per lettera.
private struct CurvedText: View {
    var text: String
    var radius: CGFloat
    var fontSize: CGFloat

    var body: some View {
        let letters = Array(text)
        let step = 9.5
        let start = -Double(letters.count - 1) * step / 2
        ZStack {
            ForEach(letters.indices, id: \.self) { i in
                Text(String(letters[i]))
                    .font(.system(size: fontSize, weight: .bold))
                    .foregroundStyle(.white.opacity(0.9))
                    .offset(y: -radius)
                    .rotationEffect(.degrees(start + Double(i) * step + 12))
            }
        }
    }
}

/// Riflesso del vinile: resta fermo mentre il disco gira.
private struct VinylSheen: View {
    var body: some View {
        Circle()
            .fill(AngularGradient(colors: [.clear, .white.opacity(0.12), .clear, .clear, .white.opacity(0.1), .clear, .clear],
                                  center: .center, angle: .degrees(20)))
            .mask(Circle().strokeBorder(lineWidth: 150).padding(8))
    }
}

private struct StrobeLight: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4)
                .fill(LinearGradient(colors: [Color(white: 0.9), Color(white: 0.6)], startPoint: .top, endPoint: .bottom))
                .frame(width: 30, height: 34)
            RoundedRectangle(cornerRadius: 3)
                .fill(RadialGradient(colors: [Color(red: 1, green: 0.85, blue: 0.5), Palette.ledAmber], center: .center, startRadius: 0, endRadius: 12))
                .frame(width: 16, height: 20)
                .shadow(color: Palette.ledAmber.opacity(0.9), radius: 10)
        }
        .rotationEffect(.degrees(-40))
    }
}

// MARK: Braccio

private struct ArmBase: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(AngularGradient(colors: [Color(white: 0.95), Color(white: 0.65), Color(white: 0.92), Color(white: 0.6), Color(white: 0.95)],
                                      center: .center))
                .frame(width: 104, height: 104)
                .shadow(color: .black.opacity(0.45), radius: 5, y: 4)
            Circle().fill(Color(white: 0.08)).frame(width: 60, height: 60)
            Circle()
                .fill(RadialGradient(colors: [Color(white: 0.95), Color(white: 0.55)], center: .topLeading, startRadius: 0, endRadius: 30))
                .frame(width: 42, height: 42)
        }
    }
}

/// Il braccio disegnato con il perno al centro del riquadro e la testina verso il basso.
private struct Tonearm: View {
    var body: some View {
        Canvas { context, size in
            let p = CGPoint(x: size.width / 2, y: size.height / 2)
            let length: CGFloat = 382
            // Contrappeso dietro al perno
            var weight = context
            weight.translateBy(x: p.x, y: p.y)
            let cw = CGRect(x: -15, y: -96, width: 30, height: 56)
            weight.fill(Path(roundedRect: cw, cornerRadius: 6), with: .linearGradient(
                Gradient(colors: [Color(white: 0.5), Color(white: 0.95), Color(white: 0.55)]),
                startPoint: CGPoint(x: -15, y: 0), endPoint: CGPoint(x: 15, y: 0)))
            for y in stride(from: -92.0, through: -44.0, by: 4.0) {
                weight.stroke(Path(CGRect(x: -15, y: y, width: 30, height: 0.1)), with: .color(.black.opacity(0.25)), lineWidth: 0.8)
            }
            // Asta
            var tube = Path()
            tube.move(to: CGPoint(x: p.x, y: p.y - 40))
            tube.addLine(to: CGPoint(x: p.x, y: p.y + length - 46))
            context.stroke(tube, with: .color(.black.opacity(0.25)), style: StrokeStyle(lineWidth: 9, lineCap: .round))
            context.stroke(tube, with: .linearGradient(Gradient(colors: [Color(white: 0.55), Color(white: 0.98), Color(white: 0.6)]),
                                                       startPoint: CGPoint(x: p.x - 4, y: 0), endPoint: CGPoint(x: p.x + 4, y: 0)),
                           style: StrokeStyle(lineWidth: 7, lineCap: .round))
            context.fill(Path(ellipseIn: CGRect(x: p.x - 11, y: p.y - 11, width: 22, height: 22)), with: .color(Color(white: 0.85)))
            context.fill(Path(ellipseIn: CGRect(x: p.x - 4, y: p.y - 4, width: 8, height: 8)), with: .color(Color(white: 0.35)))
            // Testina inclinata con la puntina
            var head = context
            head.translateBy(x: p.x, y: p.y + length - 46)
            head.rotate(by: .degrees(22))
            let shell = Path(roundedRect: CGRect(x: -10, y: -6, width: 20, height: 52), cornerRadius: 3)
            head.fill(shell, with: .linearGradient(Gradient(colors: [Color(white: 0.55), Color(white: 0.92), Color(white: 0.6)]),
                                                   startPoint: CGPoint(x: -10, y: 0), endPoint: CGPoint(x: 10, y: 0)))
            head.stroke(shell, with: .color(.black.opacity(0.35)), lineWidth: 0.8)
            head.fill(Path(roundedRect: CGRect(x: -7, y: 26, width: 14, height: 18), cornerRadius: 2), with: .color(Color(white: 0.12)))
            head.fill(Path(CGRect(x: 4, y: 28, width: 3, height: 6)), with: .color(Color(red: 0.85, green: 0.1, blue: 0.1)))
            // Levetta di sollevamento
            var lift = Path()
            lift.move(to: CGPoint(x: -10, y: 30))
            lift.addLine(to: CGPoint(x: -24, y: 42))
            head.stroke(lift, with: .color(Color(white: 0.85)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
        }
        .shadow(color: .black.opacity(0.5), radius: 4, x: 6, y: 8)
    }
}

/// Leva CUE: su = braccio sollevato.
private struct CueLever: View {
    var up: Bool
    var action: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            ZStack(alignment: up ? .top : .bottom) {
                Capsule().fill(Color(white: 0.12)).frame(width: 8, height: 62)
                RoundedRectangle(cornerRadius: 3)
                    .fill(LinearGradient(colors: [Color(white: 0.97), Color(white: 0.7)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 26, height: 12)
                    .shadow(color: .black.opacity(0.4), radius: 2, y: 2)
            }
            .frame(width: 28, height: 62)
            .animation(.easeInOut(duration: 0.25), value: up)
            VStack {
                Image(systemName: "arrowtriangle.up.fill").font(.system(size: 6))
                Spacer()
                Image(systemName: "arrowtriangle.down.fill").font(.system(size: 6))
            }
            .foregroundStyle(Color(white: 0.35))
            .frame(height: 50)
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: action)
    }
}
