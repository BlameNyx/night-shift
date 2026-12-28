import Foundation

struct AnthropicTokenUsage: Equatable, Sendable {
    var inputTokens: Int
    var outputTokens: Int
    var cacheWriteTokens: Int
    var cacheReadTokens: Int

    init(
        inputTokens: Int = 0,
        outputTokens: Int = 0,
        cacheWriteTokens: Int = 0,
        cacheReadTokens: Int = 0
    ) {
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
        self.cacheWriteTokens = cacheWriteTokens
        self.cacheReadTokens = cacheReadTokens
    }
}

enum NyxChatError: LocalizedError, Equatable, Sendable {
    case missingAPIKey
    case unauthorized
    case creditExhausted
    case rateLimited
    case offline
    case serverBusy
    case declined
    case unexpected(String)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            "No API key saved yet. Add your Anthropic key in Chat Settings."
        case .unauthorized:
            "That API key wasn't accepted. Check it in Chat Settings."
        case .creditExhausted:
            "Your Anthropic credit or spending limit is used up."
        case .rateLimited:
            "Too many messages right now. Try again in a moment."
        case .offline:
            "No internet connection right now."
        case .serverBusy:
            "Claude's API is busy right now. Try again in a moment."
        case .declined:
            "I couldn't answer that one."
        case .unexpected(let detail):
            "Couldn't get a reply: \(detail)"
        }
    }
}

enum AnthropicRequestBuilder {
    static func buildPayload(
        model: String,
        systemPrompt: String,
        messages: [NyxChatMessage],
        maxTokens: Int = 1024
    ) throws -> Data {
        let payloadMessages: [[String: String]] = messages.map { msg in
            ["role": msg.role.rawValue, "content": msg.rawAPIText]
        }

        let body: [String: Any] = [
            "model": model,
            "max_tokens": maxTokens,
            "stream": true,
            "output_config": ["effort": NyxChatDefaults.effortLevel],
            "cache_control": ["type": "ephemeral"],
            "system": [
                [
                    "type": "text",
                    "text": systemPrompt,
                    "cache_control": ["type": "ephemeral"],
                ]
            ],
            "messages": payloadMessages,
        ]
        return try JSONSerialization.data(withJSONObject: body)
    }
}

enum AnthropicSSEEvent: Equatable, Sendable {
    case messageStart(AnthropicTokenUsage)
    case textDelta(String)
    case messageDelta(outputTokens: Int, stopReason: String?)
    case error(type: String, message: String)
    case messageStop
}

enum AnthropicSSEParser {
    static func parseDataLine(_ line: String) -> AnthropicSSEEvent? {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("data:") else { return nil }
        let jsonString = trimmed.dropFirst(5).trimmingCharacters(in: .whitespaces)
        guard !jsonString.isEmpty,
              jsonString != "[DONE]",
              let data = jsonString.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let type = object["type"] as? String else {
            return nil
        }

        switch type {
        case "message_start":
            let message = object["message"] as? [String: Any]
            let usage = message?["usage"] as? [String: Any]
            return .messageStart(AnthropicTokenUsage(
                inputTokens: usage?["input_tokens"] as? Int ?? 0,
                outputTokens: usage?["output_tokens"] as? Int ?? 0,
                cacheWriteTokens: usage?["cache_creation_input_tokens"] as? Int ?? 0,
                cacheReadTokens: usage?["cache_read_input_tokens"] as? Int ?? 0
            ))

        case "content_block_delta":
            guard let delta = object["delta"] as? [String: Any],
                  delta["type"] as? String == "text_delta",
                  let text = delta["text"] as? String else {
                return nil
            }
            return .textDelta(text)

        case "message_delta":
            let delta = object["delta"] as? [String: Any]
            let usage = object["usage"] as? [String: Any]
            let stopReason = delta?["stop_reason"] as? String
            let outputTokens = usage?["output_tokens"] as? Int ?? 0
            return .messageDelta(outputTokens: outputTokens, stopReason: stopReason)

        case "error":
            let errObj = object["error"] as? [String: Any]
            let errType = errObj?["type"] as? String ?? "api_error"
            let errMsg = errObj?["message"] as? String ?? "Unknown API error."
            return .error(type: errType, message: errMsg)

        case "message_stop":
            return .messageStop

        default:
            return nil
        }
    }
}

