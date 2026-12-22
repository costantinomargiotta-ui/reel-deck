public enum SourceError: Error, Equatable, Sendable {
    case appNotRunning(SourceKind)
    case permissionDenied
    case emptyFolder
    case unsupported
    case noAudioOutput
}

/// Testi mostrati sul display al posto del titolo quando qualcosa non va.
public enum SourceMessage {
    public static func text(for error: SourceError) -> String {
        switch error {
        case .appNotRunning(.spotify): "SPOTIFY NON ATTIVO"
        case .appNotRunning(.music): "MUSICA NON ATTIVA"
        case .appNotRunning(.amazon): "AMAZON MUSIC NON ATTIVO"
        case .appNotRunning(.local): "NESSUN BRANO"
        case .permissionDenied: "PERMESSO NEGATO"
        case .emptyFolder: "NESSUN BRANO"
        case .unsupported: "FORMATO NON SUPPORTATO"
        case .noAudioOutput: "NESSUNA USCITA AUDIO"
        }
    }
}
