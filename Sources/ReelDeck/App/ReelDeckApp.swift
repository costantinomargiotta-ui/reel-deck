import SwiftUI
import AppKit

@main
struct ReelDeckApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var deck = DeckController()

    var body: some Scene {
        Window("Reel Deck", id: "deck") {
            DeckView(deck: deck)
                .preferredColorScheme(.dark)
        }
        .windowResizability(.contentMinSize)
        .defaultSize(DeckView.windowSize)
        .windowStyle(.hiddenTitleBar)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Carica…") { deck.showSourcePicker = true }
                    .keyboardShortcut("o")
            }
            CommandMenu("Deck") {
                Button("Play / Pausa") { deck.command(.play) }
                    .keyboardShortcut(.space, modifiers: [])
                Button("Stop") { deck.command(.stop) }
                    .keyboardShortcut(".", modifiers: .command)
                Button("Brano successivo") { deck.command(.skip) }
                    .keyboardShortcut(.rightArrow, modifiers: .command)
                Divider()
                Button("Bobine") { deck.mode = .reel }.keyboardShortcut("1")
                Button("Cassetta") { deck.mode = .cassette }.keyboardShortcut("2")
                Button("Giradischi") { deck.mode = .vinyl }.keyboardShortcut("3")
            }
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Avviata da `swift run` l'app non ha un pacchetto .app: la rendiamo comunque un'app normale.
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
