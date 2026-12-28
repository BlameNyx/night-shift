import ActivityKit
import Foundation

public struct NightShiftAttributes: ActivityAttributes, Sendable {
    public struct ContentState: Codable, Hashable, Sendable {
        public var state: NyxIslandState
        public var title: String
        public var line: String
        public var trailingText: String
        public var hoodieColor: NyxHoodieColor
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
            self.timerStartDate = timerStartDate
            self.timerEndDate = timerEndDate
            self.batteryPercent = batteryPercent
            self.updatedAt = updatedAt
            self.dueThoughtID = dueThoughtID
            self.targetContainer = targetContainer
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
