import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

struct NightShiftLiveActivity: Widget {
    private let goldAccent = Color(red: 1.000, green: 0.890, blue: 0.490)    // #ffe37d
    private let cardTint = Color(red: 0.055, green: 0.043, blue: 0.094)      // #0e0b18
    private let darkPill = Color(red: 0.149, green: 0.133, blue: 0.227)      // #26223a
    private let darkInk = Color(red: 0.090, green: 0.071, blue: 0.145)

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: NightShiftAttributes.self) { context in
            // Lock Screen / Banner card (kept well under Apple's 160pt height limit)
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 14) {
                    NyxView(
                        expression: context.state.state.expression,
                        accessory: context.state.state.accessory,
                        outfit: context.state.outfit,
                        hoodieColor: context.state.hoodieColor,
                        detailLevel: .medium
                    )
                    .frame(width: 60, height: 60)
                    .background(Color(red: 0.145, green: 0.118, blue: 0.255))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Color(red: 0.56, green: 0.48, blue: 0.86).opacity(0.32), lineWidth: 1)
                    )
                    .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(context.state.title)
                            .font(.headline.weight(.bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(context.state.line)
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.76))
                            .lineLimit(2)
                            .environment(
                                \.layoutDirection,
                                BidirectionalTextHelper.isRightToLeft(context.state.line) ? .rightToLeft : .leftToRight
                            )
                    }

                    Spacer(minLength: 8)

                    trailingReadout(context.state, font: .subheadline.weight(.bold).monospacedDigit(), maxWidth: 68)
                }

                actionRow(for: context.state)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .activityBackgroundTint(cardTint)
            .activitySystemActionForegroundColor(goldAccent)
            .accessibilityElement(children: .contain)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    NyxView(
                        expression: context.state.state.expression,
                        accessory: context.state.state.accessory,
                        outfit: context.state.outfit,
                        hoodieColor: context.state.hoodieColor,
                        detailLevel: .medium
                    )
                    .frame(width: 60, height: 60)
                    .background(Color(red: 0.145, green: 0.118, blue: 0.255))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.leading, 4)
                    .padding(.top, 2)
                    .accessibilityLabel("Nyx, \(context.state.state.displayName.lowercased())")
                }
                DynamicIslandExpandedRegion(.center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(context.state.title)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(context.state.line)
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.78))
                            .lineLimit(2)
                            .environment(
                                \.layoutDirection,
                                BidirectionalTextHelper.isRightToLeft(context.state.line) ? .rightToLeft : .leftToRight
                            )
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    trailingReadout(context.state, font: .caption.weight(.bold).monospacedDigit(), maxWidth: 64)
                        .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    actionRow(for: context.state)
                        .padding(.top, 4)
                }
            } compactLeading: {
                NyxView(
                    expression: context.state.state.expression,
                    accessory: context.state.state.accessory,
                    outfit: context.state.outfit,
                    hoodieColor: context.state.hoodieColor,
                    detailLevel: .compact
                )
                .frame(width: 34, height: 34)
                .background(Color(red: 0.145, green: 0.118, blue: 0.255))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .accessibilityLabel("Nyx")
            } compactTrailing: {
                trailingReadout(context.state, font: .caption2.weight(.bold).monospacedDigit(), maxWidth: 54)
            } minimal: {
                NyxView(
                    expression: context.state.state.expression,
                    accessory: context.state.state.accessory,
                    outfit: context.state.outfit,
                    hoodieColor: context.state.hoodieColor,
                    detailLevel: .compact
                )
                .frame(width: 30, height: 30)
                .background(Color(red: 0.145, green: 0.118, blue: 0.255))
                .clipShape(Circle())
                .accessibilityLabel("Nyx")
            }
        }
    }

    @ViewBuilder
    private func trailingReadout(
        _ state: NightShiftAttributes.ContentState,
        font: Font,
        maxWidth: CGFloat
    ) -> some View {
        if state.state == .timer,
           let start = state.timerStartDate,
           let end = state.timerEndDate,
           end > start {
            Text(timerInterval: start...end, countsDown: true)
                .font(font)
                .foregroundStyle(goldAccent)
                .multilineTextAlignment(.trailing)
                .lineLimit(1)
                .frame(maxWidth: maxWidth, alignment: .trailing)
                .accessibilityLabel("Timer countdown")
        } else {
            Text(state.trailingText)
                .font(font)
                .foregroundStyle(goldAccent)
                .lineLimit(1)
                .frame(maxWidth: maxWidth, alignment: .trailing)
        }
    }

    @ViewBuilder
    private func actionRow(for state: NightShiftAttributes.ContentState) -> some View {
        switch state.state {
        case .timer:
            HStack(spacing: 8) {
                Button(intent: StopNyxTimerIntent()) {
                    Text("Stop")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(darkPill)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Stop Nyx timer")

                Button(intent: ExtendNyxTimerIntent()) {
                    Text("+5 min")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(darkInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(goldAccent)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Add 5 minutes to Nyx timer")
            }

        case .charging:
            Button(intent: AcknowledgeChargingIntent()) {
                Text("Let her sleep")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background(darkPill)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Let Nyx sleep while charging")

        case .idle:
            if state.dueThoughtID != nil {
                HStack(spacing: 8) {
                    Button(intent: DismissDueThoughtIntent()) {
                        Text("Got it")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(darkInk)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .background(goldAccent)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Dismiss returned 4 AM thought")

                    Button(intent: StartOrRefreshNightShiftIntent()) {
                        Text("Refresh")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .background(darkPill)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Refresh Nyx in the Dynamic Island")
                }
            } else {
                HStack(spacing: 8) {
                    Button(intent: StartNyxTimerIntent(minutes: 15)) {
                        Text("15m timer")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(darkInk)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .background(goldAccent)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Start 15 minute Nyx timer")

                    Button(intent: StartOrRefreshNightShiftIntent()) {
                        Text("Refresh")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .background(darkPill)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Refresh Nyx in the Dynamic Island")
                }
            }

        case .music:
            HStack(spacing: 6) {
                Button(intent: NASNextSongIntent()) {
                    Text("Next song")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(darkInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(goldAccent)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Skip to next song")

                Button(intent: NASToggleLightsIntent()) {
                    Text("Lights")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(darkPill)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Toggle room lights")

                Button(intent: StartNyxTimerIntent(minutes: 15)) {
                    Text("Timer")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(darkPill)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Start 15 minute timer")
            }

        case .nasTrouble:
            HStack(spacing: 8) {
                Button(intent: NASRestartContainerIntent(containerName: state.targetContainer ?? "")) {
                    Text("Restart it")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(darkInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(goldAccent)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Restart container")

                if let seeWhyURL = URL(string: "nightshift://nas") {
                    Link(destination: seeWhyURL) {
                        Text("See why")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .background(darkPill)
                            .clipShape(Capsule())
                    }
                    .accessibilityLabel("Open NAS status in Night Shift")
                }
            }

        case .printDone:
            HStack(spacing: 6) {
                Text("Print")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(darkInk)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(goldAccent)
                    .clipShape(Capsule())

                Text("No printer connected")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.68))

                Spacer()
            }
        }
    }
}
