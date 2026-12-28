import SwiftUI
import UIKit

struct IslandControlSheetView: View {
    @Bindable var manager: LiveActivityPushManager
    let onOpenGallery: () -> Void
    let onOpenNAS: () -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var customMinutes: Int = 15
    @State private var showAdvancedTokens = false
    @State private var copiedTokenLabel: String?

    private let panelNavy = Color(red: 0.086, green: 0.071, blue: 0.165)   // #16122a
    private let cardSurface = Color(red: 0.133, green: 0.110, blue: 0.239) // #221c3d
    private let goldPill = Color(red: 1.000, green: 0.890, blue: 0.490)    // #ffe37d
    private let violetPill = Color(red: 0.294, green: 0.235, blue: 0.502)  // #4b3c80
    private let darkInk = Color(red: 0.090, green: 0.071, blue: 0.145)
    private let quickPresets = [5, 15, 25, 45]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    shiftStatusCard
                    timerCard
                    chargingAndShortcutsCard
                    notConnectedNote
                    advancedTokensCard

                    Button {
                        dismiss()
                        onOpenNAS()
                    } label: {
                        Label("NAS & Home Bridge (Lights, A/C, Spotify)", systemImage: "server.rack")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(darkInk)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(goldPill)
                            .clipShape(Capsule())
                    }
                    .accessibilityLabel("Open NAS and Home Bridge settings")

