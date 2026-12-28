import SwiftUI
import WidgetKit

@main
struct NightShiftWidgetBundle: WidgetBundle {
    var body: some Widget {
        NightShiftLiveActivity()
        NightShiftWakeControl()
    }
}
