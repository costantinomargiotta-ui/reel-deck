import DeckCore
import SwiftUI

/// I cinque tasti di trasporto con le spie sopra REW, PLAY e F.FWD.
struct TransportBar: View {
    @ObservedObject var deck: DeckController

    private struct Key: Identifiable {
        let id: String
        let symbol: String
        let holds: Bool
        let command: TransportCommand
    }

    private let keys = [
        Key(id: "REW", symbol: "backward.fill", holds: true, command: .rewind),
        Key(id: "PLAY", symbol: "play.fill", holds: false, command: .play),
        Key(id: "STOP", symbol: "stop.fill", holds: false, command: .stop),
        Key(id: "F.FWD", symbol: "forward.fill", holds: true, command: .fastForward),
        Key(id: "SKIP", symbol: "forward.end.fill", holds: false, command: .skip),
    ]

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                ForEach(keys) { key in
                    led(for: key).frame(width: 76)
                }
            }
            HStack(spacing: 8) {
                ForEach(keys) { key in
                    TransportKey(symbol: key.symbol, latched: isLatched(key), holds: key.holds) { pressed in
                        if key.holds {
                            deck.command(pressed ? key.command : .release)
                        } else if pressed {
                            deck.command(key.command)
                        }
                    }
                }
            }
            .padding(7)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color(white: 0.13)))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.5), lineWidth: 0.6).offset(y: 1))
            HStack(spacing: 8) {
                ForEach(keys) { key in
                    Text(key.id).engraved(10, tracking: 2).frame(width: 76)
                }
            }
            .padding(.top, 2)
        }
    }

    @ViewBuilder
    private func led(for key: Key) -> some View {
        switch key.id {
        case "REW": LED(color: Palette.ledAmber, on: deck.transport == .rewinding, size: 8)
        case "PLAY": LED(color: Palette.ledGreen, on: deck.transport == .playing, size: 9)
        case "F.FWD": LED(color: Palette.ledAmber, on: deck.transport == .fastForwarding, size: 8)
        default: Color.clear.frame(height: 9)
        }
    }

    private func isLatched(_ key: Key) -> Bool {
        switch key.command {
        case .play: deck.transport == .playing
        case .rewind: deck.transport == .rewinding
        case .fastForward: deck.transport == .fastForwarding
        default: false
        }
    }
}

/// Tasto meccanico: si abbassa quando è premuto o agganciato.
struct TransportKey: View {
    var symbol: String
    var latched: Bool
    var holds: Bool
    var action: (Bool) -> Void

    @State private var pressed = false

    var body: some View {
        let down = pressed || latched
        ZStack {
            RoundedRectangle(cornerRadius: 6)
                .fill(LinearGradient(colors: down ? [Color(white: 0.72), Color(white: 0.82)] : [Color(white: 0.98), Color(white: 0.78)],
                                     startPoint: .top, endPoint: .bottom))
            RoundedRectangle(cornerRadius: 6)
                .strokeBorder(LinearGradient(colors: [.white, Color(white: 0.5)], startPoint: .top, endPoint: .bottom), lineWidth: 1)
            Image(systemName: symbol)
                .font(.system(size: 20, weight: .black))
                .foregroundStyle(Color(white: down ? 0.28 : 0.2))
        }
        .frame(width: 76, height: 56)
        .offset(y: down ? 2 : 0)
        .shadow(color: .black.opacity(down ? 0.2 : 0.55), radius: down ? 1 : 3, y: down ? 1 : 4)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged { _ in
                if !pressed {
                    pressed = true
                    action(true)
                }
            }
            .onEnded { _ in
                pressed = false
                if holds { action(false) }
            })
        .animation(.easeOut(duration: 0.06), value: down)
    }
}
