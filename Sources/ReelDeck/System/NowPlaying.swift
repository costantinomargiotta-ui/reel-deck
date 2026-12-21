import MediaPlayer

/// Collega i tasti multimediali della tastiera e il Centro di controllo ai brani locali.
/// Con Spotify o Amazon si disattiva, così i tasti arrivano alle loro app.
@MainActor
final class NowPlaying {
    struct Handlers {
        var toggle: () -> Void
        var play: () -> Void
        var pause: () -> Void
        var next: () -> Void
        var previous: () -> Void
        var seek: (Double) -> Void
    }

    private var handlers: Handlers?
    private(set) var isActive = false

    func activate(_ handlers: Handlers) {
        self.handlers = handlers
        guard !isActive else { return }
        isActive = true
        let center = MPRemoteCommandCenter.shared()
        center.togglePlayPauseCommand.addTarget { [weak self] _ in self?.run { $0.toggle() } ?? .commandFailed }
        center.playCommand.addTarget { [weak self] _ in self?.run { $0.play() } ?? .commandFailed }
        center.pauseCommand.addTarget { [weak self] _ in self?.run { $0.pause() } ?? .commandFailed }
        center.nextTrackCommand.addTarget { [weak self] _ in self?.run { $0.next() } ?? .commandFailed }
        center.previousTrackCommand.addTarget { [weak self] _ in self?.run { $0.previous() } ?? .commandFailed }
        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let event = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            return self?.run { $0.seek(event.positionTime) } ?? .commandFailed
        }
        for command in commands { command.isEnabled = true }
    }

    func deactivate() {
        guard isActive else { return }
        isActive = false
        for command in commands {
            command.removeTarget(nil)
            command.isEnabled = false
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        MPNowPlayingInfoCenter.default().playbackState = .stopped
    }

    func update(title: String, artist: String, duration: Double, position: Double, playing: Bool) {
        guard isActive else { return }
        let center = MPNowPlayingInfoCenter.default()
        center.nowPlayingInfo = [
            MPMediaItemPropertyTitle: title,
            MPMediaItemPropertyArtist: artist,
            MPMediaItemPropertyPlaybackDuration: duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: position,
            MPNowPlayingInfoPropertyPlaybackRate: playing ? 1.0 : 0.0,
        ]
        center.playbackState = playing ? .playing : .paused
    }

    private var commands: [MPRemoteCommand] {
        let c = MPRemoteCommandCenter.shared()
        return [c.togglePlayPauseCommand, c.playCommand, c.pauseCommand, c.nextTrackCommand,
                c.previousTrackCommand, c.changePlaybackPositionCommand]
    }

    private func run(_ action: (Handlers) -> Void) -> MPRemoteCommandHandlerStatus {
        guard let handlers else { return .commandFailed }
        action(handlers)
        return .success
    }
}
