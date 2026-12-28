import Foundation

public struct FourAMThought: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let text: String
    public let createdAt: Date
    public let deliverAt: Date
    public var deliveredAt: Date?
    public var isDismissed: Bool

    public init(
        id: UUID = UUID(),
        text: String,
        createdAt: Date,
        deliverAt: Date,
        deliveredAt: Date? = nil,
        isDismissed: Bool = false
    ) {
        self.id = id
        self.text = text
        self.createdAt = createdAt
        self.deliverAt = deliverAt
        self.deliveredAt = deliveredAt
        self.isDismissed = isDismissed
    }
}

/// On-device store for 4 AM thoughts saved in-app or via Shortcuts, returned next day (default 14:00).
public final class FourAMThoughtsStore: @unchecked Sendable {
    public static let shared = FourAMThoughtsStore()

    private static let thoughtsKey = "nyx.thoughts.list.v1"
    private static let deliveryHourKey = "nyx.thoughts.deliveryHour.v1"
    private static let deliveryMinuteKey = "nyx.thoughts.deliveryMinute.v1"

    private let defaults: UserDefaults

    public init(defaults: UserDefaults? = nil) {
        self.defaults = defaults ?? UserDefaults(suiteName: NightShiftConstants.appGroupID) ?? .standard
    }

    public var deliveryHour: Int {
        guard defaults.object(forKey: Self.deliveryHourKey) != nil else { return 14 }
        return max(0, min(23, defaults.integer(forKey: Self.deliveryHourKey)))
    }

    public var deliveryMinute: Int {
        guard defaults.object(forKey: Self.deliveryMinuteKey) != nil else { return 0 }
        return max(0, min(59, defaults.integer(forKey: Self.deliveryMinuteKey)))
    }

    public var formattedDeliveryTime: String {
        String(format: "%02d:%02d", deliveryHour, deliveryMinute)
    }

    public func updateDeliveryTime(hour: Int, minute: Int) {
        defaults.set(max(0, min(23, hour)), forKey: Self.deliveryHourKey)
        defaults.set(max(0, min(59, minute)), forKey: Self.deliveryMinuteKey)
    }

    /// Computes the next return timestamp for a thought saved at `createdAt`.
    /// Example: saved at 04:00 with 14:00 return -> same day 14:00.
    /// Saved at 22:00 with 14:00 return -> next day 14:00.
    public static func nextDeliveryDate(
        from createdAt: Date,
        deliveryHour: Int,
        deliveryMinute: Int,
        calendar: Calendar = .current
    ) -> Date {
        var components = calendar.dateComponents([.year, .month, .day], from: createdAt)
        components.hour = deliveryHour
        components.minute = deliveryMinute
        components.second = 0
        let todayTarget = calendar.date(from: components) ?? createdAt.addingTimeInterval(10 * 3600)
        if createdAt < todayTarget {
            return todayTarget
        }
        return calendar.date(byAdding: .day, value: 1, to: todayTarget) ?? todayTarget.addingTimeInterval(24 * 3600)
    }

    public func loadAll() -> [FourAMThought] {
        guard let data = defaults.data(forKey: Self.thoughtsKey),
              let decoded = try? JSONDecoder().decode([FourAMThought].self, from: data) else {
            return []
        }
        return decoded
    }

    private func saveAll(_ thoughts: [FourAMThought]) {
        if let data = try? JSONEncoder().encode(thoughts) {
            defaults.set(data, forKey: Self.thoughtsKey)
        }
    }

    @discardableResult
    public func addThought(
        _ rawText: String,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> FourAMThought? {
        let trimmed = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let deliverAt = Self.nextDeliveryDate(
            from: now,
            deliveryHour: deliveryHour,
            deliveryMinute: deliveryMinute,
            calendar: calendar
        )
        let entry = FourAMThought(text: trimmed, createdAt: now, deliverAt: deliverAt)
        var all = loadAll()
        all.insert(entry, at: 0)
        saveAll(all)
        return entry
    }

    public func dueThoughts(at now: Date = .now) -> [FourAMThought] {
        loadAll()
            .filter { $0.deliverAt <= now && !$0.isDismissed }
            .sorted { $0.deliverAt < $1.deliverAt }
    }

    public func pendingThoughts(at now: Date = .now) -> [FourAMThought] {
        loadAll()
            .filter { $0.deliverAt > now && !$0.isDismissed }
            .sorted { $0.deliverAt < $1.deliverAt }
    }

    public func returnedThoughts(at now: Date = .now) -> [FourAMThought] {
        loadAll()
            .filter { $0.deliverAt <= now }
            .sorted { $0.deliverAt > $1.deliverAt }
    }

    public func markDelivered(_ id: UUID, now: Date = .now) {
        var all = loadAll()
        guard let idx = all.firstIndex(where: { $0.id == id }) else { return }
        if all[idx].deliveredAt == nil {
            all[idx].deliveredAt = now
            saveAll(all)
        }
    }

    public func dismissThought(_ id: UUID) {
        var all = loadAll()
        guard let idx = all.firstIndex(where: { $0.id == id }) else { return }
        all[idx].isDismissed = true
        saveAll(all)
    }

    public func deleteThought(_ id: UUID) {
        var all = loadAll()
        all.removeAll { $0.id == id }
        saveAll(all)
    }
}