                    Button {
                        dismiss()
                        onOpenGallery()
                    } label: {
                        Label("Open Island Look Gallery (all 6 states)", systemImage: "rectangle.stack")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(violetPill)
                            .clipShape(Capsule())
                    }
                    .accessibilityLabel("Open Dynamic Island look preview gallery")
                }
                .padding(18)
            }
            .background(panelNavy.ignoresSafeArea())
            .navigationTitle("Island Controls")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .toolbarBackground(panelNavy, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }

    // MARK: - Shift Status

    private var shiftStatusCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Circle()
                    .fill(manager.activeActivityID != nil ? Color(red: 0.58, green: 0.92, blue: 0.72) : Color.white.opacity(0.35))
                    .frame(width: 9, height: 9)
                Text(manager.activeActivityID != nil ? "Active in Dynamic Island" : "Not running in Island")
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                if let state = manager.activeIslandState {
                    Text(state.displayName)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(darkInk)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(goldPill)
                        .clipShape(Capsule())
                }
            }

            Text("\"\(manager.snapshot.currentLine)\"")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.86))

            HStack {
                Text(shiftRemainingText)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.65))
                Spacer()
                Text("Source: \(manager.snapshot.lastUpdateSource)")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.55))
            }

            if !manager.lastStatusMessage.isEmpty {
                Text(manager.lastStatusMessage)
                    .font(.caption2)
                    .foregroundStyle(goldPill.opacity(0.92))
            }

            HStack(spacing: 10) {
                Button {
                    manager.startOrRefreshShift(forceNewShift: manager.activeActivityID != nil)
                } label: {
                    Text(manager.activeActivityID == nil ? "Start 8h Shift" : "Refresh 8h Shift")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(darkInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(goldPill)
                        .clipShape(Capsule())
                }
                .accessibilityLabel(manager.activeActivityID == nil ? "Start 8 hour Dynamic Island shift" : "Restart fresh 8 hour Dynamic Island shift")

                if manager.activeActivityID != nil {
                    Button {
                        manager.endAllActivities()
                    } label: {
                        Text("Clear")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 12)
                            .background(Color.white.opacity(0.12))
                            .clipShape(Capsule())
                    }
                    .accessibilityLabel("Clear Dynamic Island Live Activity")
                }
            }
        }
        .padding(16)
        .background(cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var shiftRemainingText: String {
        guard manager.activeActivityID != nil, let started = manager.snapshot.activityStartedAt else {
            return "Apple limits Live Activities to 8 hours per shift."
        }
        let end = started.addingTimeInterval(NightShiftConstants.maxLiveActivityDurationSeconds)
        let remaining = end.timeIntervalSinceNow
        if remaining <= 0 {
            return "Past 8h limit — tap Refresh 8h Shift"
        }
        let hours = Int(remaining) / 3600
        let mins = (Int(remaining) % 3600) / 60
        return "Shift remaining: \(hours)h \(mins)m"
    }

    // MARK: - Live Timer

    private var timerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Live Timer")
                .font(.headline)
                .foregroundStyle(.white)

            if manager.isTimerActive, let start = manager.snapshot.timerStartDate, let end = manager.snapshot.timerEndDate {
                HStack {
                    Text(timerInterval: start...end, countsDown: true)
                        .font(.title.weight(.bold).monospacedDigit())
                        .foregroundStyle(goldPill)
                    Spacer()
                }

                HStack(spacing: 10) {
                    Button {
                        manager.stopTimer()
                    } label: {
                        Text("Stop")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(Color.white.opacity(0.12))
                            .clipShape(Capsule())
                    }
                    .accessibilityLabel("Stop active Nyx timer")

                    Button {
                        manager.extendTimer(byMinutes: 5)
                    } label: {
                        Text("+5 min")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(darkInk)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(goldPill)
                            .clipShape(Capsule())
                    }
                    .accessibilityLabel("Add 5 minutes to timer")
                }
            } else {
                HStack(spacing: 8) {
                    ForEach(quickPresets, id: \.self) { mins in
                        Button {
                            customMinutes = mins
                            manager.startTimer(minutes: mins)
                        } label: {
                            Text("\(mins)m")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(violetPill.opacity(0.8))
                                .clipShape(Capsule())
                        }
                        .accessibilityLabel("Start \(mins) minute timer")
                    }
                }

                HStack {
                    Stepper("Custom: \(customMinutes) min", value: $customMinutes, in: 1...240)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.9))
                }

                Button {
                    manager.startTimer(minutes: customMinutes)
                } label: {
                    Text("Start \(customMinutes)-min Timer")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(darkInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(goldPill)
                        .clipShape(Capsule())
                }
                .accessibilityLabel("Start \(customMinutes) minute timer in Dynamic Island")
            }
        }
        .padding(16)
        .background(cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    // MARK: - Charging & Shortcuts

    private var chargingAndShortcutsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Charging & 8-Hour Restart")
                .font(.headline)
                .foregroundStyle(.white)

            HStack {
                Text(batteryStatusText)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.86))
                Spacer()
                if let pct = manager.batteryReading.percent {
                    Text("\(pct)%")
                        .font(.subheadline.weight(.bold).monospacedDigit())
                        .foregroundStyle(goldPill)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Optional Shortcuts automation (so charging updates while the app is closed):")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.75))
                Text("1. Open Shortcuts → Automation → + → Charger.\n2. Choose Is Connected → Run Immediately → Update Nyx Charging Status (On).\n3. Repeat for Is Disconnected (Off).")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.62))
                Text("You can also add the \"Bring Nyx Back\" button in Control Center for one-tap 8-hour restarts.")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.62))
            }
        }
        .padding(16)
        .background(cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var batteryStatusText: String {
        guard manager.batteryReading.isKnown else {
            return "Battery state unavailable"
        }
        return manager.batteryReading.isCharging ? "Charger connected" : "On battery"
    }

    private var notConnectedNote: some View {
        Text("Printer: No printer connected (ready for your H3C when it arrives).")
            .font(.caption)
            .foregroundStyle(.white.opacity(0.55))
            .padding(.horizontal, 4)
    }

    // MARK: - Advanced Push Restart Tokens

    private var advancedTokensCard: some View {
        DisclosureGroup(isExpanded: $showAdvancedTokens) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Tokens stay on your phone for APNs push-restart testing. Never paste them publicly.")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.6))

                tokenRow(label: "Push-to-Start Token", value: manager.pushToStartTokenHex)
                tokenRow(label: "Activity Push Token", value: manager.activityPushTokenHex)

                if let copiedTokenLabel {
                    Text("Copied \(copiedTokenLabel) to clipboard.")
                        .font(.caption2)
                        .foregroundStyle(goldPill)
                }
            }
            .padding(.top, 8)
        } label: {
            Text("Advanced (APNs 8h Push Restart)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.85))
        }
        .tint(goldPill)
        .padding(16)
        .background(cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func tokenRow(label: String, value: String?) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))
                Text(value != nil ? "Ready (\(value!.count) hex chars)" : "Waiting for iOS…")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.55))
            }
            Spacer()
            Button {
                if let value {
                    UIPasteboard.general.string = value
                    copiedTokenLabel = label
                }
            } label: {
                Text("Copy")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(value != nil ? darkInk : .white.opacity(0.4))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(value != nil ? goldPill : Color.white.opacity(0.08))
                    .clipShape(Capsule())
            }
            .disabled(value == nil)
            .accessibilityLabel("Copy \(label)")
        }
    }
}
