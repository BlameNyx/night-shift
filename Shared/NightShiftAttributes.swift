import ActivityKit
import Foundation

public struct NightShiftAttributes: ActivityAttributes, Sendable {
    public struct ContentState: Codable, Hashable, Sendable {
        public var state: NyxIslandState
        public var title: String
        public var line: String
        public var trailingText: String
        public var hoodieColor: NyxHoodieColor

        public init(
            state: NyxIslandState = .idle,
            title: String? = nil,
            line: String? = nil,
            trailingText: String? = nil,
            hoodieColor: NyxHoodieColor = .gothicBlack
        ) {
            self.state = state
            self.title = title ?? state.previewTitle
            self.line = line ?? state.previewLine
            self.trailingText = trailingText ?? state.previewTrailing
            self.hoodieColor = hoodieColor
        }
    }

    public var label: String

    public init(label: String = "Night Shift") {
        self.label = label
    }
}
