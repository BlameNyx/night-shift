import AppIntents
import SwiftUI

@main
struct NightShiftApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
    }
}

struct NightShiftAppShortcuts: AppShortcutsProvider {
    @AppShortcutsBuilder
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartOrRefreshNightShiftIntent(),
            phrases: [
                "Bring Nyx back in \(.applicationName)",
                "Start \(.applicationName) shift"
            ],
            shortTitle: "Bring Nyx Back",
            systemImageName: "moon.stars.fill"
        )
        AppShortcut(
            intent: StartNyxTimerIntent(),
            phrases: [
                "Start a timer in \(.applicationName)"
            ],
            shortTitle: "Start Nyx Timer",
            systemImageName: "timer"
        )
        AppShortcut(
            intent: UpdateChargingStatusIntent(),
            phrases: [
                "Update charging in \(.applicationName)"
            ],
            shortTitle: "Update Charging",
            systemImageName: "battery.100.bolt"
        )
        AppShortcut(
            intent: SaveFourAMThoughtIntent(),
            phrases: [
                "Tell Nyx a thought in \(.applicationName)",
                "Save a 4 AM thought in \(.applicationName)"
            ],
            shortTitle: "Tell Nyx a Thought",
            systemImageName: "text.bubble.fill"
        )
    }
}
