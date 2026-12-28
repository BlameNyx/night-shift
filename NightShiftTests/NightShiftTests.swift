import CoreGraphics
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
        let now = Date(timeIntervalSince1970: 1_798_440_000)

        for islandState in NyxIslandState.allCases {
            for color in NyxHoodieColor.allCases {
                let original = NightShiftAttributes.ContentState(
                    state: islandState,
                    hoodieColor: color,
                    timerStartDate: islandState == .timer ? now : nil,
                    timerEndDate: islandState == .timer ? now.addingTimeInterval(900) : nil,
                    batteryPercent: islandState == .charging ? 72 : nil,
                    updatedAt: now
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

    func testLegacyPushPayloadDecodesCleanly() throws {
        let legacyJSON = """
        {"state":"music","title":"Night Shift","line":"Testing","trailingText":"OK","hoodieColor":"gothicBlack"}
        """
        let decoded = try JSONDecoder().decode(
            NightShiftAttributes.ContentState.self,
            from: Data(legacyJSON.utf8)
        )
        XCTAssertEqual(decoded.state, .music)
        XCTAssertEqual(decoded.title, "Night Shift")
        XCTAssertEqual(decoded.line, "Testing")
        XCTAssertEqual(decoded.trailingText, "OK")
        XCTAssertNil(decoded.timerStartDate)
        XCTAssertNil(decoded.timerEndDate)
        XCTAssertNil(decoded.batteryPercent)
        XCTAssertNil(decoded.updatedAt)
        XCTAssertFalse(decoded.isTimerActive)
    }

    func testLineCatalogHasAtLeast60UniqueLines() {
        let lines = NyxLineCatalog.allLines
        XCTAssertGreaterThanOrEqual(lines.count, 60)
        XCTAssertEqual(lines.count, 66)

        let ids = Set(lines.map(\.id))
        XCTAssertEqual(ids.count, lines.count, "Line IDs must be unique")

        let forbiddenPhrases = ["go to sleep", "go to bed", "put the phone down", "take a break"]
        for entry in lines {
            let trimmed = entry.text.trimmingCharacters(in: .whitespacesAndNewlines)
            XCTAssertFalse(trimmed.isEmpty)
            let lowered = trimmed.lowercased()
            for phrase in forbiddenPhrases {
                XCTAssertFalse(lowered.contains(phrase), "Line \(entry.id) should not nag: \(entry.text)")
            }
        }
    }

    func testLineSelectorDoesNotRepeatWithin7Days() {
        let suiteName = "NightShiftTests.NoRepeat.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let selector = NyxLineSelector(defaults: defaults)
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let count = NyxLineCatalog.lines(for: .charging).count
        var seen: Set<String> = []

        for idx in 0..<count {
            let line = selector.nextLine(
                for: .charging,
                isRealNews: true,
                currentLine: nil,
                now: start.addingTimeInterval(Double(idx) * 3600)
            )
            XCTAssertFalse(seen.contains(line), "Repeated line within 7 days: \(line)")
            seen.insert(line)
        }
        XCTAssertEqual(seen.count, count)
    }

    func testLineSelectorRespectsOneHourAmbientCooldownAndRealNewsOverride() {
        let suiteName = "NightShiftTests.Cooldown.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let selector = NyxLineSelector(defaults: defaults)
        let start = Date(timeIntervalSince1970: 1_800_100_000)

        let first = selector.nextLine(for: .idle, isRealNews: false, currentLine: nil, now: start)
        let withinHour = selector.nextLine(
            for: .idle,
            isRealNews: false,
            currentLine: first,
            now: start.addingTimeInterval(30 * 60)
        )
        XCTAssertEqual(withinHour, first)

        let realNews = selector.nextLine(
            for: .charging,
            isRealNews: true,
            currentLine: first,
            now: start.addingTimeInterval(31 * 60)
        )
        XCTAssertNotEqual(realNews, first)

        let afterHour = selector.nextLine(
            for: .idle,
            isRealNews: false,
            currentLine: first,
            now: start.addingTimeInterval(61 * 60)
        )
        XCTAssertNotEqual(afterHour, first)
    }

    func testStatePriorityAndResolution() {
        XCTAssertEqual(
            NyxIslandState.highestPriority([.idle, .charging, .music, .timer, .printDone, .nasTrouble]),
            .nasTrouble
        )
        XCTAssertEqual(NyxIslandState.highestPriority([.idle, .charging, .timer]), .timer)
        XCTAssertEqual(NyxIslandState.highestPriority([.idle, .charging]), .charging)
        XCTAssertEqual(NyxIslandState.highestPriority([]), .idle)

        let now = Date(timeIntervalSince1970: 1_800_200_000)
        let activeTimerAndCharging = NightShiftIslandSnapshot(
            isCharging: true,
            batteryPercent: 80,
            timerStartDate: now.addingTimeInterval(-60),
            timerEndDate: now.addingTimeInterval(240)
        )
        XCTAssertEqual(NightShiftIslandCoordinator.resolveState(snapshot: activeTimerAndCharging, now: now), .timer)

        let expiredTimerWithCharging = NightShiftIslandSnapshot(
            isCharging: true,
            batteryPercent: 80,
            timerStartDate: now.addingTimeInterval(-600),
            timerEndDate: now.addingTimeInterval(-1)
        )
        XCTAssertEqual(NightShiftIslandCoordinator.resolveState(snapshot: expiredTimerWithCharging, now: now), .charging)

        let idleSnapshot = NightShiftIslandSnapshot(
            isCharging: false,
            timerEndDate: now.addingTimeInterval(-1)
        )
        XCTAssertEqual(NightShiftIslandCoordinator.resolveState(snapshot: idleSnapshot, now: now), .idle)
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

    @MainActor
    func testSmoothRoomMovementInterpolation() {
        let controller = RoomBehaviorController()
        let t0 = Date(timeIntervalSince1970: 1_800_300_000)
        let start = CGPoint(x: 0.25, y: 0.70)
        let target = CGPoint(x: 0.75, y: 0.80)
        controller.beginWalkForTesting(from: start, to: target, startTime: t0, duration: 2.0)

        let atStart = controller.resolvedMovement(at: t0)
        XCTAssertEqual(atStart.position.x, start.x, accuracy: 0.0001)
        XCTAssertEqual(atStart.position.y, start.y, accuracy: 0.0001)
        XCTAssertEqual(atStart.walkPhase, 0, accuracy: 0.0001)

        let atMid = controller.resolvedMovement(at: t0.addingTimeInterval(1.0))
        XCTAssertEqual(atMid.position.x, 0.50, accuracy: 0.0001)
        XCTAssertEqual(atMid.position.y, 0.75, accuracy: 0.0001)

        let atEnd = controller.resolvedMovement(at: t0.addingTimeInterval(2.0))
        XCTAssertEqual(atEnd.position.x, target.x, accuracy: 0.0001)
        XCTAssertEqual(atEnd.position.y, target.y, accuracy: 0.0001)
        XCTAssertEqual(atEnd.walkPhase, 0, accuracy: 0.0001)
    }

    func testLiveActivityAttributesCodable() throws {
        let raw = Data("{\"label\":\"Night Shift\"}".utf8)
        let decoded = try JSONDecoder().decode(NightShiftAttributes.self, from: raw)
        XCTAssertEqual(decoded.label, "Night Shift")
    }

    func testMoonPhaseCalculatorKnownDates() {
        let epoch = Date(timeIntervalSince1970: MoonPhaseCalculator.referenceNewMoonUnix)
        let synodic = MoonPhaseCalculator.synodicMonthSeconds

        let newMoon = MoonPhaseCalculator.phase(for: epoch)
        XCTAssertEqual(newMoon.phaseName, "New Moon")
        XCTAssertLessThan(newMoon.illumination, 0.02)

        let firstQuarter = MoonPhaseCalculator.phase(for: epoch.addingTimeInterval(synodic * 0.25))
        XCTAssertEqual(firstQuarter.phaseName, "First Quarter")
        XCTAssertEqual(firstQuarter.illumination, 0.5, accuracy: 0.02)

        let fullMoon = MoonPhaseCalculator.phase(for: epoch.addingTimeInterval(synodic * 0.5))
        XCTAssertEqual(fullMoon.phaseName, "Full Moon")
        XCTAssertGreaterThan(fullMoon.illumination, 0.98)

        let lastQuarter = MoonPhaseCalculator.phase(for: epoch.addingTimeInterval(synodic * 0.75))
        XCTAssertEqual(lastQuarter.phaseName, "Last Quarter")
        XCTAssertEqual(lastQuarter.illumination, 0.5, accuracy: 0.02)
    }

    func testAllOutfitsCountAndDefaults() {
        XCTAssertEqual(NyxOutfit.allCases.count, 4)
        XCTAssertEqual(NyxOutfit.hoodie.defaultAccessory, .none)
        XCTAssertEqual(NyxOutfit.blackDress.defaultAccessory, .none)
        XCTAssertEqual(NyxOutfit.bandShirt.defaultAccessory, .headphones)
        XCTAssertEqual(NyxOutfit.moonPajamas.defaultAccessory, .none)
    }

    @MainActor
    func testPokeFiveFastGrumpyAndStrokeBlush() {
        let controller = RoomBehaviorController()
        let t0 = Date(timeIntervalSince1970: 1_800_400_000)

        controller.poke(reduceMotion: true, now: t0)
        XCTAssertNotEqual(controller.expression, .grumpy)
        XCTAssertEqual(controller.pokeCount, 1)

        controller.poke(reduceMotion: true, now: t0.addingTimeInterval(0.4))
        controller.poke(reduceMotion: true, now: t0.addingTimeInterval(0.8))
        controller.poke(reduceMotion: true, now: t0.addingTimeInterval(1.2))
        XCTAssertNotEqual(controller.expression, .grumpy)

        controller.poke(reduceMotion: true, now: t0.addingTimeInterval(1.6))
        XCTAssertEqual(controller.expression, .grumpy)
        XCTAssertEqual(controller.pokeCount, 5)

        controller.stroke(reduceMotion: true, now: t0.addingTimeInterval(2.0))
        XCTAssertEqual(controller.expression, .blushing)
        XCTAssertEqual(controller.pokeCount, 0)
    }

    func testSnapshotUpgradeDecodesWithoutOutfitField() throws {
        let legacyJSON = """
        {"isCharging":true,"batteryPercent":84,"hoodieColor":"plum","currentLine":"Cozy","currentState":"charging","lastUpdatedAt":0,"lastUpdateSource":"App"}
        """
        let decoded = try JSONDecoder().decode(
            NightShiftIslandSnapshot.self,
            from: Data(legacyJSON.utf8)
        )
        XCTAssertTrue(decoded.isCharging)
        XCTAssertEqual(decoded.batteryPercent, 84)
        XCTAssertEqual(decoded.hoodieColor, .plum)
        XCTAssertEqual(decoded.outfit, .hoodie)
    }
}
