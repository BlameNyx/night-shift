import SwiftUI

struct ContentView: View {
    @State private var manager = LiveActivityPushManager()

    var body: some View {
        ZStack {
            Color(red: 0.07, green: 0.05, blue: 0.09)
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    statusCard
                    activityCard
                    tokensCard
                    footerNote
                }
                .padding(20)
            }
        }
        .task {
            manager.startObserving()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Night Shift")
                .font(.largeTitle.weight(.semibold))
                .foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)
            Text("Step 1: Live Activity Push Test")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.7))
        }
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Status")
                .font(.headline)
                .foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)

            statusRow("App Group", value: manager.isAppGroupConnected ? "Connected" : "Not provisioned", ok: manager.isAppGroupConnected)
            statusRow("Live Activities", value: manager.areActivitiesEnabled ? "Enabled" : "Disabled", ok: manager.areActivitiesEnabled)
            statusRow("Frequent Pushes", value: manager.frequentPushesEnabled ? "Enabled" : "Disabled", ok: manager.frequentPushesEnabled)
            statusRow(
                "Alert Notifications",
                value: manager.notificationPermissionStatus,
                ok: manager.notificationPermissionStatus == "Allowed"
            )

            if manager.notificationPermissionStatus != "Allowed" {
                Button("Allow Alerts") {
                    manager.requestAlertPermission()
                }
                .buttonStyle(.bordered)
                .tint(Color(red: 0.65, green: 0.56, blue: 0.95))
                .accessibilityLabel("Allow alert notifications for Live Activity start pushes")
            }
        }
        .cardStyle()
    }

    private var activityCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Live Activity")
                .font(.headline)
                .foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)

            if let word = manager.currentWord {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Current word")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                    Text(word)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                }
            } else {
                Text("No active Live Activity")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.65))
            }

            HStack(spacing: 12) {
                Button("Start Live Activity") {
                    manager.startLocalActivity(word: "ready")
                }
                .buttonStyle(.borderedProminent)
                .tint(Color(red: 0.48, green: 0.36, blue: 0.90))
                .accessibilityLabel("Start Live Activity")

                Button("End Live Activity") {
                    manager.endAllActivities()
                }
                .buttonStyle(.bordered)
                .tint(.red.opacity(0.85))
                .disabled(manager.activeActivityID == nil)
                .accessibilityLabel("End Live Activity")
            }
        }
        .cardStyle()
    }

    private var tokensCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("APNs Tokens")
                .font(.headline)
                .foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)

            tokenSection(
                title: "Update Push Token (Test a)",
                token: manager.updatePushToken,
                missingMessage: "Start a Live Activity first",
                buttonTitle: "Copy Update Token",
                copyLabel: "Update token"
            )

            Divider()
                .background(.white.opacity(0.15))

            tokenSection(
                title: "Push-to-Start Token (Tests b & c)",
                token: manager.pushToStartToken,
                missingMessage: "Waiting for iOS push-to-start token (real iPhone only)",
                buttonTitle: "Copy Start Token",
                copyLabel: "Push-to-Start token"
            )

            if let notice = manager.copiedNotice {
                Text(notice)
                    .font(.caption)
                    .foregroundStyle(Color(red: 0.56, green: 0.93, blue: 0.66))
            }
        }
        .cardStyle()
    }

    private var footerNote: some View {
        Text(manager.lastStatusMessage)
            .font(.footnote.monospaced())
            .foregroundStyle(.white.opacity(0.65))
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func statusRow(_ label: String, value: String, ok: Bool) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.8))
            Spacer()
            Text(value)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(
                    ok
                        ? Color(red: 0.56, green: 0.93, blue: 0.66)
                        : Color(red: 0.98, green: 0.78, blue: 0.48)
                )
        }
        .accessibilityElement(children: .combine)
    }

    private func tokenSection(
        title: String,
        token: String?,
        missingMessage: String,
        buttonTitle: String,
        copyLabel: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white.opacity(0.9))

            if let token {
                Text(truncatedToken(token))
                    .font(.caption.monospaced())
                    .foregroundStyle(.white.opacity(0.75))
                    .accessibilityLabel("\(copyLabel) available, \(token.count) hex characters")

                Button(buttonTitle) {
                    manager.copyToClipboard(token, label: copyLabel)
                }
                .buttonStyle(.bordered)
                .tint(Color(red: 0.65, green: 0.56, blue: 0.95))
                .accessibilityLabel(buttonTitle)
            } else {
                Text(missingMessage)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.55))
            }
        }
    }

    private func truncatedToken(_ token: String) -> String {
        guard token.count > 24 else { return token }
        return "\(token.prefix(12))…\(token.suffix(12)) (\(token.count) chars)"
    }
}

private extension View {
    func cardStyle() -> some View {
        self
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(Color.white.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

#Preview {
    ContentView()
}
