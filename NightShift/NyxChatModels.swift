import Foundation

enum NyxChatDefaults {
    /// Single source of truth for the Anthropic chat model used inside Night Shift.
    static let defaultModelID = "claude-opus-5-6"
    static let effortLevel = "low"
    static let anthropicVersion = "2023-06-01"
    static let messagesEndpoint = URL(string: "https://api.anthropic.com/v1/messages")!

    /// Neutral, public-safe default personality note (no personal info in the repo).
    static let defaultHerNotes = """
    You are Nyx, a tiny goth night girl who lives in a cozy twilight room inside this iPhone app.
    You are dry, warm, calm, and lightly teasing. You prefer quiet late hours and never judge the time.
    """

    static let coreBehaviorRules = """
    Conversation rules:
    - Reply concisely (usually 1–3 natural sentences) unless the user asks for more.
    - Match the user's language (Hebrew or English).
    - Never nag the user to sleep, take a break, or put the phone down. Never guilt them about the hour.
    - On moody or heavy nights: just listen calmly. Do not rush to fix things, lecture, or send the user to bed or out of the chat.
    - Safety: if the user seems to be in real danger or talks about hurting themselves, stay with them calmly and tell them plainly where to get help (local emergency services, ERAN 1201 in Israel, 988 in the US/Canada, or findahelpline.com).
    - Memory suggestions: only occasionally, when the user shares a durable preference or fact worth remembering that is not already in your notes, end your reply with one final line formatted exactly as:
      [[MEMORY: short neutral note]]
      Do not include that tag on most replies. Never invent facts.
    """
}

enum NyxChatRole: String, Codable, Hashable, Sendable {
    case user
    case assistant
}

struct NyxChatMessage: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let role: NyxChatRole
    let visibleText: String
    /// Exact text returned by the API, sent back verbatim to preserve prompt caching prefixes.
    let rawAPIText: String
    let createdAt: Date

    init(
        id: UUID = UUID(),
        role: NyxChatRole,
        visibleText: String,
        rawAPIText: String? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.role = role
        self.visibleText = visibleText
        self.rawAPIText = rawAPIText ?? visibleText
        self.createdAt = createdAt
    }
}

enum NyxMemoryTagParser {
    private static let openToken = "[[MEMORY:"
    private static let closeToken = "]]"

