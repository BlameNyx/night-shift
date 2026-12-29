import ActivityKit
import Foundation
import UIKit

public struct NightShiftIslandSnapshot: Codable, Hashable, Sendable {
    public var isCharging: Bool
    public var batteryPercent: Int?
    public var timerStartDate: Date?
    public var timerEndDate: Date?
    public var timerFinishedLineUntil: Date?
    public var hoodieColor: NyxHoodieColor
    public var outfit: NyxOutfit
    public var currentLine: String
    public var currentState: NyxIslandState
    public var activityStartedAt: Date?
    public var lastUpdatedAt: Date
    public var lastUpdateSource: String

    public init(
        isCharging: Bool = false,
        batteryPercent: Int? = nil,
        timerStartDate: Date? = nil,
        timerEndDate: Date? = nil,
        timerFinishedLineUntil: Date? = nil,
        hoodieColor: NyxHoodieColor = .gothicBlack,
        outfit: NyxOutfit = .hoodie,
        currentLine: String = "Still here. Still unbothered.",
        currentState: NyxIslandState = .idle,
        activityStartedAt: Date? = nil,
        lastUpdatedAt: Date = .now,
        lastUpdateSource: String = "App"
    ) {
        self.isCharging = isCharging
        self.batteryPercent = batteryPercent
        self.timerStartDate = timerStartDate
        self.timerEndDate = timerEndDate
        self.timerFinishedLineUntil = timerFinishedLineUntil
        self.hoodieColor = hoodieColor
        self.outfit = outfit
        self.currentLine = currentLine
        self.currentState = currentState
        self.activityStartedAt = activityStartedAt
        self.lastUpdatedAt = lastUpdatedAt
        self.lastUpdateSource = lastUpdateSource
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.isCharging = try c.decodeIfPresent(Bool.self, forKey: .isCharging) ?? false
        self.batteryPercent = try c.decodeIfPresent(Int.self, forKey: .batteryPercent)
        self.timerStartDate = try c.decodeIfPresent(Date.self, forKey: .timerStartDate)
        self.timerEndDate = try c.decodeIfPresent(Date.self, forKey: .timerEndDate)
        self.timerFinishedLineUntil = try c.decodeIfPresent(Date.self, forKey: .timerFinishedLineUntil)
        self.hoodieColor = try c.decodeIfPresent(NyxHoodieColor.self, forKey: .hoodieColor) ?? .gothicBlack
        self.outfit = try c.decodeIfPresent(NyxOutfit.self, forKey: .outfit) ?? .hoodie
        self.currentLine = try c.decodeIfPresent(String.self, forKey: .currentLine) ?? "Still here. Still unbothered."
        self.currentState = try c.decodeIfPresent(NyxIslandState.self, forKey: .currentState) ?? .idle
        self.activityStartedAt = try c.decodeIfPresent(Date.self, forKey: .activityStartedAt)
        self.lastUpdatedAt = try c.decodeIfPresent(Date.self, forKey: .lastUpdatedAt) ?? .now
        self.lastUpdateSource = try c.decodeIfPresent(String.self, forKey: .lastUpdateSource) ?? "App"
    }
}

public struct DeviceBatteryReading: Sendable, Equatable {
    public let isCharging: Bool
    public let percent: Int?
    public let isKnown: Bool

    public init(isCharging: Bool, percent: Int?, isKnown: Bool) {
        self.isCharging = isCharging
        self.percent = percent
        self.isKnown = isKnown
    }
}

/// Shared App Group source of truth for Nyx's on-phone Dynamic Island state.
/// Safe to compile into both the main app and the widget extension (never uses `UIApplication.shared`).
public final class NightShiftIslandCoordinator: @unchecked Sendable {
    public static let shared = NightShiftIslandCoordinator()

    private static let snapshotKey = "nyx.island.snapshot.v1"
    private static let refreshThresholdSeconds: TimeInterval = 7.5 * 60 * 60

    private let defaults: UserDefaults
    private let lineSelector: NyxLineSelector

    public init(defaults: UserDefaults? = nil) {
        let store = defaults ?? UserDefaults(suiteName: NightShiftConstants.appGroupID) ?? .standard
        self.defaults = store
        self.lineSelector = NyxLineSelector(defaults: store)
    }

    // MARK: - Pure State Resolution

    public static func resolveState(snapshot: NightShiftIslandSnapshot, now: Date) -> NyxIslandState {
        var active: [NyxIslandState] = [.idle]
        if let end = snapshot.timerEndDate, end > now {
            active.append(.timer)
        }
        if snapshot.isCharging {
            active.append(.charging)
        }
        return NyxIslandState.highestPriority(active)
    }

