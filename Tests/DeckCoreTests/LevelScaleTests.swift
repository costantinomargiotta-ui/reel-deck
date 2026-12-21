import XCTest
@testable import DeckCore

final class LevelScaleTests: XCTestCase {
    func testScale() {
        XCTAssertEqual(LevelScale.needle(rms: 0), 0)
        XCTAssertEqual(LevelScale.needle(rms: .nan), 0)
        // 0 VU corrisponde a -18 dBFS RMS e sta a 20/23 della scala (-20…+3).
        let zeroVU = Float(pow(10.0, -18.0 / 20.0))
        XCTAssertEqual(LevelScale.needle(rms: zeroVU), 20.0 / 23.0, accuracy: 0.001)
        XCTAssertEqual(LevelScale.needle(rms: 1), 1)
        XCTAssertEqual(LevelScale.needle(rms: 0.0001), 0)
    }

    func testPeak() {
        XCTAssertTrue(LevelScale.isPeak(needle: 0.95))
        XCTAssertFalse(LevelScale.isPeak(needle: 0.8))
    }
}
