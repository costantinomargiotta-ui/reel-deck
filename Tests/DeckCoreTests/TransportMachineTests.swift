import XCTest
@testable import DeckCore

final class TransportMachineTests: XCTestCase {
    func testPlayStop() {
        var m = TransportMachine()
        XCTAssertEqual(m.state, .stopped)
        m.handle(.play); XCTAssertEqual(m.state, .playing)
        m.handle(.play); XCTAssertEqual(m.state, .paused)
        m.handle(.play); XCTAssertEqual(m.state, .playing)
        m.handle(.stop); XCTAssertEqual(m.state, .stopped)
    }

    func testSearchReturnsToPreviousState() {
        var m = TransportMachine()
        m.handle(.play)
        m.handle(.fastForward); XCTAssertEqual(m.state, .fastForwarding)
        m.handle(.release); XCTAssertEqual(m.state, .playing)
        m.handle(.stop)
        m.handle(.rewind); XCTAssertEqual(m.state, .rewinding)
        m.handle(.release); XCTAssertEqual(m.state, .stopped)
    }

    func testReleaseAndSkipWithoutSearchChangeNothing() {
        var m = TransportMachine()
        m.handle(.play)
        m.handle(.release); XCTAssertEqual(m.state, .playing)
        m.handle(.skip); XCTAssertEqual(m.state, .playing)
    }
}
