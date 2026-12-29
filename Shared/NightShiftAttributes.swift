import ActivityKit
import Foundation

public struct NightShiftAttributes: ActivityAttributes, Sendable {
    public struct ContentState: Codable, Hashable, Sendable {
        public var state: NyxIslandState
        public var title: String
        public var line: String
        public var trailingText: String
        public var hoodieColor: NyxHoodieColor
        public var outfit: NyxOutfit
        public var timerStartDate: Date?
        public var timerEndDate: Date?
        public var batteryPercent: Int?
        public var updatedAt: Date?
        public var dueThoughtID: String?
        public var targetContainer: String?

        public init(
            state: NyxIslandState = .idle,
            title: String? = nil,
            line: String? = nil,
            trailingText: String? = nil,
            hoodieColor: NyxHoodieColor = .gothicBlack,
            outfit: NyxOutfit = .hoodie,
            timerStartDate: Date? = nil,
            timerEndDate: Date? = nil,
            batteryPercent: Int? = nil,
            updatedAt: Date? = nil,
            dueThoughtID: String? = nil,
            targetContainer: String? = nil
        ) {
            self.state = state
            self.title = title ?? state.previewTitle
            self.line = line ?? state.previewLine
            self.trailingText = trailingText ?? state.previewTrailing
            self.hoodieColor = hoodieColor
            self.outfit = outfit
            self.timerStartDate = timerStartDate
            self.timerEndDate = timerEndDate
            self.batteryPercent = batteryPercent
            self.updatedAt = updatedAt
            self.dueThoughtID = dueThoughtID
            self.targetContainer = targetContainer
        }

        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            let state = try c.decodeIfPresent(NyxIslandState.self, forKey: .state) ?? .idle
            self.state = state
            self.title = try c.decodeIfPresent(String.self, forKey: .title) ?? state.previewTitle
            self.line = try c.decodeIfPresent(String.self, forKey: .line) ?? state.previewLine
            self.trailingText = try c.decodeIfPresent(String.self, forKey: .trailingText) ?? state.previewTrailing
            self.hoodieColor = try c.decodeIfPresent(NyxHoodieColor.self, forKey: .hoodieColor) ?? .gothicBlack
            self.outfit = try c.decodeIfPresent(NyxOutfit.self, forKey: .outfit) ?? .hoodie
            self.timerStartDate = try c.decodeIfPresent(Date.self, forKey: .timerStartDate)
            self.timerEndDate = try c.decodeIfPresent(Date.self, forKey: .timerEndDate)
            self.batteryPercent = try c.decodeIfPresent(Int.self, forKey: .batteryPercent)
            self.updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt)
            self.dueThoughtID = try c.decodeIfPresent(String.self, forKey: .dueThoughtID)
            self.targetContainer = try c.decodeIfPresent(String.self, forKey: .targetContainer)
        }

        public var isTimerActive: Bool {
            guard state == .timer, let start = timerStartDate, let end = timerEndDate else {
                return false
            }
            return end > start
        }
    }

    public var label: String

    public init(label: String = "Night Shift") {
        self.label = label
    }
}
