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

public struct NightShiftAppShortcuts: AppShortcutsProvider {
    public static var appShortcuts: [AppShortcut] {
        [
            AppShortcut(
                intent: StartOrRefreshNightShiftIntent(),
                phrases: [
                    "Bring Nyx back in \(.applicationName)",
                    "Start \(.applicationName) shift"
                ],
                shortTitle: "Bring Nyx Back",
                systemImageName: "moon.stars.fill"
            ),
            AppShortcut(
                intent: StartNyxTimerIntent(),
                phrases: [
                    "Start a timer in \(.applicationName)"
                ],
                shortTitle: "Start Nyx Timer",
                systemImageName: "timer"
            ),
            AppShortcut(
                intent: UpdateChargingStatusIntent(),
                phrases: [
                    "Update charging in \(.applicationName)"
                ],
                shortTitle: "Update Charging",
                systemImageName: "battery.100.bolt"
            ),
        ]
    }
}
