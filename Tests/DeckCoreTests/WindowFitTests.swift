import XCTest
@testable import DeckCore

final class WindowFitTests: XCTestCase {
    private func scale(_ w: Double, _ h: Double) -> Double {
        WindowFit.scale(width: 900, height: 1000, availableWidth: w, availableHeight: h)
    }

    func testLargeScreenKeepsFullSize() {
        XCTAssertEqual(scale(2560, 1300), 1)
    }

    func testLaptopShrinksToHeight() {
        XCTAssertEqual(scale(1470, 850), 0.85, accuracy: 0.0001)
    }

    func testNarrowScreenShrinksToWidth() {
        XCTAssertEqual(scale(450, 2000), 0.5, accuracy: 0.0001)
    }

    func testFullScreenCanEnlarge() {
        let s = WindowFit.scale(width: 900, height: 1000, availableWidth: 2560, availableHeight: 1440, maximum: .infinity)
        XCTAssertEqual(s, 1.44, accuracy: 0.0001)
    }

    func testUnknownScreenKeepsFullSize() {
        XCTAssertEqual(scale(0, 0), 1)
    }
}
