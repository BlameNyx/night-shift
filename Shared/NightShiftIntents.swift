import ActivityKit
import AppIntents
import Foundation

public struct StartOrRefreshNightShiftIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Bring Nyx to Island"
    public static let description = IntentDescription("Start or refresh Nyx in the Dynamic Island.")
    public static let openAppWhenRun: Bool = false

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        _ = await NightShiftIslandCoordinator.shared.startOrRefreshActivity(
            source: "Control / Shortcut",
            forceNewShift: false
        )
        return .result()
    }
}

public struct RestartNightShiftIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Restart Nyx 8-Hour Shift"
    public static let description = IntentDescription("Replace the current Live Activity with a fresh 8-hour shift.")
    public static let openAppWhenRun: Bool = false

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        _ = await NightShiftIslandCoordinator.shared.startOrRefreshActivity(
            source: "Shortcut",
            forceNewShift: true
        )
        return .result()
    }
}

public struct StartNyxTimerIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Start Nyx Timer"
    public static let description = IntentDescription("Start a live countdown timer with Nyx in the Dynamic Island.")
    public static let openAppWhenRun: Bool = false

    @Parameter(title: "Minutes", default: 15, inclusiveRange: (1, 240))
    public var minutes: Int

    public init() {}

    public init(minutes: Int) {
        self.minutes = minutes
    }

    @MainActor
    public func perform() async throws -> some IntentResult {
        _ = await NightShiftIslandCoordinator.shared.startTimer(
            minutes: minutes,
            source: "Shortcut / Island"
        )
        return .result()
    }
}

public struct ExtendNyxTimerIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Add 5 Minutes to Nyx Timer"
    public static let description = IntentDescription("Extend the active Nyx timer by 5 minutes.")
    public static let openAppWhenRun: Bool = false

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        _ = await NightShiftIslandCoordinator.shared.extendTimer(
            byMinutes: 5,
            source: "Island Button"
        )
        return .result()
    }
}

public struct StopNyxTimerIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Stop Nyx Timer"
    public static let description = IntentDescription("Stop the active Nyx timer.")
    public static let openAppWhenRun: Bool = false

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        _ = await NightShiftIslandCoordinator.shared.stopTimer(source: "Island Button")
        return .result()
    }
}

public struct UpdateChargingStatusIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Update Nyx Charging Status"
    public static let description = IntentDescription("Update Nyx when the charger is connected or disconnected.")
    public static let openAppWhenRun: Bool = false

    @Parameter(title: "Charger Connected", default: true)
    public var isConnected: Bool

    public init() {}

    public init(isConnected: Bool) {
        self.isConnected = isConnected
    }

    @MainActor
    public func perform() async throws -> some IntentResult {
        let reading = NightShiftIslandCoordinator.shared.readDeviceBattery()
        _ = await NightShiftIslandCoordinator.shared.updateCharging(
            isCharging: isConnected,
            batteryPercent: reading.percent,
            source: "Shortcut"
        )
        return .result()
    }
}

public struct AcknowledgeChargingIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Let Nyx Sleep"
    public static let description = IntentDescription("Keep Nyx cozy while charging.")
    public static let openAppWhenRun: Bool = false

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        _ = await NightShiftIslandCoordinator.shared.acknowledgeCharging(source: "Island Button")
        return .result()
    }
}

public struct SaveFourAMThoughtIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Tell Nyx a 4 AM Thought"
    public static let description = IntentDescription("Leave a thought with Nyx and she'll bring it back at your chosen time.")
    public static let openAppWhenRun: Bool = false

    @Parameter(title: "Thought")
    public var thought: String

    public init() {}

    public init(thought: String) {
        self.thought = thought
    }

    @MainActor
    public func perform() async throws -> some IntentResult & ProvidesDialog {
        guard let saved = FourAMThoughtsStore.shared.addThought(thought) else {
            return .result(dialog: "Write a thought first.")
        }
        NightJournalStore.shared.recordThoughtSaved(now: saved.createdAt)
        _ = NightJournalStore.shared.ensureNightlyShelfFindAndDiary(now: saved.createdAt)
        let timeText = FourAMThoughtsStore.shared.formattedDeliveryTime
        return .result(dialog: "Saved. I'll bring it back at \(timeText).")
    }
}

public struct CheckFourAMThoughtsIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Return Due 4 AM Thoughts"
    public static let description = IntentDescription("Show any due 4 AM thought in the Dynamic Island.")
    public static let openAppWhenRun: Bool = false

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        if !FourAMThoughtsStore.shared.dueThoughts().isEmpty {
            _ = await NightShiftIslandCoordinator.shared.startOrRefreshActivity(
                source: "4 AM Thought",
                forceNewShift: false
            )
        }
        return .result()
    }
}

public struct DismissDueThoughtIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Dismiss 4 AM Thought"
    public static let description = IntentDescription("Acknowledge the returned 4 AM thought and return Nyx to idle.")
    public static let openAppWhenRun: Bool = false

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        await NightShiftIslandCoordinator.shared.dismissDueThought(source: "Island Button")
        return .result()
    }
}

public struct NASNextSongIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Next Song"
    public static let description = IntentDescription("Ask the NAS bridge to skip to the next Spotify track.")
    public static let openAppWhenRun: Bool = false

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        _ = try? await NASBridgeClient.shared.performAction(.nextSong)
        return .result()
    }
}

public struct NASToggleLightsIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Toggle House Lights"
    public static let description = IntentDescription("Ask the NAS bridge to toggle your room lights.")
    public static let openAppWhenRun: Bool = false

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        _ = try? await NASBridgeClient.shared.performAction(.toggleLights)
        return .result()
    }
}

public struct NASToggleACIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Toggle Room A/C"
    public static let description = IntentDescription("Ask the NAS bridge to turn your room A/C on or off.")
    public static let openAppWhenRun: Bool = false

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        _ = try? await NASBridgeClient.shared.performAction(.toggleAC)
        return .result()
    }
}

public struct NASRestartContainerIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Restart NAS Container"
    public static let description = IntentDescription("Restart an allowlisted Docker container through the NAS bridge.")
    public static let openAppWhenRun: Bool = false

    @Parameter(title: "Container Name")
    public var containerName: String

    public init() {}

    public init(containerName: String) {
        self.containerName = containerName
    }

    @MainActor
    public func perform() async throws -> some IntentResult {
        let trimmed = containerName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .result() }
        _ = try? await NASBridgeClient.shared.performAction(.restartContainer(trimmed))
        return .result()
    }
}
