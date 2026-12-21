import AppKit
import DeckCore

/// Il brano in riproduzione in un'app esterna.
struct ExternalTrack: Equatable {
    var title: String
    var artist: String
    /// Secondi; 0 se non nota.
    var duration: Double
    var position: Double
    var isPlaying: Bool
}

/// Un'app musicale comandata dal deck.
@MainActor
protocol ExternalPlayer: AnyObject {
    var kind: SourceKind { get }
    /// Identificativo dell'app, usato anche per ascoltarne l'audio.
    var bundleID: String { get }
    /// Stato attuale; nil se l'app non ha un brano caricato.
    func refresh() throws -> ExternalTrack?
    func playPause() throws
    func pause() throws
    func next() throws
    func previous() throws
    func seek(by seconds: Double) throws
}

extension ExternalPlayer {
    var isRunning: Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).isEmpty
    }

    func requireRunning() throws {
        guard isRunning else { throw SourceError.appNotRunning(kind) }
    }
}

@MainActor
enum ExternalPlayers {
    static func make(_ kind: SourceKind) -> ExternalPlayer? {
        switch kind {
        case .local: nil
        case .spotify: ScriptedPlayer(kind: .spotify)
        case .music: ScriptedPlayer(kind: .music)
        case .amazon: AmazonPlayer()
        }
    }
}

extension ScriptedPlayer {
    /// Volume dell'app, 0…1 (Spotify e Musica accettano 0…100).
    func setVolume(_ fraction: Double) throws {
        let percent = Int((max(0, min(1, fraction)) * 100).rounded())
        try setSoundVolume(percent)
    }
}
