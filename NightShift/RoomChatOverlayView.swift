import SwiftUI

/// Floating in-room chat interface: older messages scroll above Nyx's live streaming bubble
/// while her twilight room stays softly visible behind and below.
struct RoomChatOverlayView: View {
    @Bindable var controller: NyxChatController
    let onOpenSettings: () -> Void

    @State private var draftText = ""
    @FocusState private var isComposerFocused: Bool

    private let goldPill = Color(red: 1.000, green: 0.890, blue: 0.490)    // #ffe37d
    private let nyxBubble = Color(red: 0.133, green: 0.106, blue: 0.235)   // #221b3c
    private let userBubble = Color(red: 0.310, green: 0.243, blue: 0.541)  // #4f3e8a
    private let darkInk = Color(red: 0.090, green: 0.071, blue: 0.145)

    private var olderMessages: [NyxChatMessage] {
        guard let last = controller.messages.last else { return [] }
        if controller.isStreaming {
            return controller.messages
        }
        return last.role == .assistant ? Array(controller.messages.dropLast()) : controller.messages
    }

    private var featuredAssistantText: String? {
        if controller.isStreaming {
            return controller.streamingVisibleText.isEmpty ? "…" : controller.streamingVisibleText
        }
        if let last = controller.messages.last, last.role == .assistant {
            return last.visibleText
        }
        return nil
    }

