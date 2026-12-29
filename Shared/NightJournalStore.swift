import Foundation

/// On-device store for real nightly activity (20:00–08:00), shelf finds (1/night), and diary pages.
public final class NightJournalStore: @unchecked Sendable {
    public static let shared = NightJournalStore()

    private static let recordsKey = "nyx.journal.records.v1"
    private static let findsKey = "nyx.journal.finds.v1"
    private static let pagesKey = "nyx.journal.pages.v1"
    private static let deletedKeysKey = "nyx.journal.deletedPages.v1"

    private let defaults: UserDefaults

    public init(defaults: UserDefaults? = nil) {
        self.defaults = defaults ?? UserDefaults(suiteName: NightShiftConstants.appGroupID) ?? .standard
    }

    // MARK: - Night Window (20:00–08:00)

    /// Returns `"YYYY-MM-DD"` representing the evening that began the night window,
    /// or `nil` when outside 20:00–07:59.
    public static func nightKey(for date: Date, calendar: Calendar = .current) -> String? {
        let hour = calendar.component(.hour, from: date)
        let anchorDate: Date
        if hour >= 20 {
            anchorDate = date
        } else if hour < 8 {
            anchorDate = calendar.date(byAdding: .day, value: -1, to: date) ?? date
        } else {
            return nil
        }
        let comps = calendar.dateComponents([.year, .month, .day], from: anchorDate)
        guard let y = comps.year, let m = comps.month, let d = comps.day else { return nil }
        return String(format: "%04d-%02d-%02d", y, m, d)
    }

    public static func minutesSince2000(for date: Date, calendar: Calendar = .current) -> Int? {
        let hour = calendar.component(.hour, from: date)
        let minute = calendar.component(.minute, from: date)
        if hour >= 20 {
            return (hour - 20) * 60 + minute
        } else if hour < 8 {
            return (hour + 4) * 60 + minute
        }
        return nil
    }

    public static func formatNightLabel(nightKey: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        guard let date = formatter.date(from: nightKey) else {
            return "Night of \(nightKey)"
        }
        let display = DateFormatter()
        display.dateStyle = .medium
        display.timeStyle = .none
        return "Night of \(display.string(from: date))"
    }

    // MARK: - Event Recording

    public func recordAppOpen(now: Date = .now, calendar: Calendar = .current) {
        mutateCurrentNight(now: now, calendar: calendar) { record in
            record.openCount += 1
        }
    }

    public func recordPoke(becameGrumpy: Bool, now: Date = .now, calendar: Calendar = .current) {
        mutateCurrentNight(now: now, calendar: calendar) { record in
            record.pokeCount += 1
            if becameGrumpy {
                record.grumpyCount += 1
            }
        }
    }

    public func recordStroke(now: Date = .now, calendar: Calendar = .current) {
        mutateCurrentNight(now: now, calendar: calendar) { record in
            record.strokeCount += 1
        }
    }

    public func recordTimer(minutes: Int, now: Date = .now, calendar: Calendar = .current) {
        mutateCurrentNight(now: now, calendar: calendar) { record in
            record.timerCount += 1
            record.timerTotalMinutes += max(1, minutes)
        }
    }

    public func recordCharging(now: Date = .now, calendar: Calendar = .current) {
        mutateCurrentNight(now: now, calendar: calendar) { record in
            record.chargingCount += 1
        }
    }

    public func recordThoughtSaved(now: Date = .now, calendar: Calendar = .current) {
        mutateCurrentNight(now: now, calendar: calendar) { record in
            record.thoughtsSavedCount += 1
        }
    }

    public func recordMusicSession(now: Date = .now, calendar: Calendar = .current) {
        mutateCurrentNight(now: now, calendar: calendar) { record in
            record.musicSessionsCount += 1
        }
    }

    public func recordPrintCompleted(now: Date = .now, calendar: Calendar = .current) {
        mutateCurrentNight(now: now, calendar: calendar) { record in
            record.printsCompletedCount += 1
        }
    }

    // MARK: - Reads

