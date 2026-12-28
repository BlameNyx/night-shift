import SwiftUI

struct ChatSettingsSheetView: View {
    @Bindable var controller: NyxChatController
    @Environment(\.dismiss) private var dismiss

    @State private var apiKeyDraft = ""
    @State private var hasKey = KeychainHelper.hasAPIKey
    @State private var keyStatusMessage: String?
    @State private var herNotesDraft = ""
    @State private var modelDraft = ""
    @State private var allowDiaryReading = false
    @State private var notesStatusMessage: String?

    private let panelNavy = Color(red: 0.086, green: 0.071, blue: 0.165)   // #16122a
    private let cardSurface = Color(red: 0.133, green: 0.110, blue: 0.239) // #221c3d
    private let goldPill = Color(red: 1.000, green: 0.890, blue: 0.490)    // #ffe37d
    private let violetPill = Color(red: 0.294, green: 0.235, blue: 0.502)  // #4b3c80
    private let darkInk = Color(red: 0.090, green: 0.071, blue: 0.145)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    apiKeySection
                    costSection
                    herNotesSection
                    diarySection
                    modelSection
                }
                .padding(18)
            }
            .background(panelNavy.ignoresSafeArea())
            .navigationTitle("Chat Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .toolbarBackground(panelNavy, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .onAppear {
                hasKey = KeychainHelper.hasAPIKey
                herNotesDraft = controller.settingsStore.herNotes
                modelDraft = controller.settingsStore.modelID
                allowDiaryReading = controller.settingsStore.allowDiaryReading
                controller.reloadUsage()
            }
        }
    }

    // MARK: - API Key (Keychain only)

    private var apiKeySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Anthropic API Key")
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                Text(hasKey ? "Saved on iPhone" : "Not set")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(hasKey ? darkInk : .white.opacity(0.8))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(hasKey ? Color(red: 0.58, green: 0.92, blue: 0.72) : Color.white.opacity(0.14))
                    .clipShape(Capsule())
            }

            Text("Before sending your first message, set a monthly spending limit in the Claude Console. Your key stays strictly in this iPhone's Keychain — never synced, logged, or put on GitHub.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.70))

            SecureField("Paste sk-ant-… key here", text: $apiKeyDraft)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(12)
                .background(Color.black.opacity(0.28))
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityLabel("Anthropic API key")

            HStack(spacing: 10) {
                Button {
                    let saved = KeychainHelper.saveAPIKey(apiKeyDraft)
                    apiKeyDraft = ""
                    hasKey = KeychainHelper.hasAPIKey
                    keyStatusMessage = saved ? "Saved securely in Keychain." : "Key was empty or could not be saved."
                } label: {
                    Text("Save Key")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(darkInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(apiKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? goldPill.opacity(0.45) : goldPill)
                        .clipShape(Capsule())
                }
                .disabled(apiKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                if hasKey {
                    Button {
                        KeychainHelper.deleteAPIKey()
                        hasKey = KeychainHelper.hasAPIKey
                        keyStatusMessage = "Removed from Keychain."
                    } label: {
                        Text("Remove")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Color.white.opacity(0.12))
                            .clipShape(Capsule())
                    }
                }
            }

            if let keyStatusMessage {
                Text(keyStatusMessage)
                    .font(.caption2)
                    .foregroundStyle(goldPill)
            }
        }
        .padding(16)
        .background(cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Monthly Cost Estimate

    private var costSection: some View {
        let usage = controller.monthlyUsage
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("This Month (Est.)")
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                Text(usage.formattedUSD)
                    .font(.title3.weight(.bold).monospacedDigit())
                    .foregroundStyle(goldPill)
            }

            Text("\(usage.monthKey) • \(usage.requestCount) replies • In \(usage.inputTokens) • Out \(usage.outputTokens) • Cache W \(usage.cacheWriteTokens) / R \(usage.cacheReadTokens)")
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.white.opacity(0.66))

            Text("Rough estimate from Anthropic token counts. Check the Claude Console for your exact bill.")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.52))

            Button("Reset counter") {
                controller.usageStore.resetCurrentMonth()
                controller.reloadUsage()
            }
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.white.opacity(0.75))
        }
        .padding(16)
        .background(cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Her Notes

    private var herNotesSection: some View {
        let isRTL = BidirectionalTextHelper.isRightToLeft(herNotesDraft)
        return VStack(alignment: .leading, spacing: 10) {
            Text("Her notes")
                .font(.headline)
                .foregroundStyle(.white)

            Text("Stored only on this iPhone (sent with your chat messages to Anthropic). Changes apply starting on your next New chat so prompt caching stays intact.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.66))

            TextEditor(text: $herNotesDraft)
                .frame(minHeight: 120)
                .scrollContentBackground(.hidden)
                .padding(8)
                .background(Color.black.opacity(0.28))
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .environment(\.layoutDirection, isRTL ? .rightToLeft : .leftToRight)
                .accessibilityLabel("Her notes")

            HStack(spacing: 8) {
                Button {
                    controller.settingsStore.herNotes = herNotesDraft
                    notesStatusMessage = "Saved. Takes effect on your next New chat."
                } label: {
                    Text("Save Notes")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(darkInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(goldPill)
                        .clipShape(Capsule())
                }

                Button {
                    controller.settingsStore.resetHerNotesToDefault()
                    herNotesDraft = controller.settingsStore.herNotes
                    notesStatusMessage = "Reset to neutral default."
                } label: {
                    Text("Default")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(violetPill)
                        .clipShape(Capsule())
                }

                Button {
                    controller.settingsStore.clearHerNotes()
                    herNotesDraft = ""
                    notesStatusMessage = "Cleared."
                } label: {
                    Text("Clear")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.8))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(Color.white.opacity(0.12))
                        .clipShape(Capsule())
                }
            }

            if let notesStatusMessage {
                Text(notesStatusMessage)
                    .font(.caption2)
                    .foregroundStyle(goldPill)
            }
        }
        .padding(16)
        .background(cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Opt-in Diary Reading

    private var diarySection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Toggle(isOn: $allowDiaryReading) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Let Nyx read my diary")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    Text("Off by default. When on, up to 5 recent local diary pages are included when starting a new chat.")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.62))
                }
            }
            .tint(goldPill)
            .onChange(of: allowDiaryReading) { _, enabled in
                controller.settingsStore.allowDiaryReading = enabled
            }
        }
        .padding(16)
        .background(cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Model

    private var modelSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Model")
                .font(.headline)
                .foregroundStyle(.white)

            HStack(spacing: 8) {
                TextField(NyxChatDefaults.defaultModelID, text: $modelDraft)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(10)
                    .background(Color.black.opacity(0.28))
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .onSubmit {
                        controller.settingsStore.modelID = modelDraft
                        modelDraft = controller.settingsStore.modelID
                    }
                    .accessibilityLabel("Claude model identifier")

                Button("Reset") {
                    controller.settingsStore.modelID = NyxChatDefaults.defaultModelID
                    modelDraft = NyxChatDefaults.defaultModelID
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(goldPill)
            }

            Button("Save Model") {
                controller.settingsStore.modelID = modelDraft
                modelDraft = controller.settingsStore.modelID
            }
            .font(.caption.weight(.bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(violetPill)
            .clipShape(Capsule())

            Text("Effort: \(NyxChatDefaults.effortLevel) • Prompt caching: on (ephemeral)")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.55))
        }
        .padding(16)
        .background(cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