    var body: some View {
        VStack(spacing: 10) {
            topHeader

            // Subtle upper backdrop gradient so scrolling history stays effortless to read
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 8) {
                        if olderMessages.isEmpty && featuredAssistantText == nil && controller.honestErrorLine == nil {
                            emptyRoomPrompt
                                .padding(.top, 12)
                        }

                        ForEach(olderMessages) { message in
                            messageRow(message)
                                .id(message.id)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                }
                .frame(maxHeight: 290)
                .background(
                    LinearGradient(
                        colors: [Color.black.opacity(0.46), Color.black.opacity(0.20), Color.clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                )
                .onChange(of: olderMessages.count) { _, _ in
                    if let lastID = olderMessages.last?.id {
                        withAnimation(.easeOut(duration: 0.2)) {
                            proxy.scrollTo(lastID, anchor: .bottom)
                        }
                    }
                }
            }

            // Nyx's featured reply / streaming bubble floating right above her in the room
            if let text = featuredAssistantText {
                featuredBubble(text: text, isStreaming: controller.isStreaming)
                    .padding(.horizontal, 16)
            }

            // Honest error banner (never invents an answer)
            if let errorLine = controller.honestErrorLine {
                errorBanner(errorLine)
                    .padding(.horizontal, 16)
            }

            // Optional Yes / No memory suggestion bar
            if let suggestion = controller.pendingMemorySuggestion {
                memorySuggestionCard(suggestion)
                    .padding(.horizontal, 16)
            }

            Spacer(minLength: 24)

            composerBar
                .padding(.horizontal, 14)
                .padding(.bottom, 10)
        }
        .padding(.top, 8)
        .background(
            Color.black.opacity(0.18)
                .ignoresSafeArea()
                .allowsHitTesting(false)
        )
    }

    private var topHeader: some View {
        HStack(spacing: 8) {
            Text("Talk to Nyx")
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Color.black.opacity(0.56))
                .clipShape(Capsule())

            Spacer()

            Button {
                controller.startNewChat()
            } label: {
                Text("New chat")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.9))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 7)
                    .background(Color.black.opacity(0.56))
                    .clipShape(Capsule())
            }
            .accessibilityLabel("Start a new chat with Nyx")

            Button {
                onOpenSettings()
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(KeychainHelper.hasAPIKey ? .white.opacity(0.9) : goldPill)
                    .frame(width: 30, height: 30)
                    .background(Color.black.opacity(0.56))
                    .clipShape(Circle())
            }
            .accessibilityLabel("Open chat settings")

            Button {
                isComposerFocused = false
                controller.closeChat()
            } label: {
                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(Color.black.opacity(0.56))
                    .clipShape(Circle())
            }
            .accessibilityLabel("Close chat")
        }
        .padding(.horizontal, 16)
    }

    private var emptyRoomPrompt: some View {
        VStack(spacing: 6) {
            Text(KeychainHelper.hasAPIKey ? "Say whatever's on your mind." : "Add your Anthropic API key in Settings to talk to Nyx.")
                .font(.caption.weight(.medium))
                .foregroundStyle(.white.opacity(0.88))
                .multilineTextAlignment(.center)
            if !KeychainHelper.hasAPIKey {
                Button("Open Chat Settings") {
                    onOpenSettings()
                }
                .font(.caption.weight(.bold))
                .foregroundStyle(darkInk)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(goldPill)
                .clipShape(Capsule())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(nyxBubble.opacity(0.84))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func messageRow(_ message: NyxChatMessage) -> some View {
        let isUser = message.role == .user
        let isRTL = BidirectionalTextHelper.isRightToLeft(message.visibleText)
        return HStack {
            if isUser { Spacer(minLength: 44) }
            Text(message.visibleText)
                .font(.caption.weight(.medium))
                .foregroundStyle(.white.opacity(0.95))
                .multilineTextAlignment(isRTL ? .trailing : .leading)
                .environment(\.layoutDirection, isRTL ? .rightToLeft : .leftToRight)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(isUser ? userBubble.opacity(0.92) : nyxBubble.opacity(0.90))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            if !isUser { Spacer(minLength: 44) }
        }
    }

    private func featuredBubble(text: String, isStreaming: Bool) -> some View {
        let isRTL = BidirectionalTextHelper.isRightToLeft(text)
        return VStack(spacing: -1) {
            HStack(alignment: .top, spacing: 8) {
                Text(text)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(isRTL ? .trailing : .leading)
                    .frame(maxWidth: .infinity, alignment: isRTL ? .trailing : .leading)
                    .environment(\.layoutDirection, isRTL ? .rightToLeft : .leftToRight)

                if isStreaming {
                    ProgressView()
                        .controlSize(.mini)
                        .tint(goldPill)
                        .padding(.top, 3)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(nyxBubble.opacity(0.96))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color(red: 0.725, green: 0.659, blue: 1.0).opacity(0.60), lineWidth: 1.4)
            )

            ChatBubblePointer()
                .fill(nyxBubble.opacity(0.96))
                .frame(width: 14, height: 8)
        }
        .shadow(color: .black.opacity(0.36), radius: 10, y: 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Nyx says: \(text)")
    }

    private func errorBanner(_ line: String) -> some View {
        VStack(spacing: 8) {
            Text(line)
                .font(.caption.weight(.medium))
                .foregroundStyle(.white.opacity(0.95))
                .multilineTextAlignment(.center)
            if line.contains("API key") {
                Button("Open Chat Settings") {
                    onOpenSettings()
                }
                .font(.caption2.weight(.bold))
                .foregroundStyle(darkInk)
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(goldPill)
                .clipShape(Capsule())
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(Color(red: 0.34, green: 0.14, blue: 0.22).opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.white.opacity(0.18), lineWidth: 1)
        )
    }

    private func memorySuggestionCard(_ suggestion: String) -> some View {
        let isRTL = BidirectionalTextHelper.isRightToLeft(suggestion)
        return VStack(alignment: .leading, spacing: 8) {
            Text("Remember in Her notes?")
                .font(.caption2.weight(.bold))
                .foregroundStyle(goldPill)
            Text(suggestion)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.92))
                .frame(maxWidth: .infinity, alignment: isRTL ? .trailing : .leading)
                .environment(\.layoutDirection, isRTL ? .rightToLeft : .leftToRight)
            HStack(spacing: 8) {
                Button {
                    controller.approveMemorySuggestion()
                } label: {
                    Text("Yes")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(darkInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(goldPill)
                        .clipShape(Capsule())
                }
                .accessibilityLabel("Save memory note")

                Button {
                    controller.declineMemorySuggestion()
                } label: {
                    Text("No")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.14))
                        .clipShape(Capsule())
                }
                .accessibilityLabel("Dismiss memory suggestion")
            }
        }
        .padding(12)
        .background(nyxBubble.opacity(0.96))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(goldPill.opacity(0.45), lineWidth: 1)
        )
    }

    private var composerBar: some View {
        let isRTL = BidirectionalTextHelper.isRightToLeft(draftText)
        let canSend = !draftText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !controller.isStreaming

        return HStack(alignment: .bottom, spacing: 8) {
            TextField("Write to Nyx…", text: $draftText, axis: .vertical)
                .lineLimit(1...4)
                .focused($isComposerFocused)
                .textFieldStyle(.plain)
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .environment(\.layoutDirection, isRTL ? .rightToLeft : .leftToRight)
                .background(nyxBubble.opacity(0.94))
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color.white.opacity(0.16), lineWidth: 1)
                )
                .accessibilityLabel("Message to Nyx")

            Button {
                let text = draftText
                draftText = ""
                controller.sendMessage(text)
            } label: {
                Image(systemName: "arrow.up")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(canSend ? darkInk : .white.opacity(0.45))
                    .frame(width: 40, height: 40)
                    .background(canSend ? goldPill : Color.white.opacity(0.12))
                    .clipShape(Circle())
            }
            .disabled(!canSend)
            .accessibilityLabel("Send message to Nyx")
        }
    }
}

private struct ChatBubblePointer: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}
