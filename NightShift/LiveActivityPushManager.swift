import ActivityKit
import Foundation
import Observation
import UIKit

@MainActor
@Observable
final class LiveActivityPushManager {
    private(set) var areActivitiesEnabled = false
    private(set) var activeActivityID: String?
    private(set) var activeIslandState: NyxIslandState?
    private(set) var snapshot: NightShiftIslandSnapshot = NightShiftIslandCoordinator.shared.loadSnapshot()
    private(set) var batteryReading = DeviceBatteryReading(isCharging: false, percent: nil, isKnown: false)
    private(set) var pushToStartTokenHex: String?
    private(set) var activityPushTokenHex: String?
    private(set) var nasStatus: NASStatusSnapshot? = NASBridgeConfigStore.shared.lastStatus
    private(set) var lastStatusMessage = ""

    private let coordinator = NightShiftIslandCoordinator.shared
    private let nasClient = NASBridgeClient.shared
    private var isObserving = false
    private var observedActivityIDs: Set<String> = []
    private var observerTasks: [Task<Void, Never>] = []
    private var timerFinishTask: Task<Void, Never>?
    private var nasPollTask: Task<Void, Never>?

    var isTimerActive: Bool {
        guard let end = snapshot.timerEndDate else { return false }
        return end > .now
    }

    func startObserving() {
        let authInfo = ActivityAuthorizationInfo()
        areActivitiesEnabled = authInfo.areActivitiesEnabled
        batteryReading = coordinator.readDeviceBattery()
        snapshot = coordinator.loadSnapshot()

        guard !isObserving else { return }
        isObserving = true

        if let existing = Activity<NightShiftAttributes>.activities.first {
            attachObservers(to: existing)
        }

        observerTasks.append(Task { [weak self] in
            for await tokenData in Activity<NightShiftAttributes>.pushToStartTokenUpdates {
                guard let self else { return }
                self.pushToStartTokenHex = tokenData.map { String(format: "%02x", $0) }.joined()
                await self.syncTokensToNASIfConfigured()
            }
        })

        observerTasks.append(Task { [weak self] in
            for await activity in Activity<NightShiftAttributes>.activityUpdates {
                guard let self else { return }
                self.attachObservers(to: activity)
            }
        })

        observerTasks.append(Task { [weak self] in
            let stateChanges = NotificationCenter.default.notifications(named: UIDevice.batteryStateDidChangeNotification)
            for await _ in stateChanges {
                guard let self else { return }
                await self.syncBatteryState(source: "Battery Monitor")
            }
        })

        observerTasks.append(Task { [weak self] in
            let levelChanges = NotificationCenter.default.notifications(named: UIDevice.batteryLevelDidChangeNotification)
            for await _ in levelChanges {
                guard let self else { return }
                await self.syncBatteryState(source: "Battery Monitor")
            }
        })

        scheduleTimerCompletionIfNeeded()
        startNASPollingLoop()
    }

    func handleAppBecameActive() {
        areActivitiesEnabled = ActivityAuthorizationInfo().areActivitiesEnabled
        batteryReading = coordinator.readDeviceBattery()
        snapshot = coordinator.loadSnapshot()
        if let existing = Activity<NightShiftAttributes>.activities.first {
            attachObservers(to: existing)
        } else {
            activeActivityID = nil
            activeIslandState = nil
            activityPushTokenHex = nil
        }

        Task { [weak self] in
            guard let self else { return }
            _ = await self.coordinator.handleTimerFinishedIfNeeded()
            await self.syncBatteryState(source: "App")
            await self.refreshNASStatus()
            self.refreshLocalSnapshot()
        }
    }

    @discardableResult
    func refreshNASStatus() async -> NASStatusSnapshot? {
        guard nasClient.isConfigured else {
            nasStatus = nil
            return nil
        }
        do {
            let status = try await nasClient.fetchStatus()
            nasStatus = status
            return status
        } catch {
            var disconnected = nasStatus ?? NASStatusSnapshot()
            disconnected.isConnected = false
            disconnected.lastErrorMessage = error.localizedDescription
            nasStatus = disconnected
            return disconnected
        }
    }

    func syncTokensToNASIfConfigured() async {
        guard nasClient.isConfigured else { return }
        try? await nasClient.registerTokens(
            activityToken: activityPushTokenHex,
            pushToStartToken: pushToStartTokenHex
        )
    }