struct AnthropicMessagesClient: Sendable {
    func streamReply(
        apiKey: String,
        model: String,
        systemPrompt: String,
        messages: [NyxChatMessage],
        onDelta: @MainActor @Sendable (String) -> Void
    ) async throws -> (rawText: String, usage: AnthropicTokenUsage) {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else {
            throw NyxChatError.missingAPIKey
        }

        let payload = try AnthropicRequestBuilder.buildPayload(
            model: model,
            systemPrompt: systemPrompt,
            messages: messages
        )

        var request = URLRequest(url: NyxChatDefaults.messagesEndpoint)
        request.httpMethod = "POST"
        request.httpBody = payload
        request.timeoutInterval = 60
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.setValue(trimmedKey, forHTTPHeaderField: "x-api-key")
        request.setValue(NyxChatDefaults.anthropicVersion, forHTTPHeaderField: "anthropic-version")

        let bytes: URLSession.AsyncBytes
        let response: URLResponse
        do {
            (bytes, response) = try await URLSession.shared.bytes(for: request)
        } catch let urlError as URLError {
            if urlError.code == .cancelled {
                throw CancellationError()
            }
            throw NyxChatError.offline
        } catch {
            throw NyxChatError.unexpected(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw NyxChatError.unexpected("Unexpected response from server.")
        }

        if !(200...299).contains(http.statusCode) {
            var errorBody = ""
            do {
                for try await line in bytes.lines {
                    errorBody.append(line)
                    if errorBody.count > 2048 { break }
                }
            } catch {}
            throw mapHTTPError(statusCode: http.statusCode, body: errorBody)
        }

        var accumulated = ""
        var usage = AnthropicTokenUsage()
        var stopReason: String?

        do {
            for try await line in bytes.lines {
                try Task.checkCancellation()
                guard let event = AnthropicSSEParser.parseDataLine(line) else { continue }
                switch event {
                case .messageStart(let startUsage):
                    usage = startUsage
                case .textDelta(let delta):
                    accumulated.append(delta)
                    await onDelta(accumulated)
                case .messageDelta(let outputTokens, let reason):
                    if outputTokens > 0 {
                        usage.outputTokens = outputTokens
                    }
                    if let reason {
                        stopReason = reason
                    }
                case .error(let errType, let errMessage):
                    throw mapStreamError(type: errType, message: errMessage)
                case .messageStop:
                    break
                }
            }
        } catch let chatErr as NyxChatError {
            throw chatErr
        } catch is CancellationError {
            throw CancellationError()
        } catch let urlError as URLError {
            if urlError.code == .cancelled {
                throw CancellationError()
            }
            throw NyxChatError.offline
        } catch {
            throw NyxChatError.unexpected(error.localizedDescription)
        }

        let trimmed = accumulated.trimmingCharacters(in: .whitespacesAndNewlines)
        if stopReason == "refusal" || trimmed.isEmpty {
            throw NyxChatError.declined
        }
        return (accumulated, usage)
    }

    private func mapHTTPError(statusCode: Int, body: String) -> NyxChatError {
        let lower = body.lowercased()
        switch statusCode {
        case 401, 403:
            return .unauthorized
        case 402:
            return .creditExhausted
        case 429:
            return .rateLimited
        case 500, 502, 503, 504, 529:
            return .serverBusy
        case 400:
            if lower.contains("credit") || lower.contains("billing") || lower.contains("balance") || lower.contains("spend") {
                return .creditExhausted
            }
            if let data = body.data(using: .utf8),
               let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let err = obj["error"] as? [String: Any],
               let msg = err["message"] as? String {
                return .unexpected(msg)
            }
            return .unexpected("Request rejected (HTTP 400).")
        default:
            return .unexpected("HTTP \(statusCode)")
        }
    }

    private func mapStreamError(type: String, message: String) -> NyxChatError {
        let lower = (type + " " + message).lowercased()
        if lower.contains("overloaded") {
            return .serverBusy
        }
        if lower.contains("rate_limit") {
            return .rateLimited
        }
        if lower.contains("credit") || lower.contains("billing") || lower.contains("balance") {
            return .creditExhausted
        }
        if lower.contains("auth") || lower.contains("permission") {
            return .unauthorized
        }
        return .unexpected(message)
    }
}
