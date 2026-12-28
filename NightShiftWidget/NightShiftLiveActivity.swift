import ActivityKit
import SwiftUI
import WidgetKit

struct NightShiftLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: NightShiftAttributes.self) { context in
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(context.attributes.label)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.65))
                    Text(context.state.word)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }

                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .activityBackgroundTint(Color(red: 0.07, green: 0.05, blue: 0.09))
            .activitySystemActionForegroundColor(.white)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(context.attributes.label), \(context.state.word)")
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text(context.attributes.label)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.8))
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("Push Test")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.state.word)
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .accessibilityLabel(context.state.word)
                }
            } compactLeading: {
                Text("NS")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white)
                    .accessibilityLabel("Night Shift")
            } compactTrailing: {
                Text(context.state.word)
                    .font(.caption2.monospaced())
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .accessibilityLabel(context.state.word)
            } minimal: {
                Text("NS")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white)
                    .accessibilityLabel("Night Shift")
            }
        }
    }
}
