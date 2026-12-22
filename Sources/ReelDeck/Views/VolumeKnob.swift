import SwiftUI

/// Manopola del volume 0…10: si gira trascinando in su o in giù, o con la rotella del mouse.
struct VolumeKnob: View {
    @Binding var value: Double
    @State private var dragStart: Double?

    private static let range = 270.0

    var body: some View {
        VStack(spacing: -14) {
            ZStack {
                scale
                knob
                    .rotationEffect(.degrees(-Self.range / 2 + value / 10 * Self.range))
                    .frame(width: 96, height: 96)
            }
            .frame(width: 170, height: 150)
            .contentShape(Circle())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { drag in
                    if dragStart == nil { dragStart = value }
                    let delta = (-drag.translation.height + drag.translation.width) / 140 * 10
                    value = max(0, min(10, (dragStart ?? value) + delta))
                }
                .onEnded { _ in dragStart = nil })
            Text("VOLUME").engraved(11, tracking: 3)
        }
    }

    private var scale: some View {
        Canvas { context, size in
            Self.drawScale(in: &context, size: size)
        }
    }

    private static func drawScale(in context: inout GraphicsContext, size: CGSize) {
        let c = CGPoint(x: size.width / 2, y: size.height / 2 + 4)
        let ink = GraphicsContext.Shading.color(Color(white: 0.2))
        for i in 0...50 {
            let major = i % 5 == 0
            let a = (-range / 2 + Double(i) / 50 * range) * .pi / 180
            let r1: CGFloat = 54, r2: CGFloat = major ? 63 : 58
            var p = Path()
            p.move(to: c.offset(radius: r1, angleFromTop: a))
            p.addLine(to: c.offset(radius: r2, angleFromTop: a))
            context.stroke(p, with: ink, lineWidth: major ? 1.6 : 0.8)
            if i % 5 == 0 {
                let label = Text("\(i / 5)").font(.system(size: 9, weight: .semibold)).foregroundColor(Color(white: 0.25))
                context.draw(label, at: c.offset(radius: 72, angleFromTop: a))
            }
        }
    }

    private var knob: some View {
        ZStack {
            // Ghiera zigrinata
            Circle().fill(Color(white: 0.12))
            ForEach(0..<72, id: \.self) { i in
                Rectangle()
                    .fill(Color(white: i % 2 == 0 ? 0.35 : 0.05))
                    .frame(width: 2, height: 9)
                    .offset(y: -43)
                    .rotationEffect(.degrees(Double(i) * 5))
            }
            // Cappello d'alluminio
            Circle()
                .fill(AngularGradient(colors: [Color(white: 0.95), Color(white: 0.6), Color(white: 0.9), Color(white: 0.55),
                                               Color(white: 0.95), Color(white: 0.6), Color(white: 0.9), Color(white: 0.55), Color(white: 0.95)],
                                      center: .center))
                .padding(12)
                .shadow(color: .black.opacity(0.5), radius: 2, y: 2)
            Circle()
                .fill(RadialGradient(colors: [.white.opacity(0.5), .clear], center: UnitPoint(x: 0.35, y: 0.3), startRadius: 0, endRadius: 40))
                .padding(12)
            // Indice rosso
            Capsule()
                .fill(Color(red: 0.85, green: 0.1, blue: 0.08))
                .frame(width: 3.5, height: 16)
                .offset(y: -38)
        }
    }
}
