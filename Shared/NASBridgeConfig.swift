import Foundation
import Security

/// Device-only Keychain storage for the NAS bridge secret (shared via App/extension context, never iCloud or logs).
public enum NASKeychainStore {
    private static let service = "dev.nyxnightshift.app.nas"
    private static let secretAccount = "nas-device-secret"

    public static var hasSecret: Bool {
        guard let secret = loadSecret() else { return false }
        return !secret.isEmpty
    }

    @discardableResult
    public static func saveSecret(_ rawSecret: String) -> Bool {
        let trimmed = rawSecret.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let data = trimmed.data(using: .utf8) else {
            return false
        }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: secretAccount,
        ]
        SecItemDelete(query as CFDictionary)

        var attrs = query
        attrs[kSecValueData as String] = data
        attrs[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(attrs as CFDictionary, nil) == errSecSuccess
    }

    public static func loadSecret() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: secretAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess,
              let data = item as? Data,
              let value = String(data: data, encoding: .utf8) else {
            return nil
        }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    public static func deleteSecret() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: secretAccount,
        ]
        SecItemDelete(query as CFDictionary)
    }
}

public struct NASLightState: Codable, Hashable, Sendable {
    public var configured: Bool
    public var isOn: Bool
    public var brightnessPercent: Int?
    public var rgbColor: [Int]?

    public init(
        configured: Bool = false,
        isOn: Bool = false,
        brightnessPercent: Int? = nil,
        rgbColor: [Int]? = nil
    ) {
        self.configured = configured
        self.isOn = isOn
        self.brightnessPercent = brightnessPercent
        self.rgbColor = rgbColor
    }
}

public struct NASClimateState: Codable, Hashable, Sendable {
    public var configured: Bool
    public var isOn: Bool
    public var mode: String
    public var targetTemp: Double?
    public var currentTemp: Double?

    public init(
        configured: Bool = false,
        isOn: Bool = false,
        mode: String = "off",
        targetTemp: Double? = nil,
        currentTemp: Double? = nil
    ) {
        self.configured = configured
        self.isOn = isOn
        self.mode = mode
        self.targetTemp = targetTemp
        self.currentTemp = currentTemp
    }

    public var shortLabel: String {
        guard configured else { return "A/C not configured" }
        guard isOn else { return "A/C off" }
        let modeText: String = switch mode.lowercased() {
        case "cool": "Cool"
        case "heat": "Heat"
        case "fan_only": "Fan"
        case "dry": "Dry"
        case "auto", "heat_cool": "Auto"
        default: mode.capitalized
        }
        if let targetTemp {
            return "A/C \(modeText) \(Int(targetTemp.rounded()))°"
        }
        return "A/C \(modeText)"
    }
}

public struct NASContainerInfo: Identifiable, Codable, Hashable, Sendable {
    public var id: String { name }
    public var name: String
    public var status: String
    public var isHealthy: Bool
    public var detail: String

    public init(name: String, status: String, isHealthy: Bool, detail: String) {
        self.name = name
        self.status = status
        self.isHealthy = isHealthy
        self.detail = detail
    }
}

public struct NASStatusSnapshot: Codable, Hashable, Sendable {
    public var isConnected: Bool
    public var checkedAt: Date
    public var isPlayingMusic: Bool
    public var nowPlayingTitle: String?
    public var nowPlayingArtist: String?
    public var lights: NASLightState?
    public var ac: NASClimateState?
    public var containers: [NASContainerInfo]
    public var troubledContainer: String?
    public var troubledReason: String?
    public var printerConnected: Bool
    public var printerMessage: String
    public var lastErrorMessage: String?

