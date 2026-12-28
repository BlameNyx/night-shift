import ActivityKit
import Foundation

public struct NightShiftAttributes: ActivityAttributes, Sendable {
    public struct ContentState: Codable, Hashable, Sendable {
        public var word: String

        public init(word: String) {
            self.word = word
        }
    }

    public var label: String

    public init(label: String = "Night Shift") {
        self.label = label
    }
}