    public var collectedFinds: [CollectedShelfFind] {
        loadFinds().sorted { $0.foundAt > $1.foundAt }
    }

    public var diaryPages: [DiaryPage] {
        loadPages().sorted { $0.nightKey > $1.nightKey }
    }

    public func record(for nightKey: String) -> NightActivityRecord? {
        loadRecords()[nightKey]
    }

    // MARK: - Nightly Shelf Find & Diary Generation

    @discardableResult
    public func ensureNightlyShelfFindAndDiary(
        now: Date = .now,
        calendar: Calendar = .current,
        forceRareRoll: Double? = nil
    ) -> (newFind: CollectedShelfFind?, updatedPage: DiaryPage?) {
        var records = loadRecords()
        var finds = loadFinds()
        var pages = loadPages()
        let deleted = loadDeletedKeys()

        var newlyAwardedFind: CollectedShelfFind?
        var latestUpdatedPage: DiaryPage?

        // Process current night first (if active), plus any recorded nights missing a find/page.
        let sortedKeys = records.keys.sorted()
        for key in sortedKeys {
            guard let record = records[key], record.hasMeaningfulActivity else { continue }

            // Award at most 1 shelf find per nightKey.
            if !finds.contains(where: { $0.nightKey == key }) {
                let roll = forceRareRoll ?? Double.random(in: 0..<1)
                let pick = pickShelfFind(for: record, alreadyCollected: finds, rareRoll: roll)
                let collected = CollectedShelfFind(
                    findID: pick.find.id,
                    nightKey: key,
                    foundAt: now,
                    reasonSummary: pick.reason
                )
                finds.append(collected)
                newlyAwardedFind = collected
            }

            // Generate / refresh diary page unless the user deleted that page.
            if !deleted.contains(key) {
                let lines = NightDiaryGenerator.generateLines(for: record)
                if let idx = pages.firstIndex(where: { $0.nightKey == key }) {
                    if pages[idx].lines != lines {
                        pages[idx].lines = lines
                        pages[idx].updatedAt = now
                        latestUpdatedPage = pages[idx]
                    }
                } else {
                    let page = DiaryPage(nightKey: key, createdAt: now, updatedAt: now, lines: lines)
                    pages.append(page)
                    latestUpdatedPage = page
                }
            }
        }

        // Trim old activity records beyond 90 days while keeping collected finds/pages intact.
        if records.count > 90 {
            let keepKeys = Set(records.keys.sorted().suffix(90))
            records = records.filter { keepKeys.contains($0.key) }
            saveRecords(records)
        }

        if newlyAwardedFind != nil {
            saveFinds(finds)
        }
        if latestUpdatedPage != nil {
            savePages(pages)
        }

        return (newlyAwardedFind, latestUpdatedPage)
    }

    @discardableResult
    public func awardCyanGift(findID: String, now: Date = .now) -> CollectedShelfFind? {
        guard let find = ShelfFindsCatalog.find(withID: findID), find.category == .cyanGift else {
            return nil
        }
        var finds = loadFinds()
        if let existing = finds.first(where: { $0.findID == findID }) {
            return existing
        }
        let collected = CollectedShelfFind(
            findID: find.id,
            nightKey: "cyan-\(find.id)",
            foundAt: now,
            reasonSummary: "Gift from Cyan during her weekly visit (pretend, on-device only)."
        )
        finds.append(collected)
        saveFinds(finds)
        return collected
    }

    public func deleteDiaryPage(nightKey: String) {
        var pages = loadPages()
        pages.removeAll { $0.nightKey == nightKey }
        savePages(pages)

        var deleted = loadDeletedKeys()
        deleted.insert(nightKey)
        saveDeletedKeys(deleted)
    }

    // MARK: - Helpers

