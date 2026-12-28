import Foundation

/// Fixed allowlist of actions the iPhone can ask the NAS bridge to run (never free commands).
public enum NyxNASAction: Equatable, Sendable {
    case nextSong
    case toggleLights
    case toggleAC
    case restartContainer(String)

    public var path: String {
        switch self {
        case .nextSong: "/action/next-song"
        case .toggleLights: "/action/lights"
        case .toggleAC: "/action/ac-toggle"
        case .restartContainer: "/action/restart-container"
        }
    }

    public func jsonBody() throws -> Data {
        switch self {
        case .nextSong, .toggleLights, .toggleAC:
            return Data("{}".utf8)
        case .restartContainer(let name):
            return try JSONSerialization.data(withJSONObject: ["container": name])
        }
    }
}

public enum NASBridgeError: LocalizedError, Equatable, Sendable {
    case notConfigured
    case missingSecret
    case unauthorized
    case forbiddenContainer
    case unreachable
    case serverError(String)

    public var errorDescription: String? {
        switch self {
        case .notConfigured:
            "NAS bridge URL isn't set yet."
        case .missingSecret:
            "NAS device key isn't saved in Keychain yet."
        case .unauthorized:
            "NAS rejected the device key."
        case .forbiddenContainer:
            "That container isn't on the NAS allowlist."
        case .unreachable:
            "Can't reach the NAS right now."
        case .serverError(let detail):
            "NAS error: \(detail)"
        }
    }
}

/// Shared URLSession client safe to compile in both `NightShift` and `NightShiftWidget` (no `UIApplication`).
public final class NASBridgeClient: @unchecked Sendable {
    public static let shared = NASBridgeClient()

    private let configStore: NASBridgeConfigStore

    public init(configStore: NASBridgeConfigStore = .shared) {
        self.configStore = configStore
    }

    public var isConfigured: Bool {
        configStore.baseURL != nil && NASKeychainStore.hasSecret
    }

    public func registerTokens(activityToken: String?, pushToStartToken: String?) async throws {
        var payload: [String: String] = [:]
        if let activityToken, !activityToken.isEmpty {
            payload["activityPushToken"] = activityToken
        }
        if let pushToStartToken, !pushToStartToken.isEmpty {
            payload["pushToStartToken"] = pushToStartToken
        }
        guard !payload.isEmpty else { return }
        let body = try JSONSerialization.data(withJSONObject: payload)
        _ = try await sendRequest(method: "POST", path: "/tokens", body: body)
    }

    public func fetchStatus() async throws -> NASStatusSnapshot {
        let data = try await sendRequest(method: "GET", path: "/status", body: nil)
        let decoder = JSONDecoder()
        let decoded = try decoder.decode(NASStatusSnapshot.self, from: data)
        configStore.lastStatus = decoded
        return decoded
    }

    @discardableResult
    public func performAction(_ action: NyxNASAction) async throws -> String {
        let body = try action.jsonBody()
        let data = try await sendRequest(method: "POST", path: action.path, body: body)
        if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let message = obj["message"] as? String {
            return message
        }
        return "Done."
    }

    private func sendRequest(method: String, path: String, body: Data?) async throws -> Data {
        guard let baseURL = configStore.baseURL else {
            throw NASBridgeError.notConfigured
        }
        guard let secret = NASKeychainStore.loadSecret() else {
            throw NASBridgeError.missingSecret
        }
        guard let url = URL(string: baseURL.absoluteString + path) else {
            throw NASBridgeError.notConfigured
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.httpBody = body
        request.timeoutInterval = 10
        request.setValue("Bearer \(secret)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw NASBridgeError.unreachable
        }

        guard let http = response as? HTTPURLResponse else {
            throw NASBridgeError.unreachable
        }

        switch http.statusCode {
        case 200...299:
            return data
        case 401:
            throw NASBridgeError.unauthorized
        case 403:
            throw NASBridgeError.forbiddenContainer
        default:
            if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let message = obj["message"] as? String {
                throw NASBridgeError.serverError(message)
            }
            throw NASBridgeError.serverError("HTTP \(http.statusCode)")
        }
    }
}
