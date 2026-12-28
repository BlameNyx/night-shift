import Foundation
import XCTest
@testable import NightShift

final class NightShiftTests: XCTestCase {
    func testAppGroupIdentifierFormat() {
        XCTAssertEqual(NightShiftConstants.appGroupID, "group.dev.nyxnightshift.app")
    }

    func testLiveActivityContentStateCodableUnder4KB() throws {
        let original = NightShiftAttributes.ContentState(status: "Ready")
        let data = try JSONEncoder().encode(original)
        XCTAssertLessThan(data.count, 4096)

        let decoded = try JSONDecoder().decode(NightShiftAttributes.ContentState.self, from: data)
        XCTAssertEqual(decoded, original)
    }
}
