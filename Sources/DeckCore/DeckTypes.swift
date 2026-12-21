/// Le tre facce del deck, scelte con il selettore REEL / CASSETTE / VINYL.
public enum DeckMode: String, CaseIterable, Sendable {
    case reel, cassette, vinyl

    public var label: String {
        switch self {
        case .reel: "REEL"
        case .cassette: "CASSETTE"
        case .vinyl: "VINYL"
        }
    }
}

/// Tipo di nastro della cassetta.
public enum TapeType: String, CaseIterable, Sendable {
    case normal, chrome, metal
}

public enum TurntableSpeed: Sendable {
    case rpm33, rpm45

    /// Giri al minuto reali del piatto.
    public var rpm: Double { self == .rpm33 ? 100.0 / 3.0 : 45 }
}

/// Da dove arriva la musica.
public enum SourceKind: String, CaseIterable, Sendable {
    case local, spotify, music, amazon

    public var label: String {
        switch self {
        case .local: "CARTELLA DI BRANI"
        case .spotify: "SPOTIFY"
        case .music: "MUSICA"
        case .amazon: "AMAZON MUSIC"
        }
    }
}
