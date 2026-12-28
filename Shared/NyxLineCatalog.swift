import Foundation

public enum NyxLineCategory: String, Codable, CaseIterable, Sendable {
    case idle
    case lateNight
    case charging
    case timerRunning
    case timerExtended
    case timerDone
    case restarted
}

public struct NyxLineEntry: Identifiable, Hashable, Sendable {
    public let id: String
    public let category: NyxLineCategory
    public let text: String

    public init(id: String, category: NyxLineCategory, text: String) {
        self.id = id
        self.category = category
        self.text = text
    }
}

/// All 66 user-approved Step 3 lines for Nyx's Dynamic Island & Lock Screen.
/// Dry, warm, slightly teasing — never nags about sleep, breaks, or screen time.
public enum NyxLineCatalog {
    public static let allLines: [NyxLineEntry] = [
        // Idle / quiet company (18)
        .init(id: "idle_01", category: .idle, text: "Still here. Still unbothered."),
        .init(id: "idle_02", category: .idle, text: "Nothing broke. Suspiciously peaceful."),
        .init(id: "idle_03", category: .idle, text: "Just guarding the top of your screen."),
        .init(id: "idle_04", category: .idle, text: "Rent is free up here, so I'm staying."),
        .init(id: "idle_05", category: .idle, text: "Quiet shift so far. I'll take it."),
        .init(id: "idle_06", category: .idle, text: "Zero emergencies. Mildly disappointed."),
        .init(id: "idle_07", category: .idle, text: "Keeping your notch warm."),
        .init(id: "idle_08", category: .idle, text: "Not doing much. Doing it well."),
        .init(id: "idle_09", category: .idle, text: "You do your thing. I'll lurk."),
        .init(id: "idle_10", category: .idle, text: "Checked the perimeter. All clear."),
        .init(id: "idle_11", category: .idle, text: "Low-power mode, high-attitude mode."),
        .init(id: "idle_12", category: .idle, text: "Nothing urgent. Just me."),
        .init(id: "idle_13", category: .idle, text: "Holding down the fort up here."),
        .init(id: "idle_14", category: .idle, text: "Still awake. Barely, by choice."),
        .init(id: "idle_15", category: .idle, text: "Your tiny goth supervisor is on duty."),
        .init(id: "idle_16", category: .idle, text: "Everything's calm. Almost boring."),
        .init(id: "idle_17", category: .idle, text: "I brought snacks. They're imaginary."),
        .init(id: "idle_18", category: .idle, text: "Status: existing at a comfortable volume."),

        // Late night / after midnight (16)
        .init(id: "late_01", category: .lateNight, text: "Night shift is officially ours."),
        .init(id: "late_02", category: .lateNight, text: "The good hours just started."),
        .init(id: "late_03", category: .lateNight, text: "Everybody else logged off. More room for us."),
        .init(id: "late_04", category: .lateNight, text: "Peak quiet hours unlocked."),
        .init(id: "late_05", category: .lateNight, text: "Moon's out. Productivity optional."),
        .init(id: "late_06", category: .lateNight, text: "This is my favorite part of the clock."),
        .init(id: "late_07", category: .lateNight, text: "No rush. The night isn't going anywhere."),
        .init(id: "late_08", category: .lateNight, text: "Late-hour club, population: two."),
        .init(id: "late_09", category: .lateNight, text: "Best time of day, honestly."),
        .init(id: "late_10", category: .lateNight, text: "Whole world's on mute right now."),
        .init(id: "late_11", category: .lateNight, text: "Still on shift with you."),
        .init(id: "late_12", category: .lateNight, text: "Graveyard shift pays in vibes."),
        .init(id: "late_13", category: .lateNight, text: "Dark outside, cozy in here."),
        .init(id: "late_14", category: .lateNight, text: "Midnight looks better from up here."),
        .init(id: "late_15", category: .lateNight, text: "No curfew in this room."),
        .init(id: "late_16", category: .lateNight, text: "Just two night owls and a glowing screen."),

        // Charging / plugged in (12)
        .init(id: "charge_01", category: .charging, text: "Plugged in. Borrowing the warm battery."),
        .init(id: "charge_02", category: .charging, text: "Juice flowing. Wake me never."),
        .init(id: "charge_03", category: .charging, text: "Curled up by the charger."),
        .init(id: "charge_04", category: .charging, text: "Stealing a nap while the cable works."),
        .init(id: "charge_05", category: .charging, text: "Battery's climbing. Energy's optional."),
        .init(id: "charge_06", category: .charging, text: "On the wire. Very cozy."),
        .init(id: "charge_07", category: .charging, text: "Recharging both of us, mostly the phone."),
        .init(id: "charge_08", category: .charging, text: "Cable's in. Officially horizontal."),
        .init(id: "charge_09", category: .charging, text: "Sipping watts. Do not disturb."),
        .init(id: "charge_10", category: .charging, text: "Cord's attached, brain's off."),
        .init(id: "charge_11", category: .charging, text: "Warm charger, cold world. I'm staying."),
        .init(id: "charge_12", category: .charging, text: "Top-up in progress. I'll guard the percent."),

        // Timer running (5)
        .init(id: "timer_run_01", category: .timerRunning, text: "Clock's ticking. I'm watching it for you."),
        .init(id: "timer_run_02", category: .timerRunning, text: "Got my eyes on the countdown."),
        .init(id: "timer_run_03", category: .timerRunning, text: "Counting down so you don't have to."),
        .init(id: "timer_run_04", category: .timerRunning, text: "Holding the clock. Don't make me drop it."),
        .init(id: "timer_run_05", category: .timerRunning, text: "Timer's live. No pressure, just numbers."),

        // Timer extended (2)
        .init(id: "timer_ext_01", category: .timerExtended, text: "Added five more. Time is a suggestion anyway."),
        .init(id: "timer_ext_02", category: .timerExtended, text: "Extra five minutes, no questions asked."),

        // Timer finished (5)
        .init(id: "timer_done_01", category: .timerDone, text: "Time's up. Just saying."),
        .init(id: "timer_done_02", category: .timerDone, text: "Ding. Well, silently. You get it."),
        .init(id: "timer_done_03", category: .timerDone, text: "Countdown hit zero. Your move."),
        .init(id: "timer_done_04", category: .timerDone, text: "That's the timer. I did my part."),
        .init(id: "timer_done_05", category: .timerDone, text: "Clock says done. I'm off the hook."),

        // Back in the island / fresh shift (8)
        .init(id: "restart_01", category: .restarted, text: "Back on shift. Miss me?"),
        .init(id: "restart_02", category: .restarted, text: "Eight-hour reset. Fresh eyeliner, same me."),
        .init(id: "restart_03", category: .restarted, text: "I'm back up here. Carry on."),
        .init(id: "restart_04", category: .restarted, text: "Clocked back in. What's the plan?"),
        .init(id: "restart_05", category: .restarted, text: "New shift, same cozy corner."),
        .init(id: "restart_06", category: .restarted, text: "Re-docked in the island."),
        .init(id: "restart_07", category: .restarted, text: "Thought I left? Not that easy."),
        .init(id: "restart_08", category: .restarted, text: "Fresh shift started. Standing by."),
    ]

