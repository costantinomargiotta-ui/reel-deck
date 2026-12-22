import AppKit
import DeckCore
import SwiftUI

/// La finestra intera: faccia superiore secondo la modalità, plancia sotto.
struct DeckView: View {
    @ObservedObject var deck: DeckController

    /// Calcolata una volta all'avvio: la finestra resta a misura fissa.
    @MainActor private static let scale: CGFloat = {
        guard let available = NSScreen.main?.visibleFrame.size else { return 1 }
        let titleBar = 32.0
        return WindowFit.scale(width: 900, height: 1000,
                               availableWidth: available.width, availableHeight: available.height - titleBar)
    }()

    var body: some View {
        VStack(spacing: 12) {
            MetalPlate {
                ZStack {
                    switch deck.mode {
                    case .reel: ReelDeckView(deck: deck).transition(.opacity)
                    case .cassette: CassetteDeckView(deck: deck).transition(.opacity)
                    case .vinyl: TurntableView(deck: deck).transition(.opacity)
                    }
                }
                .animation(.easeInOut(duration: 0.35), value: deck.mode)
            }
            .frame(width: 880, height: 610)

            ControlPanel(deck: deck)
                .frame(width: 880, height: 360)
        }
        .padding(10)
        .frame(width: 900, height: 1000)
        .background(Color(white: 0.11))
        .scaleEffect(Self.scale)
        .frame(width: 900 * Self.scale, height: 1000 * Self.scale)
        .sheet(isPresented: $deck.showSourcePicker) {
            SourcePicker(deck: deck)
        }
    }
}
