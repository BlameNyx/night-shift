import ActivityKit
import SwiftUI
import WidgetKit

struct NightShiftLiveActivity: Widget {
    private let goldAccent = Color(red: 1.000, green: 0.890, blue: 0.490)    // #ffe37d
    private let cardTint = Color(red: 0.075, green: 0.059, blue: 0.125)      // #130f20
    private let portraitTint = Color(red: 0.160, green: 0.130, blue: 0.250)  // #292140

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: NightShiftAttributes.self) { context in
            // Lock Screen / Banner card (kept well under Apple's 160pt height limit)
            HStack(spacing: 14) {
                NyxView(
                    expression: context.state.state.expression,
                    accessory: context.state.state.accessory,
                    hoodieColor: context.state.hoodieColor,
                    detailLevel: .medium
                )
                .frame(width: 56, height: 56)
                .background(portraitTint)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text(context.state.title)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(context.state.line)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.75))
                        .lineLimit(2)
                }

                Spacer(minLength: 8)

                Text(context.state.trailingText)
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .foregroundStyle(goldAccent)
                    .lineLimit(1)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .activityBackgroundTint(cardTint)
            .activitySystemActionForegroundColor(goldAccent)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(context.state.title), \(context.state.line), \(context.state.trailingText)")
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    NyxView(
                        expression: context.state.state.expression,
                        accessory: context.state.state.accessory,
                        hoodieColor: context.state.hoodieColor,
                        detailLevel: .medium
                    )
                    .frame(width: 52, height: 52)
                    .background(portraitTint)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.leading, 4)
                    .padding(.top, 2)
                }
                DynamicIslandExpandedRegion(.center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(context.state.title)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(context.state.line)
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.75))
                            .lineLimit(2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.trailingText)
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(goldAccent)
                        .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 8) {
                        Text(context.state.state.displayName)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(Color(red: 0.09, green: 0.07, blue: 0.14))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(goldAccent)
                            .clipShape(Capsule())

                        Text("Step 2 look preview")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.6))

                        Spacer()
                    }
                    .padding(.top, 4)
                }
            } compactLeading: {
                NyxView(
                    expression: context.state.state.expression,
                    accessory: context.state.state.accessory,
                    hoodieColor: context.state.hoodieColor,
                    detailLevel: .compact
                )
                .frame(width: 24, height: 24)
                .clipShape(Circle())
            } compactTrailing: {
                Text(context.state.trailingText)
                    .font(.caption2.weight(.bold).monospacedDigit())
                    .foregroundStyle(goldAccent)
                    .lineLimit(1)
            } minimal: {
                NyxView(
                    expression: context.state.state.expression,
                    accessory: context.state.state.accessory,
                    hoodieColor: context.state.hoodieColor,
                    detailLevel: .compact
                )
                .frame(width: 22, height: 22)
                .clipShape(Circle())
            }
        }
    }
}
