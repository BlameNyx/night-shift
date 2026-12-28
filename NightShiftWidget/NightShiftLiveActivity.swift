import ActivityKit
import SwiftUI
import WidgetKit

struct NightShiftLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: NightShiftAttributes.self) { context in
            HStack(spacing: 12) {
                Image(systemName: "moon.stars.fill")
                    .font(.title2)
                    .foregroundStyle(Color(red: 1.0, green: 0.91, blue: 0.69))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(context.attributes.title)
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text(context.state.status)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.8))
                }

                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .activityBackgroundTint(Color(red: 0.07, green: 0.05, blue: 0.09))
            .activitySystemActionForegroundColor(Color(red: 1.0, green: 0.91, blue: 0.69))
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(context.attributes.title), \(context.state.status)")
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "moon.stars.fill")
                        .font(.title2)
                        .foregroundStyle(Color(red: 1.0, green: 0.91, blue: 0.69))
                        .padding(.leading, 4)
                        .accessibilityLabel("Night Shift")
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.status)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.white.opacity(0.85))
                        .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.attributes.title)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.9))
                }
            } compactLeading: {
                Image(systemName: "moon.stars.fill")
                    .foregroundStyle(Color(red: 1.0, green: 0.91, blue: 0.69))
                    .accessibilityLabel("Night Shift")
            } compactTrailing: {
                Text(context.state.status)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.85))
            } minimal: {
                Image(systemName: "moon.stars.fill")
                    .foregroundStyle(Color(red: 1.0, green: 0.91, blue: 0.69))
                    .accessibilityLabel("Night Shift")
            }
        }
    }
}
