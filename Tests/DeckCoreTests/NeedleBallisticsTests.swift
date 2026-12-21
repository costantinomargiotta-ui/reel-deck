import XCTest
@testable import DeckCore

final class NeedleBallisticsTests: XCTestCase {
    func testRiseTimeConstant() {
        var n = NeedleBallistics()
        _ = n.step(target: 1, dt: 0.3)
        XCTAssertEqual(n.step(target: 1, dt: 0), 0.63, accuracy: 0.05)
    }

    func testSettlesAndStaysInRange() {
        var n = NeedleBallistics()
        var v = 0.0
        for _ in 0..<200 { v = n.step(target: 5, dt: 1.0 / 30) }
        XCTAssertEqual(v, 1, accuracy: 0.001)
        for _ in 0..<200 { v = n.step(target: -3, dt: 1.0 / 30) }
        XCTAssertEqual(v, 0, accuracy: 0.001)
        v = n.step(target: .nan, dt: 1.0 / 30)
        XCTAssertFalse(v.isNaN)
    }
}