    public init(
        isConnected: Bool = false,
        checkedAt: Date = .now,
        isPlayingMusic: Bool = false,
        nowPlayingTitle: String? = nil,
        nowPlayingArtist: String? = nil,
        lights: NASLightState? = nil,
        ac: NASClimateState? = nil,
        containers: [NASContainerInfo] = [],
        troubledContainer: String? = nil,
        troubledReason: String? = nil,
        printerConnected: Bool = false,
        printerMessage: String = "No printer connected",
        lastErrorMessage: String? = nil
    ) {
        self.isConnected = isConnected
        self.checkedAt = checkedAt
        self.isPlayingMusic = isPlayingMusic
        self.nowPlayingTitle = nowPlayingTitle
        self.nowPlayingArtist = nowPlayingArtist
        self.lights = lights
        self.ac = ac
        self.containers = containers
        self.troubledContainer = troubledContainer
        self.troubledReason = troubledReason
        self.printerConnected = printerConnected
        self.printerMessage = printerMessage
        self.lastErrorMessage = lastErrorMessage
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.isConnected = try c.decodeIfPresent(Bool.self, forKey: .isConnected) ?? false
        self.checkedAt = try c.decodeIfPresent(Date.self, forKey: .checkedAt) ?? .now
        self.isPlayingMusic = try c.decodeIfPresent(Bool.self, forKey: .isPlayingMusic) ?? false
        self.nowPlayingTitle = try c.decodeIfPresent(String.self, forKey: .nowPlayingTitle)
        self.nowPlayingArtist = try c.decodeIfPresent(String.self, forKey: .nowPlayingArtist)
        self.lights = try c.decodeIfPresent(NASLightState.self, forKey: .lights)
        self.ac = try c.decodeIfPresent(NASClimateState.self, forKey: .ac)
        self.containers = try c.decodeIfPresent([NASContainerInfo].self, forKey: .containers) ?? []
        self.troubledContainer = try c.decodeIfPresent(String.self, forKey: .troubledContainer)
        self.troubledReason = try c.decodeIfPresent(String.self, forKey: .troubledReason)
        self.printerConnected = try c.decodeIfPresent(Bool.self, forKey: .printerConnected) ?? false
        self.printerMessage = try c.decodeIfPresent(String.self, forKey: .printerMessage) ?? "No printer connected"
        self.lastErrorMessage = try c.decodeIfPresent(String.self, forKey: .lastErrorMessage)
    }
}

public final class NASBridgeConfigStore: @unchecked Sendable {
    public static let shared = NASBridgeConfigStore()

    private static let baseURLKey = "nyx.nas.baseURL.v1"
    private static let cachedStatusKey = "nyx.nas.lastStatus.v1"

    private let defaults: UserDefaults

    public init(defaults: UserDefaults? = nil) {
        self.defaults = defaults ?? UserDefaults(suiteName: NightShiftConstants.appGroupID) ?? .standard
    }

    public static func normalizeBaseURL(_ raw: String) -> String {
        var trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        while trimmed.hasSuffix("/") {
            trimmed.removeLast()
        }
        return trimmed
    }

    public var baseURLString: String {
        get { Self.normalizeBaseURL(defaults.string(forKey: Self.baseURLKey) ?? "") }
        set { defaults.set(Self.normalizeBaseURL(newValue), forKey: Self.baseURLKey) }
    }

    public var baseURL: URL? {
        let str = baseURLString
        guard !str.isEmpty, let url = URL(string: str), let scheme = url.scheme?.lowercased(),
              scheme == "https" || scheme == "http" else {
            return nil
        }
        return url
    }

    public var lastStatus: NASStatusSnapshot? {
        get {
            guard let data = defaults.data(forKey: Self.cachedStatusKey),
                  let decoded = try? JSONDecoder().decode(NASStatusSnapshot.self, from: data) else {
                return nil
            }
            return decoded
        }
        set {
            if let newValue, let data = try? JSONEncoder().encode(newValue) {
                defaults.set(data, forKey: Self.cachedStatusKey)
            } else {
                defaults.removeObject(forKey: Self.cachedStatusKey)
            }
        }
    }
}
