import AppKit
import DeckCore

/// Spotify e Musica si comandano con AppleScript.
@MainActor
final class ScriptedPlayer: ExternalPlayer {
    let kind: SourceKind
    let bundleID: String
    /// Spotify indica la durata in millisecondi, Musica in secondi.
    private let durationScale: Double
    private var cache: [String: NSAppleScript] = [:]

    init(kind: SourceKind) {
        precondition(kind == .spotify || kind == .music)
        self.kind = kind
        bundleID = kind == .spotify ? "com.spotify.client" : "com.apple.Music"
        durationScale = kind == .spotify ? 1000 : 1
    }

    func refresh() throws -> ExternalTrack? {
        try requireRunning()
        let source = """
        tell application id "\(bundleID)"
            if player state is stopped then return "STOPPED"
            set t to current track
            -- Lo stato va confrontato qui: convertito in testo può diventare un codice, non "playing".
            set s to "paused"
            if player state is playing then set s to "playing"
            return (name of t as text) & linefeed & (artist of t as text) & linefeed & (duration of t as text) & linefeed & (player position as text) & linefeed & s
        end tell
        """
        let result = try run(source)
        if result == "STOPPED" { return nil }
        let parts = result.components(separatedBy: "\n")
        guard parts.count >= 5 else { return nil }
        return ExternalTrack(
            title: parts[0],
            artist: parts[1],
            duration: Self.number(parts[2]) / durationScale,
            position: Self.number(parts[3]),
            isPlaying: parts[4].trimmingCharacters(in: .whitespaces) == "playing"
        )
    }

    func playPause() throws { try command("playpause") }
    func pause() throws { try command("pause") }
    func next() throws { try command("next track") }
    func previous() throws { try command("previous track") }

    func seek(by seconds: Double) throws {
        let delta = String(format: "%.1f", locale: Locale(identifier: "en_US_POSIX"), seconds)
        try command("set player position to (player position + (\(delta)))")
    }

    func setSoundVolume(_ percent: Int) throws {
        try command("set sound volume to \(percent)")
    }

    private func command(_ verb: String) throws {
        try requireRunning()
        _ = try run("tell application id \"\(bundleID)\" to \(verb)")
    }

    private func run(_ source: String) throws -> String {
        let script: NSAppleScript
        if let cached = cache[source] {
            script = cached
        } else {
            guard let made = NSAppleScript(source: source) else { throw SourceError.unsupported }
            cache[source] = made
            script = made
        }
        var error: NSDictionary?
        let output = script.executeAndReturnError(&error)
        if let error {
            let code = (error[NSAppleScript.errorNumber] as? Int) ?? 0
            // -1743: l'utente non ha concesso il permesso Automazione. -600: l'app non è in esecuzione.
            if code == -1743 || code == -1744 { throw SourceError.permissionDenied }
            if code == -600 || code == -609 { throw SourceError.appNotRunning(kind) }
            throw SourceError.unsupported
        }
        return output.stringValue ?? ""
    }

    /// AppleScript scrive i numeri secondo la lingua del sistema: "12,5" in italiano.
    static func number(_ text: String) -> Double {
        Double(text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")) ?? 0
    }
}