    public static func formatClockTime(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(date: .omitted, time: .shortened))
    }

    public static func formatRemainingFallback(until endDate: Date, from now: Date) -> String {
        let remaining = max(0, Int(ceil(endDate.timeIntervalSince(now))))
        let hours = remaining / 3600
        let minutes = (remaining % 3600) / 60
        let seconds = remaining % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }

    // MARK: - Persistence

    public func loadSnapshot() -> NightShiftIslandSnapshot {
        guard let data = defaults.data(forKey: Self.snapshotKey),
              let decoded = try? JSONDecoder().decode(NightShiftIslandSnapshot.self, from: data) else {
            return NightShiftIslandSnapshot()
        }
        return decoded
    }

    public func saveSnapshot(_ snapshot: NightShiftIslandSnapshot) {
        if let data = try? JSONEncoder().encode(snapshot) {
            defaults.set(data, forKey: Self.snapshotKey)
        }
    }

    // MARK: - Battery Reader (honest: never invents unknown readings)

    @MainActor
    public func readDeviceBattery() -> DeviceBatteryReading {
        let device = UIDevice.current
        device.isBatteryMonitoringEnabled = true
        let state = device.batteryState
        let level = device.batteryLevel
        let percent: Int? = level >= 0 ? min(100, max(0, Int((level * 100).rounded()))) : nil
        let isKnown = state != .unknown
        let isCharging = state == .charging || state == .full
        return DeviceBatteryReading(isCharging: isCharging, percent: percent, isKnown: isKnown)
    }

    // MARK: - ContentState Builder

    public func buildContentState(
        for snapshot: NightShiftIslandSnapshot,
        now: Date = .now
    ) -> NightShiftAttributes.ContentState {
        let resolved = Self.resolveState(snapshot: snapshot, now: now)
        switch resolved {
        case .timer:
            let start = snapshot.timerStartDate ?? now
            let end = snapshot.timerEndDate ?? now.addingTimeInterval(300)
            return NightShiftAttributes.ContentState(
                state: .timer,
                title: "Timer",
                line: snapshot.currentLine,
                trailingText: Self.formatRemainingFallback(until: end, from: now),
                hoodieColor: snapshot.hoodieColor,
                outfit: snapshot.outfit,
                timerStartDate: start,
                timerEndDate: end,
                batteryPercent: snapshot.batteryPercent,
                updatedAt: now
            )

        case .charging:
            let trailing = snapshot.batteryPercent.map { "\($0)%" } ?? "Plugged"
            return NightShiftAttributes.ContentState(
                state: .charging,
                title: "Asleep on the charger",
                line: snapshot.currentLine,
                trailingText: trailing,
                hoodieColor: snapshot.hoodieColor,
                outfit: snapshot.outfit,
                timerStartDate: nil,
                timerEndDate: nil,
                batteryPercent: snapshot.batteryPercent,
                updatedAt: now
            )

        case .idle, .music, .printDone, .nasTrouble:
            if let due = FourAMThoughtsStore.shared.dueThoughts(at: now).first {
                FourAMThoughtsStore.shared.markDelivered(due.id, now: now)
                return NightShiftAttributes.ContentState(
                    state: .idle,
                    title: "Your 4 AM thought",
                    line: due.text,
                    trailingText: Self.formatClockTime(now),
                    hoodieColor: snapshot.hoodieColor,
                    outfit: snapshot.outfit,
                    timerStartDate: nil,
                    timerEndDate: nil,
                    batteryPercent: snapshot.batteryPercent,
                    updatedAt: now,
                    dueThoughtID: due.id.uuidString
                )
            }
            return NightShiftAttributes.ContentState(
                state: .idle,
                title: "Night Shift",
                line: snapshot.currentLine,
                trailingText: Self.formatClockTime(now),
                hoodieColor: snapshot.hoodieColor,
                outfit: snapshot.outfit,
                timerStartDate: nil,
                timerEndDate: nil,
                batteryPercent: snapshot.batteryPercent,
                updatedAt: now,
                dueThoughtID: nil
            )
        }
    }

    // MARK: - Live Activity Actions

    @MainActor
    @discardableResult
    public func startOrRefreshActivity(
        source: String,
        forceNewShift: Bool = false,
        now: Date = .now
    ) async -> String {
        var snapshot = loadSnapshot()
        let battery = readDeviceBattery()
        if battery.isKnown {
            snapshot.isCharging = battery.isCharging
            snapshot.batteryPercent = battery.percent
        }
        clearExpiredTimerIfNeeded(&snapshot, now: now)

        let existing = Activity<NightShiftAttributes>.activities.first
        let isNearLimit: Bool = {
            guard let started = snapshot.activityStartedAt else { return false }
            return now.timeIntervalSince(started) >= Self.refreshThresholdSeconds
        }()
        let needsNewShift = forceNewShift || existing == nil || isNearLimit

        let resolved = Self.resolveState(snapshot: snapshot, now: now)
        snapshot.currentState = resolved
        snapshot.lastUpdatedAt = now
        snapshot.lastUpdateSource = source

        if needsNewShift {
            switch resolved {
            case .timer:
                snapshot.currentLine = lineSelector.nextLine(
                    for: .timerRunning,
                    isRealNews: true,
                    currentLine: snapshot.currentLine,
                    now: now
                )
            case .charging:
                snapshot.currentLine = lineSelector.nextLine(
                    for: .charging,
                    isRealNews: true,
                    currentLine: snapshot.currentLine,
                    now: now
                )
            case .idle, .music, .printDone, .nasTrouble:
                snapshot.currentLine = lineSelector.nextLine(
                    for: .restarted,
                    isRealNews: true,
                    currentLine: snapshot.currentLine,
                    now: now
                )
            }
        } else if snapshot.timerFinishedLineUntil.map({ now < $0 }) != true {
            let category: NyxLineCategory = resolved == .charging
                ? .charging
                : (resolved == .timer ? .timerRunning : NyxLineSelector.idleCategory(for: now))
            snapshot.currentLine = lineSelector.nextLine(
                for: category,
                isRealNews: false,
                currentLine: snapshot.currentLine,
                now: now
            )
        }

        let contentState = buildContentState(for: snapshot, now: now)
        let staleDate = resolved == .timer ? snapshot.timerEndDate : now.addingTimeInterval(3600)
        let content = ActivityContent(state: contentState, staleDate: staleDate)

        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            saveSnapshot(snapshot)
            return "Live Activities are turned off in iOS Settings."
        }

        if needsNewShift {
            if !Activity<NightShiftAttributes>.activities.isEmpty {
                for activity in Activity<NightShiftAttributes>.activities {
                    await activity.end(content, dismissalPolicy: .immediate)
                }
            }
            do {
                _ = try Activity.request(
                    attributes: NightShiftAttributes(label: "Night Shift"),
                    content: content,
                    pushType: .token
                )
                snapshot.activityStartedAt = now
                saveSnapshot(snapshot)
                return forceNewShift ? "Started a fresh 8-hour shift." : "Nyx is on shift in the island."
            } catch {
                saveSnapshot(snapshot)
                return "Could not start Live Activity: \(error.localizedDescription)"
            }
        } else if let existing {
            await existing.update(content)
            saveSnapshot(snapshot)
            return "Refreshed Nyx in the island."
        }

        saveSnapshot(snapshot)
        return "State saved."
    }

    @MainActor
    @discardableResult
    public func startTimer(minutes: Int, source: String, now: Date = .now) async -> String {
        let clampedMinutes = max(1, min(240, minutes))
        var snapshot = loadSnapshot()
        let battery = readDeviceBattery()
        if battery.isKnown {
            snapshot.isCharging = battery.isCharging
            snapshot.batteryPercent = battery.percent
        }

        snapshot.timerStartDate = now
        snapshot.timerEndDate = now.addingTimeInterval(TimeInterval(clampedMinutes * 60))
        snapshot.timerFinishedLineUntil = nil
        snapshot.currentState = .timer
        snapshot.currentLine = lineSelector.nextLine(
            for: .timerRunning,
            isRealNews: true,
            currentLine: snapshot.currentLine,
            now: now
        )
        snapshot.lastUpdatedAt = now
        snapshot.lastUpdateSource = source

        NightJournalStore.shared.recordTimer(minutes: clampedMinutes, now: now)
        _ = NightJournalStore.shared.ensureNightlyShelfFindAndDiary(now: now)

        let result = await pushOrStart(snapshot: &snapshot, now: now)
        return result ?? "Timer started for \(clampedMinutes) min."
    }

    @MainActor
    @discardableResult
    public func extendTimer(byMinutes minutes: Int = 5, source: String, now: Date = .now) async -> String {
        var snapshot = loadSnapshot()
        let baseStart = snapshot.timerStartDate ?? now
        let baseEnd = max(snapshot.timerEndDate ?? now, now)
        snapshot.timerStartDate = baseStart
        snapshot.timerEndDate = baseEnd.addingTimeInterval(TimeInterval(max(1, minutes) * 60))
        snapshot.timerFinishedLineUntil = nil
        snapshot.currentState = .timer
        snapshot.currentLine = lineSelector.nextLine(
            for: .timerExtended,
            isRealNews: true,
            currentLine: snapshot.currentLine,
            now: now
        )
        snapshot.lastUpdatedAt = now
        snapshot.lastUpdateSource = source

        let result = await pushOrStart(snapshot: &snapshot, now: now)
        return result ?? "Added \(minutes) min to timer."
    }

    @MainActor
    @discardableResult
    public func stopTimer(source: String, now: Date = .now) async -> String {
        var snapshot = loadSnapshot()
        snapshot.timerStartDate = nil
        snapshot.timerEndDate = nil
        snapshot.timerFinishedLineUntil = now.addingTimeInterval(120)

        let nextState = Self.resolveState(snapshot: snapshot, now: now)
        snapshot.currentState = nextState
        snapshot.currentLine = lineSelector.nextLine(
            for: nextState == .charging ? .charging : .timerDone,
            isRealNews: true,
            currentLine: snapshot.currentLine,
            now: now
        )
        snapshot.lastUpdatedAt = now
        snapshot.lastUpdateSource = source

        let result = await pushOrUpdateIfActive(snapshot: snapshot, now: now)
        return result ?? "Timer stopped."
    }

    @MainActor
    @discardableResult
    public func handleTimerFinishedIfNeeded(now: Date = .now) async -> Bool {
        var snapshot = loadSnapshot()
        guard let end = snapshot.timerEndDate, end <= now else {
            return false
        }
        snapshot.timerStartDate = nil
        snapshot.timerEndDate = nil
        snapshot.timerFinishedLineUntil = now.addingTimeInterval(120)
        let nextState = Self.resolveState(snapshot: snapshot, now: now)
        snapshot.currentState = nextState
        snapshot.currentLine = lineSelector.nextLine(
            for: .timerDone,
            isRealNews: true,
            currentLine: snapshot.currentLine,
            now: now
        )
        snapshot.lastUpdatedAt = now
        snapshot.lastUpdateSource = "Timer"
        _ = await pushOrUpdateIfActive(snapshot: snapshot, now: now)
        return true
    }

    @MainActor
    @discardableResult
    public func updateCharging(
        isCharging: Bool,
        batteryPercent: Int?,
        source: String,
        now: Date = .now
    ) async -> String {
        var snapshot = loadSnapshot()
        let chargingChanged = snapshot.isCharging != isCharging
        let prevState = Self.resolveState(snapshot: snapshot, now: now)

        snapshot.isCharging = isCharging
        if let batteryPercent {
            snapshot.batteryPercent = min(100, max(0, batteryPercent))
        }
        clearExpiredTimerIfNeeded(&snapshot, now: now)

        let nextState = Self.resolveState(snapshot: snapshot, now: now)
        snapshot.currentState = nextState
        snapshot.lastUpdatedAt = now
        snapshot.lastUpdateSource = source

        if chargingChanged || prevState != nextState {
            let category: NyxLineCategory = switch nextState {
            case .timer: .timerRunning
            case .charging: .charging
            case .idle, .music, .printDone, .nasTrouble: NyxLineSelector.idleCategory(for: now)
            }
            snapshot.currentLine = lineSelector.nextLine(
                for: category,
                isRealNews: true,
                currentLine: snapshot.currentLine,
                now: now
            )
        }

        if chargingChanged && isCharging {
            NightJournalStore.shared.recordCharging(now: now)
            _ = NightJournalStore.shared.ensureNightlyShelfFindAndDiary(now: now)
        }

        // If plugging in from a Shortcut while no activity exists, start one automatically.
        if isCharging && Activity<NightShiftAttributes>.activities.isEmpty {
            let error = await pushOrStart(snapshot: &snapshot, now: now)
            return error ?? "Charging status updated."
        }

        let error = await pushOrUpdateIfActive(snapshot: snapshot, now: now)
        return error ?? (isCharging ? "Nyx is asleep on the charger." : "Unplugged — back on shift.")
    }

    @MainActor
    @discardableResult
    public func syncDeviceBatteryAndRefresh(source: String, now: Date = .now) async -> String {
        let reading = readDeviceBattery()
        guard reading.isKnown else {
            return "Battery state unavailable right now."
        }
        return await updateCharging(
            isCharging: reading.isCharging,
            batteryPercent: reading.percent,
            source: source,
            now: now
        )
    }

    @MainActor
    @discardableResult
    public func acknowledgeCharging(source: String, now: Date = .now) async -> String {
        var snapshot = loadSnapshot()
        snapshot.lastUpdatedAt = now
        snapshot.lastUpdateSource = source
        if Self.resolveState(snapshot: snapshot, now: now) == .charging {
            snapshot.currentLine = lineSelector.nextLine(
                for: .charging,
                isRealNews: false,
                currentLine: snapshot.currentLine,
                now: now
            )
        }
        let error = await pushOrUpdateIfActive(snapshot: snapshot, now: now)
        return error ?? "Letting her sleep."
    }

    @MainActor
    public func setHoodieColor(_ color: NyxHoodieColor, now: Date = .now) async {
        var snapshot = loadSnapshot()
        guard snapshot.hoodieColor != color else { return }
        snapshot.hoodieColor = color
        snapshot.lastUpdatedAt = now
        _ = await pushOrUpdateIfActive(snapshot: snapshot, now: now)
    }

    @MainActor
    public func setOutfit(_ outfit: NyxOutfit, now: Date = .now) async {
        var snapshot = loadSnapshot()
        guard snapshot.outfit != outfit else { return }
        snapshot.outfit = outfit
        snapshot.lastUpdatedAt = now
        _ = await pushOrUpdateIfActive(snapshot: snapshot, now: now)
    }

    @MainActor
    public func dismissDueThought(source: String, now: Date = .now) async {
        if let due = FourAMThoughtsStore.shared.dueThoughts(at: now).first {
            FourAMThoughtsStore.shared.dismissThought(due.id)
        }
        var snapshot = loadSnapshot()
        snapshot.lastUpdatedAt = now
        snapshot.lastUpdateSource = source
        _ = await pushOrUpdateIfActive(snapshot: snapshot, now: now)
    }

    @MainActor
    public func endAllActivities(now: Date = .now) async {
        var snapshot = loadSnapshot()
        snapshot.activityStartedAt = nil
        snapshot.timerStartDate = nil
        snapshot.timerEndDate = nil
        snapshot.currentState = Self.resolveState(snapshot: snapshot, now: now)
        snapshot.lastUpdatedAt = now
        snapshot.lastUpdateSource = "App"
        saveSnapshot(snapshot)

        let finalContent = ActivityContent(
            state: buildContentState(for: snapshot, now: now),
            staleDate: nil
        )
        for activity in Activity<NightShiftAttributes>.activities {
            await activity.end(finalContent, dismissalPolicy: .immediate)
        }
    }

    // MARK: - Helpers

    private func clearExpiredTimerIfNeeded(_ snapshot: inout NightShiftIslandSnapshot, now: Date) {
        if let end = snapshot.timerEndDate, end <= now {
            snapshot.timerStartDate = nil
            snapshot.timerEndDate = nil
            snapshot.timerFinishedLineUntil = now.addingTimeInterval(120)
            snapshot.currentLine = lineSelector.nextLine(
                for: .timerDone,
                isRealNews: true,
                currentLine: snapshot.currentLine,
                now: now
            )
        }
    }

    @MainActor
    private func pushOrStart(snapshot: inout NightShiftIslandSnapshot, now: Date) async -> String? {
        let contentState = buildContentState(for: snapshot, now: now)
        let staleDate = contentState.state == .timer ? contentState.timerEndDate : now.addingTimeInterval(3600)
        let content = ActivityContent(state: contentState, staleDate: staleDate)

        if let existing = Activity<NightShiftAttributes>.activities.first {
            await existing.update(content)
            saveSnapshot(snapshot)
            return nil
        }

        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            saveSnapshot(snapshot)
            return "Saved (Live Activities are turned off in iOS Settings)."
        }

        do {
            _ = try Activity.request(
                attributes: NightShiftAttributes(label: "Night Shift"),
                content: content,
                pushType: .token
            )
            snapshot.activityStartedAt = now
            saveSnapshot(snapshot)
            return nil
        } catch {
            saveSnapshot(snapshot)
            return "Could not start Live Activity: \(error.localizedDescription)"
        }
    }

    @MainActor
    private func pushOrUpdateIfActive(snapshot: NightShiftIslandSnapshot, now: Date) async -> String? {
        saveSnapshot(snapshot)
        guard let existing = Activity<NightShiftAttributes>.activities.first else {
            return nil
        }
        let contentState = buildContentState(for: snapshot, now: now)
        let staleDate = contentState.state == .timer ? contentState.timerEndDate : now.addingTimeInterval(3600)
        await existing.update(ActivityContent(state: contentState, staleDate: staleDate))
        return nil
    }
}
