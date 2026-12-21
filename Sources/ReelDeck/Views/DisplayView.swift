import DeckCore
import SwiftUI

/// Display arancione a tre righe: traccia e stato, titolo che scorre, artista e tempo restante.
struct DisplayView: View {
    @ObservedObject var deck: DeckController

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(LinearGradient(colors: [Color(white: 0.55), Color(white: 0.85)], startPoint: .top, endPoint: .bottom))
            RoundedRectangle(cornerRadius: 6)
                .fill(Color(red: 0.03, green: 0.025, blue: 0.02))
                .padding(3)
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(trackLabel)
                    Spacer()
                    Text(stateLabel)
                }
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(Palette.vfd)

                Text(Marquee.window(headline, width: 18, step: deck.marqueeStep))
                    .font(.system(size: 18, weight: .heavy, design: .monospaced))
                    .foregroundStyle(Palette.vfd)
                    .lineLimit(1)
                    .fixedSize()

                HStack {
                    Text(String(deck.artist.uppercased().prefix(20)))
                    Spacer()
                    Text(TimeFormat.remaining(position: deck.position, duration: deck.duration))
                }
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(Palette.vfdDim)
            }
            .shadow(color: Palette.vfd.opacity(0.85), radius: 3)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .clipped()
            // Vetro
            RoundedRectangle(cornerRadius: 6)
                .fill(LinearGradient(colors: [.white.opacity(0.07), .clear], startPoint: .top, endPoint: .center))
                .padding(3)
                .allowsHitTesting(false)
        }
    }

    private var headline: String {
        if let message = deck.message { return message }
        return deck.title.uppercased()
    }

    private var trackLabel: String {
        switch deck.source {
        case .local:
            guard deck.trackCount > 0 else { return "TRK --/--" }
            return String(format: "TRK %02d/%02d", deck.trackIndex + 1, deck.trackCount)
        default:
            return deck.source.label
        }
    }

    private var stateLabel: String {
        let play = deck.mode == .vinyl ? (deck.speed == .rpm45 ? "PLAY 45" : "PLAY 33") : "PLAY ▶"
        return switch deck.transport {
        case .playing: play
        case .paused: "PAUSE ❚❚"
        case .stopped: deck.isLoaded ? "STOP ■" : "NO TAPE"
        case .rewinding: "REW ◀◀"
        case .fastForwarding: "F.FWD ▶▶"
        }
    }
}
