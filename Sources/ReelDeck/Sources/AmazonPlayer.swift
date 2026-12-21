import AppKit
import DeckCore

/// Amazon Music non si lascia comandare da altre app: usiamo i tasti multimediali di sistema.
/// Titolo e artista non sono leggibili, quindi il display mostra il nome della sorgente.
@MainActor
final class AmazonPlayer: ExternalPlayer {
    let kind: SourceKind = .amazon
    let bundleID = "com.amazon.music"
    /// Stato presunto: i tasti multimediali non dicono se il brano suona o è in pausa.
    private var assumedPlaying = false

    var isRunningAnyName: Bool {
        isRunning || NSWorkspace.shared.runningApplications.contains { $0.localizedName == "Amazon Music" }
    }

    func refresh() throws -> ExternalTrack? {
        guard isRunningAnyName else { throw SourceError.appNotRunning(.amazon) }
        return ExternalTrack(title: "AMAZON MUSIC", artist: "", duration: 0, position: 0, isPlaying: assumedPlaying)
    }

    func playPause() throws {
        try send(MediaKeys.play)
        assumedPlaying.toggle()
    }

    func pause() throws {
        if assumedPlaying { try playPause() }
    }

    func next() throws { try send(MediaKeys.next) }
    func previous() throws { try send(MediaKeys.previous) }

    func seek(by seconds: Double) throws {
        try send(seconds < 0 ? MediaKeys.rewind : MediaKeys.fast)
    }

    private func send(_ key: Int32) throws {
        guard isRunningAnyName else { throw SourceError.appNotRunning(.amazon) }
        guard MediaKeys.isAllowed else {
            MediaKeys.requestPermission()
            throw SourceError.permissionDenied
        }
        MediaKeys.send(key)
    }
}