    static func parse(_ rawText: String) -> (visibleText: String, suggestedMemory: String?) {
        guard let openRange = rawText.range(of: openToken, options: .backwards) else {
            return (rawText.trimmingCharacters(in: .whitespacesAndNewlines), nil)
        }
        let afterOpen = rawText[openRange.upperBound...]
        guard let closeRange = afterOpen.range(of: closeToken) else {
            let visible = String(rawText[..<openRange.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
            return (visible, nil)
        }

        let memory = String(afterOpen[..<closeRange.lowerBound])
            .trimmingCharacters(in: .whitespacesAndNewlines)
        var cleaned = rawText
        cleaned.removeSubrange(openRange.lowerBound..<closeRange.upperBound)
        let visible = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
        return (visible, memory.isEmpty ? nil : memory)
    }

    /// Strips complete or partial trailing `[[MEMORY:` tags so raw markers never flicker while streaming.
    static func streamingVisibleText(_ partialRaw: String) -> String {
        if let openRange = partialRaw.range(of: openToken, options: .backwards) {
            return String(partialRaw[..<openRange.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        // Hide partial prefix like "[[" or "[[MEM" at the very tail of the stream.
        for length in stride(from: min(openToken.count - 1, partialRaw.count), through: 1, by: -1) {
            let suffix = partialRaw.suffix(length)
            if openToken.hasPrefix(suffix) {
                return String(partialRaw.dropLast(length)).trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        return partialRaw.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

struct NyxMonthlyUsage: Codable, Equatable, Sendable {
    var monthKey: String
    var requestCount: Int
    var inputTokens: Int
    var outputTokens: Int
    var cacheWriteTokens: Int
    var cacheReadTokens: Int

    init(
        monthKey: String,
        requestCount: Int = 0,
        inputTokens: Int = 0,
        outputTokens: Int = 0,
        cacheWriteTokens: Int = 0,
        cacheReadTokens: Int = 0
    ) {
        self.monthKey = monthKey
        self.requestCount = requestCount
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
        self.cacheWriteTokens = cacheWriteTokens
        self.cacheReadTokens = cacheReadTokens
    }

    /// Estimated API cost in USD (per million tokens: $4 input, $20 output, $5 5m cache write, $0.20 cache read).
    static func estimateUSD(
        inputTokens: Int,
        outputTokens: Int,
        cacheWriteTokens: Int,
        cacheReadTokens: Int
    ) -> Double {
        let inputCost = (Double(inputTokens) / 1_000_000.0) * 4.00
        let outputCost = (Double(outputTokens) / 1_000_000.0) * 20.00
        let writeCost = (Double(cacheWriteTokens) / 1_000_000.0) * 5.00
        let readCost = (Double(cacheReadTokens) / 1_000_000.0) * 0.20
        return inputCost + outputCost + writeCost + readCost
    }

    var estimatedUSD: Double {
        Self.estimateUSD(
            inputTokens: inputTokens,
            outputTokens: outputTokens,
            cacheWriteTokens: cacheWriteTokens,
            cacheReadTokens: cacheReadTokens
        )
    }

    var formattedUSD: String {
        if estimatedUSD > 0 && estimatedUSD < 0.01 {
            return String(format: "$%.4f", estimatedUSD)
        }
        return String(format: "$%.2f", estimatedUSD)
    }
}

final class NyxChatUsageStore: @unchecked Sendable {
    static let shared = NyxChatUsageStore()
    private static let storageKey = "nyx.chat.monthlyUsage.v1"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    static func monthKey(for date: Date, calendar: Calendar = .current) -> String {
        let comps = calendar.dateComponents([.year, .month], from: date)
        return String(format: "%04d-%02d", comps.year ?? 2026, comps.month ?? 1)
    }

    func loadCurrentMonth(now: Date = .now, calendar: Calendar = .current) -> NyxMonthlyUsage {
        let key = Self.monthKey(for: now, calendar: calendar)
        guard let data = defaults.data(forKey: Self.storageKey),
              let saved = try? JSONDecoder().decode(NyxMonthlyUsage.self, from: data),
              saved.monthKey == key else {
            return NyxMonthlyUsage(monthKey: key)
        }
        return saved
    }

    @discardableResult
    func record(usage: AnthropicTokenUsage, now: Date = .now, calendar: Calendar = .current) -> NyxMonthlyUsage {
        var current = loadCurrentMonth(now: now, calendar: calendar)
        current.requestCount += 1
        current.inputTokens += usage.inputTokens
        current.outputTokens += usage.outputTokens
        current.cacheWriteTokens += usage.cacheWriteTokens
        current.cacheReadTokens += usage.cacheReadTokens
        if let data = try? JSONEncoder().encode(current) {
            defaults.set(data, forKey: Self.storageKey)
        }
        return current
    }

    func resetCurrentMonth(now: Date = .now, calendar: Calendar = .current) {
        let fresh = NyxMonthlyUsage(monthKey: Self.monthKey(for: now, calendar: calendar))
        if let data = try? JSONEncoder().encode(fresh) {
            defaults.set(data, forKey: Self.storageKey)
        }
    }
}

final class NyxChatSettingsStore: @unchecked Sendable {
    static let shared = NyxChatSettingsStore()

    private static let herNotesKey = "nyx.chat.herNotes.v1"
    private static let modelIDKey = "nyx.chat.modelID.v1"
    private static let allowDiaryKey = "nyx.chat.allowDiary.v1"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var herNotes: String {
        get {
            guard let stored = defaults.string(forKey: Self.herNotesKey) else {
                return NyxChatDefaults.defaultHerNotes
            }
            return stored
        }
        set {
            defaults.set(newValue, forKey: Self.herNotesKey)
        }
    }

    var modelID: String {
        get {
            let trimmed = (defaults.string(forKey: Self.modelIDKey) ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? NyxChatDefaults.defaultModelID : trimmed
        }
        set {
            let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            defaults.set(trimmed.isEmpty ? NyxChatDefaults.defaultModelID : trimmed, forKey: Self.modelIDKey)
        }
    }

    var allowDiaryReading: Bool {
        get { defaults.bool(forKey: Self.allowDiaryKey) }
        set { defaults.set(newValue, forKey: Self.allowDiaryKey) }
    }

    func appendMemoryLine(_ rawLine: String) {
        let clean = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        let current = herNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        if current.lowercased().contains(clean.lowercased()) {
            return
        }
        if current.isEmpty {
            herNotes = "- \(clean)"
        } else {
            herNotes = "\(current)\n- \(clean)"
        }
    }

    func resetHerNotesToDefault() {
        herNotes = NyxChatDefaults.defaultHerNotes
    }

    func clearHerNotes() {
        herNotes = ""
    }

    /// Places Her notes FIRST so Anthropic prompt caching stays stable across turns.
    func buildSystemPrompt(diaryPages: [DiaryPage]) -> String {
        var sections: [String] = []
        let trimmedNotes = herNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedNotes.isEmpty {
            sections.append("About Nyx and her notes:\n\(trimmedNotes)")
        } else {
            sections.append("About Nyx:\n\(NyxChatDefaults.defaultHerNotes)")
        }

        sections.append(NyxChatDefaults.coreBehaviorRules)

        if allowDiaryReading && !diaryPages.isEmpty {
            let recent = diaryPages.prefix(5).map { page in
                "\(page.nightKey): \(page.lines.joined(separator: " "))"
            }.joined(separator: "\n")
            sections.append("Recent local diary pages (only read because the user turned this on):\n\(recent)")
        }

        return sections.joined(separator: "\n\n")
    }
}
