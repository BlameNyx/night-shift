import ActivityKit
import Foundation
import Observation

@MainActor
@Observable
final class LiveActivityPushManager {
    private(set) var areActivitiesEnabled = false
    private(set) var activeActivityID: String?
    private(set) var activeIslandState: NyxIslandState?
    private(set) var lastStatusMessage = ""

    private var isObserving = false
    private var observedActivityIDs: Set<String> = []
    private var observerTasks: [Task<Void, Never>] = []

    func startObserving() {
        let authInfo = ActivityAuthorizationInfo()
        areActivitiesEnabled = authInfo.areActivitiesEnabled
        guard !isObserving else { return }
        isObserving = true

        if let existing = Activity<NightShiftAttributes>.activities.first {
            attachObservers(to: existing)
        }

        observerTasks.append(Task { [weak self] in
            for await activity in Activity<NightShiftAttributes>.activityUpdates {
                guard let self else { return }
                self.attachObservers(to: activity)
            }
        })
    }

    func startOrUpdatePreview(state: NyxIslandState, hoodieColor: NyxHoodieColor) {
        let authInfo = ActivityAuthorizationInfo()
        areActivitiesEnabled = authInfo.areActivitiesEnabled
        guard authInfo.areActivitiesEnabled else {
            lastStatusMessage = "Live Activities are disabled in iOS Settings."
            return
        }

        let contentState = NightShiftAttributes.ContentState(
            state: state,
            hoodieColor: hoodieColor
        )
        let content = ActivityContent(state: contentState, staleDate: nil)

        Task { [weak self] in
            if let existing = Activity<NightShiftAttributes>.activities.first {
                await existing.update(content)
                guard let self else { return }
                self.activeIslandState = state
                self.lastStatusMessage = "Updated island preview: \(state.displayName)."
                return
            }

            guard let self else { return }
            do {
                let activity = try Activity.request(
                    attributes: NightShiftAttributes(label: "Night Shift"),
                    content: content,
                    pushType: .token
                )
                self.attachObservers(to: activity)
                self.lastStatusMessage = "Showing \(state.displayName) preview in Dynamic Island."
            } catch {
                self.lastStatusMessage = "Could not start Live Activity: \(error.localizedDescription)"
            }
        }
    }

    func endAllActivities() {
        Task { [weak self] in
            let activities = Activity<NightShiftAttributes>.activities
            let finalContent = ActivityContent(
                state: NightShiftAttributes.ContentState(state: .idle),
                staleDate: nil
            )
            for activity in activities {
                await activity.end(finalContent, dismissalPolicy: .immediate)
            }
            guard let self else { return }
            self.activeActivityID = nil
            self.activeIslandState = nil
            self.observedActivityIDs.removeAll()
            self.lastStatusMessage = "Island preview cleared."
        }
    }

    private func attachObservers(to activity: Activity<NightShiftAttributes>) {
        activeActivityID = activity.id
        activeIslandState = activity.content.state.state

        guard !observedActivityIDs.contains(activity.id) else { return }
        observedActivityIDs.insert(activity.id)
        let id = activity.id

        observerTasks.append(Task { [weak self] in
            for await content in activity.contentUpdates {
                guard let self, self.activeActivityID == id else { continue }
                self.activeIslandState = content.state.state
            }
        })

        observerTasks.append(Task { [weak self] in
            for await state in activity.activityStateUpdates {
                guard let self else { return }
                if state == .ended || state == .dismissed {
                    self.observedActivityIDs.remove(id)
                    if self.activeActivityID == id {
                        self.activeActivityID = nil
                        self.activeIslandState = nil
                    }
                }
            }
        })
    }
}
