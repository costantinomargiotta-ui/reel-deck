import XCTest
@testable import DeckCore

final class MarqueeTests: XCTestCase {
    func testShortTextIsPaddedAndStill() {
        XCTAssertEqual(Marquee.window("ABC", width: 5, step: 0), "ABC  ")
        XCTAssertEqual(Marquee.window("ABC", width: 5, step: 7), "ABC  ")
    }

    func testLongTextScrollsAndLoops() {
        let text = "LATE NIGHT SESSION"
        XCTAssertEqual(Marquee.window(text, width: 6, step: 0), "LATE N")
        XCTAssertEqual(Marquee.window(text, width: 6, step: 5), "NIGHT ")
        let loop = text.count + Marquee.gap.count
        XCTAssertEqual(Marquee.window(text, width: 6, step: loop), "LATE N")
        XCTAssertEqual(Marquee.window(text, width: 6, step: 33).count, 6)
    }

    func testEmpty() {
        XCTAssertEqual(Marquee.window("", width: 4, step: 3), "    ")
    }
}
