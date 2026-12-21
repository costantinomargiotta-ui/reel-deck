import DeckCore
import SwiftUI

/// Il foglio che si apre con LOAD / EJECT: da dove arriva la musica.
struct SourcePicker: View {
    @ObservedObject var deck: DeckController

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("CARICA")
                .font(.system(size: 13, weight: .heavy))
                .tracking(4)
            choice(.local, symbol: "folder.fill",
                   detail: "Una cartella di brani sul Mac, per esempio quelli scaricati da Suno. Effetti analogici attivi.")
            choice(.spotify, symbol: "dot.radiowaves.left.and.right",
                   detail: "Comanda l'app Spotify già aperta. Il suono esce da Spotify.")
            choice(.music, symbol: "music.note",
                   detail: "Comanda l'app Musica di Apple già aperta.")
            choice(.amazon, symbol: "music.note.list",
                   detail: "Comanda l'app Amazon Music già aperta con i tasti multimediali. Titolo non disponibile.")
            Divider()
            HStack {
                Button(role: .destructive) { deck.eject() } label: {
                    Label("Espelli", systemImage: "eject.fill")
                }
                .disabled(!deck.isLoaded)
                Spacer()
                Button("Annulla") { deck.showSourcePicker = false }
                    .keyboardShortcut(.cancelAction)
            }
        }
        .padding(22)
        .frame(width: 430)
    }

    private func choice(_ kind: SourceKind, symbol: String, detail: String) -> some View {
        Button {
            deck.select(kind)
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 18))
                    .frame(width: 26)
                VStack(alignment: .leading, spacing: 3) {
                    Text(kind.label).font(.system(size: 12, weight: .bold)).tracking(2)
                    Text(detail).font(.system(size: 11)).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                if deck.source == kind, deck.isLoaded {
                    Image(systemName: "checkmark").foregroundStyle(.green)
                }
            }
            .padding(10)
            .contentShape(Rectangle())
            .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.05)))
        }
        .buttonStyle(.plain)
    }
}
