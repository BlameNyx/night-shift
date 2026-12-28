import Foundation

/// Captures only REAL observed events during a night window (20:00–08:00).
public struct NightActivityRecord: Codable, Hashable, Sendable {
    public var nightKey: String
    public var openCount: Int
    /// Minutes since 20:00 (`0..<720`), so 03:30 (450) sorts after 23:00 (180).
    public var latestNightOrderMinute: Int?
    public var latestActiveTimeText: String?
    public var pokeCount: Int
    public var grumpyCount: Int
    public var strokeCount: Int
    public var timerCount: Int
    public var timerTotalMinutes: Int
    public var chargingCount: Int
    public var thoughtsSavedCount: Int
    /// Always 0 until Step 7 connects Spotify / NAS.
    public var musicSessionsCount: Int
    /// Always 0 until Step 7 / printer arrives.
    public var printsCompletedCount: Int

    public init(
        nightKey: String,
        openCount: Int = 0,
        latestNightOrderMinute: Int? = nil,
        latestActiveTimeText: String? = nil,
        pokeCount: Int = 0,
        grumpyCount: Int = 0,
        strokeCount: Int = 0,
        timerCount: Int = 0,
        timerTotalMinutes: Int = 0,
        chargingCount: Int = 0,
        thoughtsSavedCount: Int = 0,
        musicSessionsCount: Int = 0,
        printsCompletedCount: Int = 0
    ) {
        self.nightKey = nightKey
        self.openCount = openCount
        self.latestNightOrderMinute = latestNightOrderMinute
        self.latestActiveTimeText = latestActiveTimeText
        self.pokeCount = pokeCount
        self.grumpyCount = grumpyCount
        self.strokeCount = strokeCount
        self.timerCount = timerCount
        self.timerTotalMinutes = timerTotalMinutes
        self.chargingCount = chargingCount
        self.thoughtsSavedCount = thoughtsSavedCount
        self.musicSessionsCount = musicSessionsCount
        self.printsCompletedCount = printsCompletedCount
    }

    public var hasMeaningfulActivity: Bool {
        openCount > 0 || pokeCount > 0 || strokeCount > 0 || timerCount > 0
            || chargingCount > 0 || thoughtsSavedCount > 0
            || musicSessionsCount > 0 || printsCompletedCount > 0
    }
}

public struct DiaryPage: Identifiable, Codable, Hashable, Sendable {
    public var id: String { nightKey }
    public let nightKey: String
    public let createdAt: Date
    public var updatedAt: Date
    public var lines: [String]

    public init(nightKey: String, createdAt: Date, updatedAt: Date, lines: [String]) {
        self.nightKey = nightKey
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.lines = lines
    }
}