    private func pickShelfFind(
        for record: NightActivityRecord,
        alreadyCollected: [CollectedShelfFind],
        rareRoll: Double
    ) -> (find: ShelfFind, reason: String) {
        let collectedIDs = Set(alreadyCollected.map(\.findID))

        let preferred: (ShelfFindCategory, String)
        if rareRoll < 0.15 {
            preferred = (.rareSurprise, "A rare overnight surprise.")
        } else if record.printsCompletedCount > 0 {
            preferred = (.printing, "Matched a finished print.")
        } else if record.musicSessionsCount > 0 {
            preferred = (.music, "Matched a night of music.")
        } else if record.timerCount > 0 {
            preferred = (.timersAndFocus, "Matched your \(record.timerTotalMinutes) min of timers.")
        } else if let min = record.latestNightOrderMinute, min >= 300 {
            preferred = (.lateNight, "Matched a very late night (\(record.latestActiveTimeText ?? "after 01:00")).")
        } else if record.pokeCount > 0 || record.strokeCount > 0 {
            preferred = (.cozyAndPokes, "Matched hanging out in her room.")
        } else {
            preferred = (.lateNight, "Left after your night check-in.")
        }

        let categoryPool = ShelfFindsCatalog.finds(in: preferred.0)
        let uncollectedInCategory = categoryPool.filter { !collectedIDs.contains($0.id) }
        if let match = uncollectedInCategory.randomElement() {
            return (match, preferred.1)
        }

        let allUncollected = ShelfFindsCatalog.allFinds.filter {
            $0.category != .cyanGift && !collectedIDs.contains($0.id)
        }
        if let fallback = allUncollected.randomElement() {
            return (fallback, "Added from her quiet night shelf.")
        }

        return (categoryPool.randomElement() ?? ShelfFindsCatalog.allFinds[0], "A favorite revisit.")
    }

    private func mutateCurrentNight(
        now: Date,
        calendar: Calendar,
        update: (inout NightActivityRecord) -> Void
    ) {
        guard let key = Self.nightKey(for: now, calendar: calendar) else { return }
        var records = loadRecords()
        var record = records[key] ?? NightActivityRecord(nightKey: key)
        if let minuteOrder = Self.minutesSince2000(for: now, calendar: calendar),
           minuteOrder >= (record.latestNightOrderMinute ?? -1) {
            record.latestNightOrderMinute = minuteOrder
            let h = calendar.component(.hour, from: now)
            let m = calendar.component(.minute, from: now)
            record.latestActiveTimeText = String(format: "%02d:%02d", h, m)
        }
        update(&record)
        records[key] = record
        saveRecords(records)
    }

    private func loadRecords() -> [String: NightActivityRecord] {
        guard let data = defaults.data(forKey: Self.recordsKey),
              let decoded = try? JSONDecoder().decode([String: NightActivityRecord].self, from: data) else {
            return [:]
        }
        return decoded
    }

    private func saveRecords(_ records: [String: NightActivityRecord]) {
        if let data = try? JSONEncoder().encode(records) {
            defaults.set(data, forKey: Self.recordsKey)
        }
    }

    private func loadFinds() -> [CollectedShelfFind] {
        guard let data = defaults.data(forKey: Self.findsKey),
              let decoded = try? JSONDecoder().decode([CollectedShelfFind].self, from: data) else {
            return []
        }
        return decoded
    }

    private func saveFinds(_ finds: [CollectedShelfFind]) {
        if let data = try? JSONEncoder().encode(finds) {
            defaults.set(data, forKey: Self.findsKey)
        }
    }

    private func loadPages() -> [DiaryPage] {
        guard let data = defaults.data(forKey: Self.pagesKey),
              let decoded = try? JSONDecoder().decode([DiaryPage].self, from: data) else {
            return []
        }
        return decoded
    }

    private func savePages(_ pages: [DiaryPage]) {
        if let data = try? JSONEncoder().encode(pages) {
            defaults.set(data, forKey: Self.pagesKey)
        }
    }

    private func loadDeletedKeys() -> Set<String> {
        guard let raw = defaults.array(forKey: Self.deletedKeysKey) as? [String] else {
            return []
        }
        return Set(raw)
    }

    private func saveDeletedKeys(_ keys: Set<String>) {
        defaults.set(Array(keys), forKey: Self.deletedKeysKey)
    }
}
