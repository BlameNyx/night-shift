import Foundation

public struct CyanVisitSnapshot: Codable, Hashable, Sendable {
    public var isVisiting: Bool
    public var visitStartedAt: Date?
    public var lastVisitDate: Date?
    public var pendingGiftID: String?
    public var giftClaimed: Bool
    public var visitCount: Int

    public init(
        isVisiting: Bool = false,
        visitStartedAt: Date? = nil,
        lastVisitDate: Date? = nil,
        pendingGiftID: String? = nil,
        giftClaimed: Bool = false,
        visitCount: Int = 0
    ) {
        self.isVisiting = isVisiting
        self.visitStartedAt = visitStartedAt
        self.lastVisitDate = lastVisitDate
        self.pendingGiftID = pendingGiftID
        self.giftClaimed = giftClaimed
        self.visitCount = visitCount
    }
}

/// Manages Cyan's local weekly pretend visits. Nothing ever leaves the iPhone.
public final class CyanVisitStore: @unchecked Sendable {
    public static let shared = CyanVisitStore()
    public static let weeklyInterval: TimeInterval = 7 * 86_400
    public static let visitDuration: TimeInterval = 24 * 3_600

    private static let key = "nyx.cyan.visit.snapshot.v1"
    private let defaults: UserDefaults

    public static let banterLines: [String] = [
        "Cyan claims her hoodie is warmer. Lies.",
        "She brought snacks in spirit and a gift for real.",
        "Cyan likes your lighting setup. Don't let it go to her head.",
        "Same vibe, different shade of midnight.",
        "Cyan says hi. She's mostly here to steal the cushion.",
        "Two moons in one room feels slightly illegal."
    ]

    public init(defaults: UserDefaults? = nil) {
        self.defaults = defaults ?? UserDefaults(suiteName: NightShiftConstants.appGroupID) ?? .standard
    }

    public func loadSnapshot() -> CyanVisitSnapshot {
        guard let data = defaults.data(forKey: Self.key),
              let decoded = try? JSONDecoder().decode(CyanVisitSnapshot.self, from: data) else {
            return CyanVisitSnapshot()
        }
        return decoded
    }

    public func saveSnapshot(_ snapshot: CyanVisitSnapshot) {
        if let data = try? JSONEncoder().encode(snapshot) {
            defaults.set(data, forKey: Self.key)
        }
    }

    @discardableResult
    public func refreshSchedule(
        now: Date = .now,
        collectedFindIDs: Set<String>
    ) -> CyanVisitSnapshot {
        var snap = loadSnapshot()

        if snap.isVisiting {
            if let started = snap.visitStartedAt, now.timeIntervalSince(started) >= Self.visitDuration {
                snap.isVisiting = false
                saveSnapshot(snap)
            }
            return snap
        }

        let dueForVisit: Bool
        if let last = snap.lastVisitDate {
            dueForVisit = now.timeIntervalSince(last) >= Self.weeklyInterval
        } else {
            dueForVisit = true
        }

        if dueForVisit {
            snap = startVisit(from: snap, now: now, collectedFindIDs: collectedFindIDs)
            saveSnapshot(snap)
        }

        return snap
    }

    @discardableResult
    public func inviteVisitNow(
        now: Date = .now,
        collectedFindIDs: Set<String>
    ) -> CyanVisitSnapshot {
        let current = loadSnapshot()
        let next = startVisit(from: current, now: now, collectedFindIDs: collectedFindIDs)
        saveSnapshot(next)
        return next
    }

    @discardableResult
    public func endVisitNow() -> CyanVisitSnapshot {
        var snap = loadSnapshot()
        snap.isVisiting = false
        saveSnapshot(snap)
        return snap
    }

    @discardableResult
    public func claimGift(
        journal: NightJournalStore = .shared,
        now: Date = .now
    ) -> (find: ShelfFind, collected: CollectedShelfFind)? {
        var snap = loadSnapshot()
        guard snap.isVisiting, !snap.giftClaimed, let giftID = snap.pendingGiftID,
              let find = ShelfFindsCatalog.find(withID: giftID) else {
            return nil
        }
        guard let collected = journal.awardCyanGift(findID: giftID, now: now) else {
            return nil
        }
        snap.giftClaimed = true
        saveSnapshot(snap)
        return (find, collected)
    }

    private func startVisit(
        from existing: CyanVisitSnapshot,
        now: Date,
        collectedFindIDs: Set<String>
    ) -> CyanVisitSnapshot {
        let cyanPool = ShelfFindsCatalog.finds(in: .cyanGift)
        let uncollected = cyanPool.filter { !collectedFindIDs.contains($0.id) }
        let pick = uncollected.first ?? cyanPool[existing.visitCount % max(1, cyanPool.count)]

        return CyanVisitSnapshot(
            isVisiting: true,
            visitStartedAt: now,
            lastVisitDate: now,
            pendingGiftID: pick.id,
            giftClaimed: false,
            visitCount: existing.visitCount + 1
        )
    }
}
