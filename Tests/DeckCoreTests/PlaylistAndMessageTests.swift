import XCTest
@testable import DeckCore

final class PlaylistAndMessageTests: XCTestCase {
    func testFilter() {
        XCTAssertEqual(PlaylistFilter.audioFiles([URL(fileURLWithPath: "/a/note.txt")]), [])
        XCTAssertEqual(PlaylistFilter.audioFiles([]), [])
        let urls = ["/m/b.MP3", "/m/a.wav", "/m/cover.jpg", "/m/c.flac", "/m/.nascosto.mp3"].map { URL(fileURLWithPath: $0) }
        XCTAssertEqual(PlaylistFilter.audioFiles(urls).map(\.lastPathComponent), ["a.wav", "b.MP3", "c.flac"])
    }

    func testMessages() {
        XCTAssertEqual(SourceMessage.text(for: .appNotRunning(.spotify)), "SPOTIFY NON ATTIVO")
        XCTAssertEqual(SourceMessage.text(for: .appNotRunning(.music)), "MUSICA NON ATTIVA")
        XCTAssertEqual(SourceMessage.text(for: .appNotRunning(.amazon)), "AMAZON MUSIC NON ATTIVO")
        XCTAssertEqual(SourceMessage.text(for: .permissionDenied), "PERMESSO NEGATO")
        XCTAssertEqual(SourceMessage.text(for: .emptyFolder), "NESSUN BRANO")
        XCTAssertEqual(SourceMessage.text(for: .unsupported), "FORMATO NON SUPPORTATO")
        XCTAssertEqual(SourceMessage.text(for: .noAudioOutput), "NESSUNA USCITA AUDIO")
    }
}