/// Pure on-device diary line generator — zero AI, zero made-up data, rich variation bank.
public enum NightDiaryGenerator {
    public static func generateLines(for record: NightActivityRecord, seed: Int? = nil) -> [String] {
        let baseSeed = abs(seed ?? stableHash(record.nightKey))
        var lines: [String] = []

        // Line 1: prioritize the most distinctive real event of the night.
        if record.printsCompletedCount > 0 {
            let options = [
                "A print wrapped up tonight. Checked every corner from up here.",
                "Printer finished its shift before I finished mine.",
                "Clean print, quiet room. Solid night."
            ]
            lines.append(options[baseSeed % options.count])
        } else if record.musicSessionsCount > 0 {
            let options = [
                "Put on a late soundtrack. I didn't hate it.",
                "A good stretch of music kept the room company.",
                "He let the playlist run and the room stayed cozy."
            ]
            lines.append(options[baseSeed % options.count])
        } else if record.grumpyCount > 0 {
            let options = [
                "He poked me \(record.pokeCount) times until I went grumpy. Zero regrets.",
                "I warned him about the hoodie. He kept poking anyway.",
                "Five fast pokes. My dignity survived, barely."
            ]
            lines.append(options[baseSeed % options.count])
        } else if record.timerCount > 0 {
            let plural = record.timerCount == 1 ? "timer" : "timers"
            let options = [
                "Watched \(record.timerCount) \(plural) (\(record.timerTotalMinutes) min total). Didn't drop the clock once.",
                "Ran \(record.timerTotalMinutes) minutes on the clock tonight. Very disciplined.",
                "Held the timer steady through \(record.timerCount) \(plural)."
            ]
            lines.append(options[baseSeed % options.count])
        } else if let latestMinute = record.latestNightOrderMinute,
                  latestMinute >= 300,
                  let timeText = record.latestActiveTimeText {
            // 300 min past 20:00 = 01:00 AM or later
            let options = [
                "Still awake at \(timeText). Best hours of the clock.",
                "Checked in at \(timeText). The quiet shift suits us.",
                "Last saw him around \(timeText). Moon kept watch too."
            ]
            lines.append(options[baseSeed % options.count])
        } else if record.thoughtsSavedCount > 0 {
            let options = [
                "He left a late-night thought with me. I'm guarding it till tomorrow.",
                "Tucked a thought away safely for the afternoon.",
                "Collected a quiet thought before the morning rolled in."
            ]
            lines.append(options[baseSeed % options.count])
        } else if record.openCount > 0 {
            let visits = record.openCount == 1 ? "once" : "\(record.openCount) times"
            let options = [
                "Dropped by the room \(visits) tonight. Peaceful shift.",
                "Quiet check-in tonight. Lamp stayed warm, candle didn't flicker out.",
                "Calm night in the room. Stopped by \(visits)."
            ]
            lines.append(options[baseSeed % options.count])
        } else if record.chargingCount > 0 {
            let options = [
                "Plugged in and let me nap by the warm cable.",
                "Mostly just charging tonight. Cozy enough for me.",
                "Low-drama night on the charger."
            ]
            lines.append(options[baseSeed % options.count])
        } else {
            return ["Quiet night. Nothing stirred in the room."]
        }

        // Line 2 (optional): add a second real observation if available.
        let secondSeed = baseSeed &+ 17
        var secondaryCandidates: [String] = []

        if record.strokeCount > 0 {
            let options = [
                "Also, someone tried to make me blush. It worked.",
                "Got a quiet head pat later. I'm pretending I didn't like it.",
                "Ended up blushing for a bit. Don't tell anyone."
            ]
            secondaryCandidates.append(options[secondSeed % options.count])
        }
        if record.thoughtsSavedCount > 0 && !lines[0].lowercased().contains("thought") {
            let options = [
                "Saved a thought to hand back tomorrow.",
                "Tucked a note away for later."
            ]
            secondaryCandidates.append(options[secondSeed % options.count])
        }
        if record.timerCount > 0 && !lines[0].lowercased().contains("timer") && !lines[0].lowercased().contains("clock") {
            secondaryCandidates.append("Kept an eye on \(record.timerTotalMinutes) min of timer countdown too.")
        }
        if record.chargingCount > 0 && !lines[0].lowercased().contains("charg") {
            let options = [
                "Ended up curled by the charger for a while.",
                "Stole a nap while the cable topped up the battery."
            ]
            secondaryCandidates.append(options[secondSeed % options.count])
        }
        if record.pokeCount > 0 && record.grumpyCount == 0 {
            let options = [
                "Only poked me \(record.pokeCount) time\(record.pokeCount == 1 ? "" : "s"). Restraint noted.",
                "Got poked a little. Still on speaking terms."
            ]
            secondaryCandidates.append(options[secondSeed % options.count])
        }

        if let second = secondaryCandidates.first {
            lines.append(second)
        }
        return lines
    }

    private static func stableHash(_ text: String) -> Int {
        var hash = 5381
        for byte in text.utf8 {
            hash = ((hash << 5) &+ hash) &+ Int(byte)
        }
        return abs(hash)
    }
}
