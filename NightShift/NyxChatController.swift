import Foundation
import Observation

@MainActor
@Observable
final class NyxChatController {
    var isChatOpen = false
    private(set) var messages: [NyxChatMessage] = []
    private(set) var streamingVisibleText = ""
    private(set) var isStreaming = false
    private(set) var pendingMemorySuggestion: String?
    private(set) var honestErrorLine: String?
    private(set) var monthlyUsage: NyxMonthlyUsage

    let settingsStore: NyxChatSettingsStore
    let usageStore: NyxChatUsageStore
    private let client = AnthropicMessagesClient()
    private let defaults: UserDefaults
    private let messagesKey = "nyx.chat.messages.v1"
    private let maxStoredMessages = 60

    /// Frozen on the first message of each chat session so Her notes never mutate mid-chat (prompt caching).
    private var frozenSessionSystemPrompt: String?
    private var streamTask: Task<Void, Never>?

    init(
        settingsStore: NyxChatSettingsStore = .shared,
        usageStore: NyxChatUsageStore = .shared,
        defaults: UserDefaults = .standard
    ) {
        self.settingsStore = settingsStore
        self.usageStore = usageStore
        self.defaults = defaults
        self.monthlyUsage = usageStore.loadCurrentMonth()
        self.messages = Self.loadMessages(from: defaults, key: messagesKey)
    }

    func openChat() {
        monthlyUsage = usageStore.loadCurrentMonth()
        isChatOpen = true
    }

    func closeChat() {
        isChatOpen = false
    }

    func startNewChat() {
        streamTask?.cancel()
        streamTask = nil
        isStreaming = false
        streamingVisibleText = ""
        pendingMemorySuggestion = nil
        honestErrorLine = nil
        frozenSessionSystemPrompt = nil
        messages.removeAll()
        persistMessages()
    }

    func reloadUsage() {
        monthlyUsage = usageStore.loadCurrentMonth()
    }

    func sendMessage(_ rawInput: String) {
        let trimmed = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isStreaming else { return }

        guard let apiKey = KeychainHelper.loadAPIKey() else {
            honestErrorLine = NyxChatError.missingAPIKey.localizedDescription
            return
        }

        if frozenSessionSystemPrompt == nil {
            frozenSessionSystemPrompt = settingsStore.buildSystemPrompt(
                diaryPages: NightJournalStore.shared.diaryPages
            )
        }
        let systemPrompt = frozenSessionSystemPrompt ?? settingsStore.buildSystemPrompt(diaryPages: [])
        let model = settingsStore.modelID

        let userMessage = NyxChatMessage(role: .user, visibleText: trimmed, rawAPIText: trimmed)
        messages.append(userMessage)
        trimAndPersist()

        honestErrorLine = nil
        pendingMemorySuggestion = nil
        streamingVisibleText = ""
        isStreaming = true

        let historySnapshot = messages

        streamTask?.cancel()
        streamTask = Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let result = try await self.client.streamReply(
                    apiKey: apiKey,
                    model: model,
                    systemPrompt: systemPrompt,
                    messages: historySnapshot
                ) { partialRaw in
                    self.streamingVisibleText = NyxMemoryTagParser.streamingVisibleText(partialRaw)
                }

                let parsed = NyxMemoryTagParser.parse(result.rawText)
                let visible = parsed.visibleText.isEmpty ? "…" : parsed.visibleText
                let assistantMsg = NyxChatMessage(
                    role: .assistant,
                    visibleText: visible,
                    rawAPIText: result.rawText
                )
                self.messages.append(assistantMsg)
                self.trimAndPersist()
                self.pendingMemorySuggestion = parsed.suggestedMemory
                self.monthlyUsage = self.usageStore.record(usage: result.usage)
            } catch is CancellationError {
                // User started a new chat or closed stream cleanly.
            } catch let chatError as NyxChatError {
                self.honestErrorLine = chatError.localizedDescription
            } catch {
                self.honestErrorLine = NyxChatError.unexpected(error.localizedDescription).localizedDescription
            }

            self.streamingVisibleText = ""
            self.isStreaming = false
            self.streamTask = nil
        }
    }

    func approveMemorySuggestion() {
        guard let suggestion = pendingMemorySuggestion else { return }
        settingsStore.appendMemoryLine(suggestion)
        pendingMemorySuggestion = nil
    }

    func declineMemorySuggestion() {
        pendingMemorySuggestion = nil
    }

    private func trimAndPersist() {
        if messages.count > maxStoredMessages {
            messages = Array(messages.suffix(maxStoredMessages))
        }
        persistMessages()
    }

    private func persistMessages() {
        if let data = try? JSONEncoder().encode(messages) {
            defaults.set(data, forKey: messagesKey)
        }
    }

    private static func loadMessages(from defaults: UserDefaults, key: String) -> [NyxChatMessage] {
        guard let data = defaults.data(forKey: key),
              let decoded = try? JSONDecoder().decode([NyxChatMessage].self, from: data) else {
            return []
        }
        return decoded
    }
}
