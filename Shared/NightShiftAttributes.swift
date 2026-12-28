import ActivityKit
import Foundation

public struct NightShiftAttributes: ActivityAttributes, Sendable {
    public struct ContentState: Codable, Hashable, Sendable {
        public var status: String

        public init(status: String) {
            self.status = status
        }
    }

    public var title: String

    public init(title: String = "Night Shift") {
        self.title = title
    }
}
