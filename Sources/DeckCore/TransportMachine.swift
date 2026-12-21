public enum TransportState: Equatable, Sendable {
    case stopped, playing, paused, rewinding, fastForwarding

    public var isSearching: Bool { self == .rewinding || self == .fastForwarding }
}

public enum TransportCommand: Sendable {
    /// PLAY: avvia, oppure mette in pausa se sta già suonando.
    case play
    case stop
    /// REW e F.FWD restano attivi finché il tasto è premuto.
    case rewind, fastForward
    /// Rilascio di REW o F.FWD.
    case release
    case skip
}

/// Stato dei tasti di trasporto.
public struct TransportMachine: Sendable {
    public private(set) var state: TransportState = .stopped
    private var beforeSearch: TransportState = .stopped

    public init() {}

    public mutating func handle(_ command: TransportCommand) {
        switch command {
        case .play:
            state = state == .playing ? .paused : .playing
        case .stop:
            state = .stopped
        case .rewind, .fastForward:
            if !state.isSearching { beforeSearch = state }
            state = command == .rewind ? .rewinding : .fastForwarding
        case .release:
            if state.isSearching { state = beforeSearch }
        case .skip:
            break
        }
    }

    /// Imposta lo stato da fuori, per esempio quando Spotify viene messo in pausa dalla sua app.
    public mutating func sync(to newState: TransportState) {
        state = newState
    }
}
