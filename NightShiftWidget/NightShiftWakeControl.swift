import SwiftUI
import WidgetKit

/// Control Center button so the user can bring Nyx back to the Dynamic Island
/// with one tap after Apple's 8-hour Live Activity limit.
struct NightShiftWakeControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: NightShiftConstants.wakeControlKind) {
            ControlWidgetButton(action: StartOrRefreshNightShiftIntent()) {
                Label("Night Shift", systemImage: "moon.stars.fill")
            }
        }
        .displayName("Bring Nyx Back")
        .description("Start or refresh Nyx in the Dynamic Island.")
    }
}
