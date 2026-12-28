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

    func testShelfCatalogHas24UniqueFindsAndOnePerNightLimit() {
        let finds = ShelfFindsCatalog.allFinds
        XCTAssertEqual(finds.count, 24)
        XCTAssertEqual(Set(finds.map(\.id)).count, 24)

        let suiteName = "NightShiftTests.Shelf.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = NightJournalStore(defaults: defaults)
        let night = makeDate(year: 2026, month: 12, day: 28, hour: 23, minute: 15)
        store.recordAppOpen(now: night)
        let first = store.ensureNightlyShelfFindAndDiary(now: night, forceRareRoll: 0.5)
        XCTAssertNotNil(first.newFind)

        store.recordTimer(minutes: 25, now: night.addingTimeInterval(600))
        let second = store.ensureNightlyShelfFindAndDiary(now: night.addingTimeInterval(600), forceRareRoll: 0.5)
        XCTAssertNil(second.newFind)
        XCTAssertEqual(store.collectedFinds.count, 1)
    }

    func testNightKeyBoundary20To08() {
        let cal = Calendar(identifier: .gregorian)
        let at1959 = makeDate(year: 2026, month: 12, day: 28, hour: 19, minute: 59, calendar: cal)
        let at2000 = makeDate(year: 2026, month: 12, day: 28, hour: 20, minute: 0, calendar: cal)
        let at0330 = makeDate(year: 2026, month: 12, day: 29, hour: 3, minute: 30, calendar: cal)
        let at0759 = makeDate(year: 2026, month: 12, day: 29, hour: 7, minute: 59, calendar: cal)
        let at0800 = makeDate(year: 2026, month: 12, day: 29, hour: 8, minute: 0, calendar: cal)

        XCTAssertNil(NightJournalStore.nightKey(for: at1959, calendar: cal))
        XCTAssertEqual(NightJournalStore.nightKey(for: at2000, calendar: cal), "2026-12-28")
        XCTAssertEqual(NightJournalStore.nightKey(for: at0330, calendar: cal), "2026-12-28")
        XCTAssertEqual(NightJournalStore.nightKey(for: at0759, calendar: cal), "2026-12-28")
        XCTAssertNil(NightJournalStore.nightKey(for: at0800, calendar: cal))
    }

    func testDiaryGenerationUsesOnlyRealEventsAndSupportsDelete() {
        let recordNoMusicNoPrint = NightActivityRecord(
            nightKey: "2026-12-28",
            openCount: 2,
            timerCount: 1,
            timerTotalMinutes: 15,
            musicSessionsCount: 0,
            printsCompletedCount: 0
        )
        let lines = NightDiaryGenerator.generateLines(for: recordNoMusicNoPrint, seed: 0)
        XCTAssertFalse(lines.isEmpty)
        let joined = lines.joined(separator: " ").lowercased()
        XCTAssertFalse(joined.contains("print"))
        XCTAssertFalse(joined.contains("playlist"))
        XCTAssertTrue(joined.contains("15"))

        let suiteName = "NightShiftTests.Diary.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = NightJournalStore(defaults: defaults)
        let night = makeDate(year: 2026, month: 12, day: 28, hour: 22, minute: 0)
        store.recordAppOpen(now: night)
        store.ensureNightlyShelfFindAndDiary(now: night)
        XCTAssertEqual(store.diaryPages.count, 1)

        store.deleteDiaryPage(nightKey: "2026-12-28")
        XCTAssertEqual(store.diaryPages.count, 0)
        store.recordAppOpen(now: night.addingTimeInterval(300))
        store.ensureNightlyShelfFindAndDiary(now: night.addingTimeInterval(300))
        XCTAssertEqual(store.diaryPages.count, 0, "Deleted page must stay deleted")
    }

    func testFourAMThoughtSchedulingAndDelivery() {
        let suiteName = "NightShiftTests.Thoughts.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let cal = Calendar(identifier: .gregorian)
        let store = FourAMThoughtsStore(defaults: defaults)
        XCTAssertEqual(store.deliveryHour, 14)

        let at4AM = makeDate(year: 2026, month: 12, day: 29, hour: 4, minute: 10, calendar: cal)
        let saved = store.addThought("Remember the synth melody", now: at4AM, calendar: cal)!
        XCTAssertEqual(cal.component(.day, from: saved.deliverAt), 29)
        XCTAssertEqual(cal.component(.hour, from: saved.deliverAt), 14)
        XCTAssertTrue(store.dueThoughts(at: at4AM.addingTimeInterval(3600)).isEmpty)

        let at201PM = makeDate(year: 2026, month: 12, day: 29, hour: 14, minute: 1, calendar: cal)
        XCTAssertEqual(store.dueThoughts(at: at201PM).count, 1)

        store.dismissThought(saved.id)
        XCTAssertTrue(store.dueThoughts(at: at201PM).isEmpty)

        let at10PM = makeDate(year: 2026, month: 12, day: 29, hour: 22, minute: 0, calendar: cal)
        let nextDay = store.addThought("Check the moon", now: at10PM, calendar: cal)!
        XCTAssertEqual(cal.component(.day, from: nextDay.deliverAt), 30)
        XCTAssertEqual(cal.component(.hour, from: nextDay.deliverAt), 14)
    }

    func testBidirectionalRTLDetection() {
        XCTAssertTrue(BidirectionalTextHelper.isRightToLeft("שלום ניקס"))
        XCTAssertTrue(BidirectionalTextHelper.isRightToLeft("123 לילה טוב"))
        XCTAssertFalse(BidirectionalTextHelper.isRightToLeft("Quiet shift so far."))
        XCTAssertFalse(BidirectionalTextHelper.isRightToLeft("Hello שלום"))
        XCTAssertFalse(BidirectionalTextHelper.isRightToLeft(""))
    }

    @MainActor
    func testRoomSpeechBubbleOnPokeAndStroke() {
        let controller = RoomBehaviorController()
        let t0 = Date(timeIntervalSince1970: 1_800_500_000)

        XCTAssertNil(controller.speechBubbleText)
        controller.poke(reduceMotion: true, now: t0)
        XCTAssertNotNil(controller.speechBubbleText)

        for idx in 1...4 {
            controller.poke(reduceMotion: true, now: t0.addingTimeInterval(Double(idx) * 0.3))
        }
        XCTAssertEqual(controller.expression, .grumpy)
        XCTAssertEqual(controller.speechBubbleText, "Okay, that's five. Hands off.")

        controller.stroke(reduceMotion: true, now: t0.addingTimeInterval(2.0))
        XCTAssertEqual(controller.expression, .blushing)
        XCTAssertNotNil(controller.speechBubbleText)

        controller.clearSpeech(reduceMotion: true)
        XCTAssertNil(controller.speechBubbleText)
    }

    private func makeDate(
        year: Int,
        month: Int,
        day: Int,
        hour: Int,
        minute: Int,
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> Date {
        var comps = DateComponents()
        comps.year = year
        comps.month = month
        comps.day = day
        comps.hour = hour
        comps.minute = minute
        return calendar.date(from: comps)!
    }

    func testAnthropicRequestPayloadIncludesModelEffortAndCaching() throws {
        let msgs = [
            NyxChatMessage(role: .user, visibleText: "Hey Nyx"),
            NyxChatMessage(role: .assistant, visibleText: "Still here.", rawAPIText: "Still here.\n[[MEMORY: Likes late nights]]"),
        ]
        let data = try AnthropicRequestBuilder.buildPayload(
            model: NyxChatDefaults.defaultModelID,
            systemPrompt: "Test system",
            messages: msgs
        )
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(json["model"] as? String, "claude-opus-5-6")
        XCTAssertEqual(json["stream"] as? Bool, true)
        let outputConfig = try XCTUnwrap(json["output_config"] as? [String: Any])
        XCTAssertEqual(outputConfig["effort"] as? String, "low")
        let topCache = try XCTUnwrap(json["cache_control"] as? [String: Any])
        XCTAssertEqual(topCache["type"] as? String, "ephemeral")
        let payloadMsgs = try XCTUnwrap(json["messages"] as? [[String: String]])
        XCTAssertEqual(payloadMsgs.count, 2)
        // Verbatim raw API text preserved for prompt caching
        XCTAssertEqual(payloadMsgs[1]["content"], "Still here.\n[[MEMORY: Likes late nights]]")
    }

    func testAnthropicSSEParserHandlesStreamingTextUsageAndErrors() {
        let startLine = #"data: {"type":"message_start","message":{"usage":{"input_tokens":120,"output_tokens":0,"cache_creation_input_tokens":800,"cache_read_input_tokens":400}}}"#
        XCTAssertEqual(
            AnthropicSSEParser.parseDataLine(startLine),
            .messageStart(AnthropicTokenUsage(inputTokens: 120, outputTokens: 0, cacheWriteTokens: 800, cacheReadTokens: 400))
        )

        let deltaLine = #"data: {"type":"content_block_delta","delta":{"type":"text_delta","text":"Quiet shift"}}"#
        XCTAssertEqual(AnthropicSSEParser.parseDataLine(deltaLine), .textDelta("Quiet shift"))

        let msgDelta = #"data: {"type":"message_delta","delta":{"stop_reason":"end_turn"},"usage":{"output_tokens":42}}"#
        XCTAssertEqual(AnthropicSSEParser.parseDataLine(msgDelta), .messageDelta(outputTokens: 42, stopReason: "end_turn"))

        let errLine = #"data: {"type":"error","error":{"type":"overloaded_error","message":"Busy"}}"#
        XCTAssertEqual(AnthropicSSEParser.parseDataLine(errLine), .error(type: "overloaded_error", message: "Busy"))

        XCTAssertEqual(AnthropicSSEParser.parseDataLine(#"data: {"type":"message_stop"}"#), .messageStop)
        XCTAssertNil(AnthropicSSEParser.parseDataLine("event: ping"))
    }

    func testMemoryTagParserStripsMarkerAndExtractsSuggestion() {
        let raw = "Good track.\n[[MEMORY: Prefers quiet synth late at night]]"
        let parsed = NyxMemoryTagParser.parse(raw)
        XCTAssertEqual(parsed.visibleText, "Good track.")
        XCTAssertEqual(parsed.suggestedMemory, "Prefers quiet synth late at night")

        XCTAssertEqual(NyxMemoryTagParser.streamingVisibleText("Good track.\n[[MEM"), "Good track.")
        XCTAssertEqual(NyxMemoryTagParser.streamingVisibleText("Good track.\n[[MEMORY: Prefers"), "Good track.")
        XCTAssertEqual(NyxMemoryTagParser.streamingVisibleText("Plain reply"), "Plain reply")
    }

    func testMonthlyChatCostCalculationAndRollover() {
        let suiteName = "NightShiftTests.ChatUsage.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = NyxChatUsageStore(defaults: defaults)
        let dec = makeDate(year: 2026, month: 12, day: 28, hour: 22, minute: 0)
        let jan = makeDate(year: 2027, month: 1, day: 2, hour: 1, minute: 0)

        let cost = NyxMonthlyUsage.estimateUSD(
            inputTokens: 1_000_000,
            outputTokens: 100_000,
            cacheWriteTokens: 0,
            cacheReadTokens: 1_000_000
        )
        XCTAssertEqual(cost, 6.20, accuracy: 0.001)

        let updated = store.record(usage: AnthropicTokenUsage(inputTokens: 1000, outputTokens: 200, cacheWriteTokens: 500, cacheReadTokens: 2000), now: dec)
        XCTAssertEqual(updated.requestCount, 1)
        XCTAssertEqual(updated.monthKey, "2026-12")

        let rolled = store.loadCurrentMonth(now: jan)
        XCTAssertEqual(rolled.monthKey, "2027-01")
        XCTAssertEqual(rolled.requestCount, 0)
    }

    func testChatSettingsDefaultsAndDiaryOptInOff() {
        let suiteName = "NightShiftTests.ChatSettings.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let settings = NyxChatSettingsStore(defaults: defaults)
        XCTAssertEqual(settings.modelID, "claude-opus-5-6")
        XCTAssertFalse(settings.allowDiaryReading)

        let page = DiaryPage(nightKey: "2026-12-28", createdAt: .now, updatedAt: .now, lines: ["SECRET_DIARY_LINE"])
        let promptWithoutDiary = settings.buildSystemPrompt(diaryPages: [page])
        XCTAssertFalse(promptWithoutDiary.contains("SECRET_DIARY_LINE"))

        settings.allowDiaryReading = true
        let promptWithDiary = settings.buildSystemPrompt(diaryPages: [page])
        XCTAssertTrue(promptWithDiary.contains("SECRET_DIARY_LINE"))

        settings.appendMemoryLine("Likes late-night coffee")
        settings.appendMemoryLine("Likes late-night coffee")
        XCTAssertEqual(settings.herNotes.components(separatedBy: "Likes late-night coffee").count - 1, 1)
    }

    func testChatErrorMessagesAreHonestAndNonEmpty() {
        let errors: [NyxChatError] = [
            .missingAPIKey, .unauthorized, .creditExhausted, .rateLimited, .offline, .serverBusy, .declined
        ]
        for err in errors {
            XCTAssertFalse((err.errorDescription ?? "").isEmpty)
        }
    }

    func testNASActionPathsAreFixedAllowlistOnly() throws {
        XCTAssertEqual(NyxNASAction.nextSong.path, "/action/next-song")
        XCTAssertEqual(NyxNASAction.toggleLights.path, "/action/lights")
        XCTAssertEqual(NyxNASAction.toggleAC.path, "/action/ac-toggle")
        XCTAssertEqual(NyxNASAction.restartContainer("minecraft").path, "/action/restart-container")

        let body = try NyxNASAction.restartContainer("minecraft").jsonBody()
        let obj = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: String])
        XCTAssertEqual(obj["container"], "minecraft")
    }

    func testNASStatusDecodingWithLightsACMusicAndPrinterNotConnected() throws {
        let json = """
        {
          "isConnected": true,
          "isPlayingMusic": true,
          "nowPlayingTitle": "Night Drive",
          "nowPlayingArtist": "Synthwave",
          "lights": {"configured": true, "isOn": true, "brightnessPercent": 65, "rgbColor": [160, 120, 255]},
          "ac": {"configured": true, "isOn": true, "mode": "cool", "targetTemp": 22, "currentTemp": 24.5},
          "containers": [{"name": "media", "status": "running", "isHealthy": true, "detail": "Running"}],
          "printerConnected": false,
          "printerMessage": "no printer connected"
        }
        """
        let snap = try JSONDecoder().decode(NASStatusSnapshot.self, from: Data(json.utf8))
        XCTAssertTrue(snap.isConnected)
        XCTAssertTrue(snap.isPlayingMusic)
        XCTAssertEqual(snap.nowPlayingTitle, "Night Drive")
        XCTAssertEqual(snap.lights?.brightnessPercent, 65)
        XCTAssertEqual(snap.ac?.shortLabel, "A/C Cool 22°")
        XCTAssertFalse(snap.printerConnected)
        XCTAssertEqual(snap.printerMessage, "no printer connected")
    }

    func testNASBridgeErrorMessagesAreHonest() {
        let errors: [NASBridgeError] = [
            .notConfigured, .missingSecret, .unauthorized, .forbiddenContainer, .unreachable, .serverError("boom")
        ]
        for err in errors {
            XCTAssertFalse((err.errorDescription ?? "").isEmpty)
        }
    }

    func testContentStateWithTargetContainerEncodesUnder4KB() throws {
        let state = NightShiftAttributes.ContentState(
            state: .nasTrouble,
            title: "A container fell over",
            line: "minecraft: exited",
            trailingText: "!",
            targetContainer: "minecraft"
        )
        let data = try JSONEncoder().encode(state)
        XCTAssertLessThan(data.count, 4096)
        let decoded = try JSONDecoder().decode(NightShiftAttributes.ContentState.self, from: data)
        XCTAssertEqual(decoded.targetContainer, "minecraft")
    }

    func testNASConfigNormalizesBaseURL() {
        XCTAssertEqual(NASBridgeConfigStore.normalizeBaseURL("  https://example.com///  "), "https://example.com")
    }

    @MainActor
    func testRoomBehaviorMirrorsLiveSpotifyMusic() {
        let controller = RoomBehaviorController()
        let playing = NASStatusSnapshot(isConnected: true, isPlayingMusic: true, nowPlayingTitle: "Starlight")
        let started = controller.syncFromNASStatus(playing, reduceMotion: true)
        XCTAssertTrue(started)
        XCTAssertTrue(controller.isMirroringLiveMusic)
        XCTAssertEqual(controller.accessory, .headphones)

        let stopped = NASStatusSnapshot(isConnected: true, isPlayingMusic: false)
        _ = controller.syncFromNASStatus(stopped, reduceMotion: true)
        XCTAssertFalse(controller.isMirroringLiveMusic)
        XCTAssertEqual(controller.accessory, .none)
    }
}