    private func startNASPollingLoop() {
        nasPollTask?.cancel()
        nasPollTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                if self.nasClient.isConfigured {
                    await self.refreshNASStatus()
                }
                try? await Task.sleep(for: .seconds(20))
            }
        }
    }

    func startOrRefreshShift(forceNewShift: Bool = false) {
        Task { [weak self] in
            guard let self else { return }
            let message = await self.coordinator.startOrRefreshActivity(
                source: "App",
                forceNewShift: forceNewShift
            )
            self.lastStatusMessage = message
            self.refreshLocalSnapshot()
            if let existing = Activity<NightShiftAttributes>.activities.first {
                self.attachObservers(to: existing)
            }
        }
    }

    func startTimer(minutes: Int) {
        Task { [weak self] in
            guard let self else { return }
            let message = await self.coordinator.startTimer(minutes: minutes, source: "App")
            self.lastStatusMessage = message
            self.refreshLocalSnapshot()
            if let existing = Activity<NightShiftAttributes>.activities.first {
                self.attachObservers(to: existing)
            }
        }
    }

    func extendTimer(byMinutes minutes: Int = 5) {
        Task { [weak self] in
            guard let self else { return }
            let message = await self.coordinator.extendTimer(byMinutes: minutes, source: "App")
            self.lastStatusMessage = message
            self.refreshLocalSnapshot()
        }
    }

    func stopTimer() {
        Task { [weak self] in
            guard let self else { return }
            let message = await self.coordinator.stopTimer(source: "App")
            self.lastStatusMessage = message
            self.refreshLocalSnapshot()
        }
    }

    func setHoodieColor(_ color: NyxHoodieColor) {
        Task { [weak self] in
            guard let self else { return }
            await self.coordinator.setHoodieColor(color)
            self.refreshLocalSnapshot()
        }
    }

    func setOutfit(_ outfit: NyxOutfit) {
        Task { [weak self] in
            guard let self else { return }
            await self.coordinator.setOutfit(outfit)
            self.refreshLocalSnapshot()
        }
    }

    func startOrUpdatePreview(state: NyxIslandState, hoodieColor: NyxHoodieColor, outfit: NyxOutfit? = nil) {
        let authInfo = ActivityAuthorizationInfo()
        areActivitiesEnabled = authInfo.areActivitiesEnabled
        guard authInfo.areActivitiesEnabled else {
            lastStatusMessage = "Live Activities are disabled in iOS Settings."
            return
        }

        // For real on-phone states, route through the shared coordinator so state stays consistent.
        switch state {
        case .idle:
            startOrRefreshShift(forceNewShift: false)
            return
        case .timer:
            startTimer(minutes: 5)
            return
        case .charging, .music, .printDone, .nasTrouble:
            break
        }

        let contentState = NightShiftAttributes.ContentState(
            state: state,
            hoodieColor: hoodieColor,
            outfit: outfit ?? snapshot.outfit,
            updatedAt: .now
        )
        let content = ActivityContent(state: contentState, staleDate: nil)

        Task { [weak self] in
            if let existing = Activity<NightShiftAttributes>.activities.first {
                await existing.update(content)
                guard let self else { return }
                self.activeIslandState = state
                self.lastStatusMessage = "Updated look preview: \(state.displayName)."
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
                self.lastStatusMessage = "Showing \(state.displayName) look preview in Dynamic Island."
            } catch {
                self.lastStatusMessage = "Could not start Live Activity: \(error.localizedDescription)"
            }
        }
    }

    func endAllActivities() {
        Task { [weak self] in
            guard let self else { return }
            await self.coordinator.endAllActivities()
            self.activeActivityID = nil
            self.activeIslandState = nil
            self.activityPushTokenHex = nil
            self.observedActivityIDs.removeAll()
            self.lastStatusMessage = "Island cleared."
            self.refreshLocalSnapshot()
        }
    }

    // MARK: - Helpers

    private func syncBatteryState(source: String) async {
        batteryReading = coordinator.readDeviceBattery()
        guard batteryReading.isKnown else { return }
        _ = await coordinator.updateCharging(
            isCharging: batteryReading.isCharging,
            batteryPercent: batteryReading.percent,
            source: source
        )
        refreshLocalSnapshot()
    }

    private func refreshLocalSnapshot() {
        snapshot = coordinator.loadSnapshot()
        activeIslandState = Activity<NightShiftAttributes>.activities.first?.content.state.state
        scheduleTimerCompletionIfNeeded()
    }

    private func scheduleTimerCompletionIfNeeded() {
        timerFinishTask?.cancel()
        timerFinishTask = nil
        guard let end = snapshot.timerEndDate else { return }
        let remaining = end.timeIntervalSinceNow
        guard remaining > 0 else { return }

        timerFinishTask = Task { [weak self] in
            let waitNs = UInt64((remaining + 0.5) * 1_000_000_000)
            try? await Task.sleep(nanoseconds: waitNs)
            guard !Task.isCancelled, let self else { return }
            let changed = await self.coordinator.handleTimerFinishedIfNeeded()
            if changed {
                self.lastStatusMessage = "Timer finished."
                self.refreshLocalSnapshot()
            }
        }
    }

    private func attachObservers(to activity: Activity<NightShiftAttributes>) {
        activeActivityID = activity.id
        activeIslandState = activity.content.state.state

        guard !observedActivityIDs.contains(activity.id) else { return }
        observedActivityIDs.insert(activity.id)
        let id = activity.id

        observerTasks.append(Task { [weak self] in
            for await tokenData in activity.pushTokenUpdates {
                guard let self, self.activeActivityID == id else { continue }
                self.activityPushTokenHex = tokenData.map { String(format: "%02x", $0) }.joined()
                await self.syncTokensToNASIfConfigured()
            }
        })

        observerTasks.append(Task { [weak self] in
            for await content in activity.contentUpdates {
                guard let self, self.activeActivityID == id else { continue }
                self.activeIslandState = content.state.state
                self.snapshot = self.coordinator.loadSnapshot()
                self.scheduleTimerCompletionIfNeeded()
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
                        self.activityPushTokenHex = nil
                    }
                }
            }
        })
    }
}
