import AppKit
import DeckCore
import SwiftUI

/// La finestra intera: faccia superiore secondo la modalità, plancia sotto.
struct DeckView: View {
    @ObservedObject var deck: DeckController

    private static let deckSize = CGSize(width: 900, height: 1000)

    /// Misura della finestra quando si esce dallo schermo pieno: intera, o ridotta se lo schermo è piccolo.
    @MainActor static var windowSize: CGSize {
        guard let available = NSScreen.main?.visibleFrame.size else { return deckSize }
        let titleBar = 32.0
        let scale = WindowFit.scale(width: deckSize.width, height: deckSize.height,
                                    availableWidth: available.width, availableHeight: available.height - titleBar)
        return CGSize(width: deckSize.width * scale, height: deckSize.height * scale)
    }

    var body: some View {
        GeometryReader { geo in
            let scale = WindowFit.scale(width: Self.deckSize.width, height: Self.deckSize.height,
                                        availableWidth: geo.size.width, availableHeight: geo.size.height,
                                        maximum: .infinity)
            deckBody
                .scaleEffect(scale)
                .frame(width: geo.size.width, height: geo.size.height)
        }
        .frame(minWidth: 450, minHeight: 500)
        .background(Color(white: 0.11).ignoresSafeArea())
        .background(FullScreenOnOpen())
        .sheet(isPresented: $deck.showSourcePicker) {
            SourcePicker(deck: deck)
        }
    }

    private var deckBody: some View {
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
        .frame(width: Self.deckSize.width, height: Self.deckSize.height)
    }
}

/// Porta la finestra a schermo pieno la prima volta che compare. Poi l'utente può uscirne quando vuole.
private struct FullScreenOnOpen: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView { OpeningView() }
    func updateNSView(_ view: NSView, context: Context) {}

    private final class OpeningView: NSView {
        private var done = false

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window, !done else { return }
            done = true
            window.collectionBehavior.insert(.fullScreenPrimary)
            // Al giro successivo: la finestra deve essere già sullo schermo.
            DispatchQueue.main.async {
                if !window.styleMask.contains(.fullScreen) { window.toggleFullScreen(nil) }
            }
        }
    }
}