    public static func lines(for category: NyxLineCategory) -> [NyxLineEntry] {
        allLines.filter { $0.category == category }
    }
}

/// Selects lines without repeating within 7 days and respects the 1-hour ambient rate limit.
public final class NyxLineSelector {
    public static let noRepeatWindow: TimeInterval = 7 * 24 * 60 * 60
    public static let ambientCooldown: TimeInterval = 60 * 60
    private static let historyRetentionWindow: TimeInterval = 14 * 24 * 60 * 60

    private static let historyKey = "nyx.lines.history.v1"
    private static let lastAmbientKey = "nyx.lines.lastAmbient.v1"

    private let defaults: UserDefaults

    public init(defaults: UserDefaults? = nil) {
        self.defaults = defaults ?? UserDefaults(suiteName: NightShiftConstants.appGroupID) ?? .standard
    }

    public static func idleCategory(for date: Date, calendar: Calendar = .current) -> NyxLineCategory {
        let hour = calendar.component(.hour, from: date)
        return (0..<6).contains(hour) ? .lateNight : .idle
    }

    public func nextLine(
        for category: NyxLineCategory,
        isRealNews: Bool,
        currentLine: String? = nil,
        now: Date = .now
    ) -> String {
        if !isRealNews,
           let lastAmbient = defaults.object(forKey: Self.lastAmbientKey) as? Date,
           now.timeIntervalSince(lastAmbient) < Self.ambientCooldown,
           let currentLine,
           !currentLine.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return currentLine
        }

        let candidates = NyxLineCatalog.lines(for: category)
        guard !candidates.isEmpty else {
            return currentLine ?? "Still here. Still unbothered."
        }

        var history = loadHistory()
        let cutoff = now.timeIntervalSince1970 - Self.noRepeatWindow

        var eligible = candidates.filter { entry in
            guard let usedAt = history[entry.id] else { return true }
            return usedAt < cutoff
        }

        let picked: NyxLineEntry
        if !eligible.isEmpty {
            if let currentLine, eligible.count > 1 {
                let withoutCurrent = eligible.filter { $0.text != currentLine }
                if !withoutCurrent.isEmpty {
                    eligible = withoutCurrent
                }
            }
            picked = eligible.randomElement() ?? candidates[0]
        } else {
            // If every line in this category was used within 7 days, fall back to least recently used.
            picked = candidates.min { lhs, rhs in
                (history[lhs.id] ?? 0) < (history[rhs.id] ?? 0)
            } ?? candidates[0]
        }

        history[picked.id] = now.timeIntervalSince1970
        let retainCutoff = now.timeIntervalSince1970 - Self.historyRetentionWindow
        history = history.filter { $0.value >= retainCutoff }
        saveHistory(history)

        if !isRealNews {
            defaults.set(now, forKey: Self.lastAmbientKey)
        }

        return picked.text
    }

    private func loadHistory() -> [String: TimeInterval] {
        guard let raw = defaults.dictionary(forKey: Self.historyKey) else { return [:] }
        var result: [String: TimeInterval] = [:]
        for (key, value) in raw {
            if let number = value as? Double {
                result[key] = number
            } else if let number = value as? NSNumber {
                result[key] = number.doubleValue
            }
        }
        return result
    }

    private func saveHistory(_ history: [String: TimeInterval]) {
        defaults.set(history, forKey: Self.historyKey)
    }
}
