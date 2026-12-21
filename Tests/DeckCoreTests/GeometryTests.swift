import XCTest
@testable import DeckCore

final class GeometryTests: XCTestCase {
    func testTapeRadii() {
        let g = TapeGeometry(hub: 20, full: 100)
        XCTAssertEqual(g.radii(progress: 0).supply, 100, accuracy: 0.001)
        XCTAssertEqual(g.radii(progress: 0).takeUp, 20, accuracy: 0.001)
        XCTAssertEqual(g.radii(progress: 1).supply, 20, accuracy: 0.001)
        XCTAssertEqual(g.radii(progress: .nan).takeUp, 20, accuracy: 0.001)
        XCTAssertEqual(g.radii(progress: 7).takeUp, 100, accuracy: 0.001)
        XCTAssertEqual(g.radii(progress: -1).supply, 100, accuracy: 0.001)
        // A metà nastro le due bobine hanno la stessa quantità di nastro.
        let half = g.radii(progress: 0.5)
        XCTAssertEqual(half.supply, half.takeUp, accuracy: 0.001)
    }

    func testTonearm() {
        XCTAssertEqual(TonearmGeometry.angle(progress: 0.5, onRecord: false), TonearmGeometry.rest)
        XCTAssertEqual(TonearmGeometry.angle(progress: 0, onRecord: true), 18)
        XCTAssertEqual(TonearmGeometry.angle(progress: 0.5, onRecord: true), 28)
        XCTAssertEqual(TonearmGeometry.angle(progress: .infinity, onRecord: true), 38)
        XCTAssertEqual(TonearmGeometry.angle(progress: .nan, onRecord: true), 18)
    }

    func testProgress() {
        XCTAssertEqual(Progress.of(position: 30, duration: 60), 0.5)
        XCTAssertEqual(Progress.of(position: 30, duration: 0), 0)
        XCTAssertEqual(Progress.of(position: 90, duration: 60), 1)
        XCTAssertEqual(Progress.of(position: .nan, duration: 60), 0)
    }
}
