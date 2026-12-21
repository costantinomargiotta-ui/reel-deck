import XCTest
@testable import DeckCore

final class SmokeTests: XCTestCase {
    func testVersion() {
        XCTAssertEqual(DeckCore.version, "1.0")
    }
}
