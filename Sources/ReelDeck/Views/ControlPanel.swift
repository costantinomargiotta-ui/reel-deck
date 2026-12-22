import DeckCore
import SwiftUI

/// La plancia inferiore, uguale nelle tre modalità.
struct ControlPanel: View {
    @ObservedObject var deck: DeckController

    var body: some View {
        MetalPlate {
            ZStack {
                VUMeterView(channel: "L", needle: deck.needles.left)
                    .frame(width: 266, height: 178)
                    .position(x: 166, y: 106)
                VUMeterView(channel: "R", needle: deck.needles.right)
                    .frame(width: 266, height: 178)
                    .position(x: 714, y: 106)
                DisplayView(deck: deck)
                    .frame(width: 240, height: 92)
                    .position(x: 440, y: 66)
                FlipCounterView(seconds: deck.position, label: deck.mode == .vinyl ? "PLAY TIME" : "TAPE TIME")
                    .position(x: 440, y: 158)

                HStack(alignment: .top, spacing: 20) {
                    if deck.mode == .vinyl {
                        LeverSwitch(label: "WARM", isOn: $deck.warmOn, onToggle: deck.leverMoved)
                    } else {
                        LeverSwitch(label: "TAPE", isOn: $deck.tapeOn, onToggle: deck.leverMoved)
                    }
                    LeverSwitch(label: "MECH", isOn: $deck.mechOn, onToggle: deck.leverMoved)
                    LoadButton(label: deck.mode == .cassette ? "EJECT" : "LOAD") {
                        deck.showSourcePicker = true
                    }
                }
                .position(x: 118, y: 280)

                TransportBar(deck: deck)
                    .position(x: 452, y: 278)

                VolumeKnob(value: $deck.volume)
                    .position(x: 790, y: 278)

                Text(modelLine)
                    .engraved(8.5, tracking: 3)
                    .position(x: 440, y: 344)
            }
        }
    }

    private var modelLine: String {
        switch deck.mode {
        case .reel: "RD-1 STUDIO MASTER  ·  2-TRACK STEREO  ·  ¼ INCH  ·  7½ IPS"
        case .cassette: "CD-1  ·  3-HEAD STEREO CASSETTE  ·  METAL READY  ·  1⅞ IPS"
        case .vinyl: "TD-1  ·  DIRECT DRIVE  ·  QUARTZ LOCK  ·  33⅓ / 45 RPM"
        }
    }
}

/// Tasto rotondo LOAD / EJECT.
struct LoadButton: View {
    var label: String
    var action: () -> Void
    @State private var pressed = false

    var body: some View {
        VStack(spacing: 8) {
            Text(label).engraved(11)
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [Color(white: 0.55), Color(white: 0.95)], startPoint: .top, endPoint: .bottom))
                Circle()
                    .fill(LinearGradient(colors: pressed ? [Color(white: 0.75), Color(white: 0.9)] : [Color(white: 0.98), Color(white: 0.78)],
                                         startPoint: .top, endPoint: .bottom))
                    .padding(5)
                Circle().strokeBorder(Color(white: 0.25), lineWidth: 2.5).padding(5)
                Image(systemName: "eject.fill")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color(white: 0.25))
            }
            .frame(width: 46, height: 46)
            .shadow(color: .black.opacity(pressed ? 0.2 : 0.45), radius: pressed ? 1 : 3, y: pressed ? 1 : 3)
            .offset(y: 8)
            .contentShape(Circle())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { _ in pressed = true }
                .onEnded { _ in
                    pressed = false
                    action()
                })
        }
    }
}
