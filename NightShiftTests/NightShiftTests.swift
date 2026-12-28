import Foundation
import XCTest
@testable import NightShift

final class NightShiftTests: XCTestCase {
    func testAppGroupIdentifierFormat() {
        XCTAssertEqual(NightShiftConstants.appGroupID, "group.dev.nyxnightshift.app")
    }

    func testLiveActivityContentStateCodableMatchesAPNsJSON() throws {
        let raw = Data("{\"word\":\"ping\"}".utf8)
        let decoded = try JSONDecoder().decode(NightShiftAttributes.ContentState.self, from: raw)
        XCTAssertEqual(decoded.word, "ping")

        let encoded = try JSONEncoder().encode(decoded)
        XCTAssertLessThan(encoded.count, 4096)

        let roundTrip = try JSONDecoder().decode(NightShiftAttributes.ContentState.self, from: encoded)
        XCTAssertEqual(roundTrip, decoded)
    }

    func testLiveActivityAttributesCodableMatchesAPNsJSON() throws {
        let raw = Data("{\"label\":\"Night Shift\"}".utf8)
        let decoded = try JSONDecoder().decode(NightShiftAttributes.self, from: raw)
        XCTAssertEqual(decoded.label, "Night Shift")
    }
}
