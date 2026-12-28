import Foundation
import XCTest
@testable import NightShift

final class NightShiftTests: XCTestCase {
    func testAppGroupIdentifierFormat() {
        XCTAssertEqual(NightShiftConstants.appGroupID, "group.dev.nyxnightshift.app")
    }

    func testAllIslandStatesEncodeUnder4KB() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        for islandState in NyxIslandState.allCases {
            for color in NyxHoodieColor.allCases {
                let original = NightShiftAttributes.ContentState(
                    state: islandState,
                    hoodieColor: color
                )
                let data = try encoder.encode(original)
                XCTAssertLessThan(
                    data.count,
                    4096,
                    "ContentState exceeded 4 KB for \(islandState.rawValue)/\(color.rawValue)"
                )
                let decoded = try decoder.decode(NightShiftAttributes.ContentState.self, from: data)
                XCTAssertEqual(decoded, original)
            }
        }
    }

    func testIslandStateExpressionAndAccessoryMappings() {
        XCTAssertEqual(NyxIslandState.idle.expression, .sleepy)
        XCTAssertEqual(NyxIslandState.idle.accessory, .none)

        XCTAssertEqual(NyxIslandState.charging.expression, .asleep)
        XCTAssertEqual(NyxIslandState.charging.accessory, .none)

        XCTAssertEqual(NyxIslandState.music.expression, .vibing)
        XCTAssertEqual(NyxIslandState.music.accessory, .headphones)

        XCTAssertEqual(NyxIslandState.timer.expression, .focused)
        XCTAssertEqual(NyxIslandState.timer.accessory, .clock)

        XCTAssertEqual(NyxIslandState.printDone.expression, .proud)
        XCTAssertEqual(NyxIslandState.printDone.accessory, .hardHat)

        XCTAssertEqual(NyxIslandState.nasTrouble.expression, .worried)
        XCTAssertEqual(NyxIslandState.nasTrouble.accessory, .none)
    }

    func testAllPosesAndFullBodyViewportValid() {
        XCTAssertEqual(NyxPose.allCases.count, 5)
        let vp = NyxViewport.forDetail(.fullBody)
        XCTAssertGreaterThan(vp.width, 0)
        XCTAssertGreaterThan(vp.height, NyxViewport.full.height)
    }

    func testAllIslandStatesHavePortraitAssetNames() {
        for state in NyxIslandState.allCases {
            XCTAssertFalse(state.portraitAssetName.isEmpty)
            XCTAssertFalse(state.compactPortraitAssetName.isEmpty)
        }
    }

    func testLiveActivityAttributesCodable() throws {
        let raw = Data("{\"label\":\"Night Shift\"}".utf8)
        let decoded = try JSONDecoder().decode(NightShiftAttributes.self, from: raw)
        XCTAssertEqual(decoded.label, "Night Shift")
    }
}
