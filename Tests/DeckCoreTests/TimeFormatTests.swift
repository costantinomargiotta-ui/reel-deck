import XCTest
@testable import DeckCore

final class TimeFormatTests: XCTestCase {
    func testCounterDigits() {
        XCTAssertEqual(TimeFormat.counterDigits(83), [0, 1, 2, 3])
        XCTAssertEqual(TimeFormat.counterDigits(0), [0, 0, 0, 0])
        XCTAssertEqual(TimeFormat.counterDigits(-5), [0, 0, 0, 0])
        XCTAssertEqual(TimeFormat.counterDigits(.nan), [0, 0, 0, 0])
        XCTAssertEqual(TimeFormat.counterDigits(100 * 60), [9, 9, 5, 9])
    }

    func testRemaining() {
        XCTAssertEqual(TimeFormat.remaining(position: 89, duration: 260), "-02:51")
        XCTAssertEqual(TimeFormat.remaining(position: 10, duration: 0), "--:--")
        XCTAssertEqual(TimeFormat.remaining(position: 300, duration: 260), "-00:00")
        XCTAssertEqual(TimeFormat.remaining(position: .nan, duration: 60), "-01:00")
    }
}
