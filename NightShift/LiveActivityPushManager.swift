import ActivityKit
import Foundation
import Observation
import UIKit
import UserNotifications

@MainActor
@Observable
final class LiveActivityPushManager {
    private(set) var areActivitiesEnabled = false
    private(set) var frequentPushesEnabled = false
    private(set) var notificationPermissionStatus = "Checking…"
    private(set) var activeActivityID: String?
    private(set) var currentWord: String?
    private(set) var updatePushToken: String?
    private(set) var pushToStartToken: String?
    private(set) var lastStatusMessage = "Ready for Step 1 push test."
    private(set) var copiedNotice: String?

    var isAppGroupConnected: Bool {
        FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: NightShiftConstants.appGroupID
        ) != nil
    }

    private var isObserving = false
    private var observedActivityIDs: Set<String> = []
    private var observerTasks: [Task<Void, Never>] = []

    func startObserving() {
        refreshAuthorizationStatus()
        guard !isObserving else { return }
        isObserving = true

        let authInfo = ActivityAuthorizationInfo()
        areActivitiesEnabled = authInfo.areActivitiesEnabled
        frequentPushesEnabled = authInfo.frequentPushesEnabled

        if let tokenData = Activity<NightShiftAttributes>.pushToStartToken {
            pushToStartToken = Self.hexString(tokenData)
        }

        if let existing = Activity<NightShiftAttributes>.activities.first {
            attachObservers(to: existing)
        }

        observerTasks.append(Task { [weak self] in
            for await tokenData in Activity<NightShiftAttributes>.pushToStartTokenUpdates {
                guard let self else { return }
                self.pushToStartToken = Self.hexString(tokenData)
                self.lastStatusMessage = "Received Push-to-Start token."
            }
        })

        observerTasks.append(Task { [weak self] in
            for await activity in Activity<NightShiftAttributes>.activityUpdates {
                guard let self else { return }
                self.attachObservers(to: activity)
                self.lastStatusMessage = "Live Activity active: \(activity.content.state.word)"
            }
        })

        observerTasks.append(Task { [weak self] in
            for await enabled in authInfo.frequentPushEnablementUpdates {
                guard let self else { return }
                self.frequentPushesEnabled = enabled
                self.areActivitiesEnabled = authInfo.areActivitiesEnabled
            }
        })
    }

    func refreshAuthorizationStatus() {
        let authInfo = ActivityAuthorizationInfo()
        areActivitiesEnabled = authInfo.areActivitiesEnabled
        frequentPushesEnabled = authInfo.frequentPushesEnabled

        Task { [weak self] in
            let settings = await UNUserNotificationCenter.current().notificationSettings()
            guard let self else { return }
            switch settings.authorizationStatus {
            case .notDetermined:
                self.notificationPermissionStatus = "Not requested"
            case .denied:
                self.notificationPermissionStatus = "Denied"
            case .authorized:
                self.notificationPermissionStatus = "Allowed"
            case .provisional:
                self.notificationPermissionStatus = "Provisional"
            case .ephemeral:
                self.notificationPermissionStatus = "Ephemeral"
            @unknown default:
                self.notificationPermissionStatus = "Unknown"
            }
        }
    }

    func requestAlertPermission() {
        Task { [weak self] in
            do {
                let granted = try await UNUserNotificationCenter.current()
                    .requestAuthorization(options: [.alert, .sound])
                guard let self else { return }
                self.notificationPermissionStatus = granted ? "Allowed" : "Denied"
                self.lastStatusMessage = granted
                    ? "Alert notifications allowed."
                    : "Alert notifications denied in Settings."
            } catch {
                guard let self else { return }
                self.lastStatusMessage = "Notification request failed: \(error.localizedDescription)"
            }
        }
    }

    func startLocalActivity(word: String = "ready") {
        let authInfo = ActivityAuthorizationInfo()
        areActivitiesEnabled = authInfo.areActivitiesEnabled
        frequentPushesEnabled = authInfo.frequentPushesEnabled

        guard authInfo.areActivitiesEnabled else {
            lastStatusMessage = "Live Activities are disabled in iOS Settings."
            return
        }

        Task { [weak self] in
            for existing in Activity<NightShiftAttributes>.activities {
                await existing.end(
                    ActivityContent(state: .init(word: "replaced"), staleDate: nil),
                    dismissalPolicy: .immediate
                )
            }

            guard let self else { return }
            do {
                let activity = try Activity.request(
                    attributes: NightShiftAttributes(label: "Night Shift"),
                    content: ActivityContent(state: .init(word: word), staleDate: nil),
                    pushType: .token
                )
                self.attachObservers(to: activity)
                self.lastStatusMessage = "Started Live Activity with word \"\(word)\"."
            } catch {
                self.lastStatusMessage = "Could not start Live Activity: \(error.localizedDescription)"
            }
        }
    }

    func endAllActivities() {
        Task { [weak self] in
            let activities = Activity<NightShiftAttributes>.activities
            for activity in activities {
                await activity.end(
                    ActivityContent(state: .init(word: "ended"), staleDate: nil),
                    dismissalPolicy: .immediate
                )
            }
            guard let self else { return }
            self.activeActivityID = nil
            self.currentWord = nil
            self.updatePushToken = nil
            self.observedActivityIDs.removeAll()
            self.lastStatusMessage = activities.isEmpty
                ? "No active Live Activity to end."
                : "Ended \(activities.count) Live Activity."
        }
    }

    func copyToClipboard(_ value: String, label: String) {
        UIPasteboard.general.string = value
        copiedNotice = "Copied \(label)."
    }

    private func attachObservers(to activity: Activity<NightShiftAttributes>) {
        activeActivityID = activity.id
        currentWord = activity.content.state.word
        if let tokenData = activity.pushToken {
            updatePushToken = Self.hexString(tokenData)
        }

        guard !observedActivityIDs.contains(activity.id) else { return }
        observedActivityIDs.insert(activity.id)

        let id = activity.id

        observerTasks.append(Task { [weak self] in
            for await tokenData in activity.pushTokenUpdates {
                guard let self, self.activeActivityID == id else { continue }
                self.updatePushToken = Self.hexString(tokenData)
                self.lastStatusMessage = "Received Update Push token."
            }
        })

        observerTasks.append(Task { [weak self] in
            for await content in activity.contentUpdates {
                guard let self, self.activeActivityID == id else { continue }
                self.currentWord = content.state.word
                self.lastStatusMessage = "Updated word: \(content.state.word)"
            }
        })

        observerTasks.append(Task { [weak self] in
            for await state in activity.activityStateUpdates {
                guard let self else { return }
                if state == .ended || state == .dismissed {
                    self.observedActivityIDs.remove(id)
                    if self.activeActivityID == id {
                        self.activeActivityID = nil
                        self.currentWord = nil
                        self.updatePushToken = nil
                        self.lastStatusMessage = "Live Activity \(state == .ended ? "ended" : "dismissed")."
                    }
                }
            }
        })
    }

    private static func hexString(_ data: Data) -> String {
        data.map { String(format: "%02x", $0) }.joined()
    }
}
