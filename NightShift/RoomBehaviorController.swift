import Foundation
import Observation
import SwiftUI

struct RoomActivitySpot: Sendable {
    let id: String
    let point: CGPoint
    let pose: NyxPose
    let expression: NyxExpression
    let accessory: NyxAccessory
    let caption: String
    let minDwellSeconds: Double
    let maxDwellSeconds: Double
}

/// Gives Nyx an autonomous, calm life inside Her Room: she quietly picks activities on her own,
/// strolls between cozy spots, blinks naturally, and yields gracefully when you tap the floor.
@MainActor
@Observable
final class RoomBehaviorController {
    private(set) var position = CGPoint(x: 0.50, y: 0.72)
    private(set) var facingLeft = false
    private(set) var walkPhase: CGFloat = 0
    private(set) var isBlinking = false
    private(set) var activityCaption = "Hanging out"

    var pose: NyxPose = .standing
    var expression: NyxExpression = .sleepy
    var accessory: NyxAccessory = .none
    var isIndependentMode = true

    private var lastSpotID = "rug-idle"
    private var behaviorTask: Task<Void, Never>?
    private var walkTask: Task<Void, Never>?
    private var blinkTask: Task<Void, Never>?
    private var manualPauseUntil: Date?
    private var isStarted = false

    /// Normalized (u, v) coordinates calibrated to the 9:16 `RoomBackground` artwork.
    private let spots: [RoomActivitySpot] = [
        RoomActivitySpot(
            id: "rug-idle",
            point: CGPoint(x: 0.50, y: 0.72),
            pose: .standing,
            expression: .sleepy,
            accessory: .none,
            caption: "Hanging out on the rug",
            minDwellSeconds: 12,
            maxDwellSeconds: 20
        ),
        RoomActivitySpot(
            id: "rug-music",
            point: CGPoint(x: 0.49, y: 0.74),
            pose: .sitting,
            expression: .vibing,
            accessory: .headphones,
            caption: "Listening to music",
            minDwellSeconds: 14,
            maxDwellSeconds: 24
        ),
        RoomActivitySpot(
            id: "window-moon",
            point: CGPoint(x: 0.34, y: 0.64),
            pose: .standing,
            expression: .sleepy,
            accessory: .none,
            caption: "Watching the moon",
            minDwellSeconds: 11,
            maxDwellSeconds: 19
        ),
        RoomActivitySpot(
            id: "shelves-browse",
            point: CGPoint(x: 0.67, y: 0.64),
            pose: .standing,
            expression: .focused,
            accessory: .none,
            caption: "Looking at the shelves",
            minDwellSeconds: 10,
            maxDwellSeconds: 17
        ),
        RoomActivitySpot(
            id: "chair-read",
            point: CGPoint(x: 0.27, y: 0.84),
            pose: .reading,
            expression: .focused,
            accessory: .none,
            caption: "Reading by the lamp",
            minDwellSeconds: 16,
            maxDwellSeconds: 26
        ),
        RoomActivitySpot(
            id: "chair-nap",
            point: CGPoint(x: 0.26, y: 0.83),
            pose: .sleeping,
            expression: .asleep,
            accessory: .none,
            caption: "Dozing by the lamp",
            minDwellSeconds: 16,
            maxDwellSeconds: 24
        ),
        RoomActivitySpot(
            id: "desk-check",
            point: CGPoint(x: 0.69, y: 0.77),
            pose: .standing,
            expression: .focused,
            accessory: .none,
            caption: "Checking her desk",
            minDwellSeconds: 12,
            maxDwellSeconds: 19
        ),
    ]

    func start(reduceMotion: Bool) {
        guard !isStarted else { return }
        isStarted = true
        restartLoops(reduceMotion: reduceMotion)
    }

    func stop() {
        isStarted = false
        behaviorTask?.cancel()
        walkTask?.cancel()
        blinkTask?.cancel()
        behaviorTask = nil
        walkTask = nil
        blinkTask = nil
        walkPhase = 0
        isBlinking = false
    }

    func updateReduceMotion(_ reduceMotion: Bool) {
        guard isStarted else { return }
        if reduceMotion {
            walkPhase = 0
            isBlinking = false
            blinkTask?.cancel()
            blinkTask = nil
        } else if blinkTask == nil {
            startBlinkLoop()
        }
    }

    func toggleIndependentMode(reduceMotion: Bool) {
        isIndependentMode.toggle()
        if isIndependentMode {
            manualPauseUntil = nil
            activityCaption = "Back on her own"
            restartBehaviorLoop(reduceMotion: reduceMotion)
        } else {
            behaviorTask?.cancel()
            behaviorTask = nil
            activityCaption = "Waiting here"
        }
    }

    func walkToUserTap(_ rawUV: CGPoint, reduceMotion: Bool) {
        let target = CGPoint(
            x: min(max(rawUV.x, 0.21), 0.77),
            y: min(max(rawUV.y, 0.63), 0.86)
        )
        manualPauseUntil = Date().addingTimeInterval(18)
        performWalk(
            to: target,
            arrivalPose: .standing,
            arrivalExpression: expression == .asleep ? .sleepy : expression,
            arrivalAccessory: accessory,
            arrivalCaption: "Hanging out",
            reduceMotion: reduceMotion
        )
    }

    func applyManualSelection(
        pose: NyxPose,
        expression: NyxExpression,
        accessory: NyxAccessory,
        reduceMotion: Bool
    ) {
        manualPauseUntil = Date().addingTimeInterval(24)
        self.pose = pose
        self.expression = expression
        self.accessory = accessory

        let targetSpot: RoomActivitySpot? = switch pose {
        case .reading: spots.first { $0.id == "chair-read" }
        case .sleeping: spots.first { $0.id == "chair-nap" }
        case .sitting: spots.first { $0.id == "rug-music" }
        case .standing, .walking: nil
        }

        if let targetSpot {
            lastSpotID = targetSpot.id
            activityCaption = targetSpot.caption
            movePositionSmoothly(to: targetSpot.point, reduceMotion: reduceMotion)
        } else {
            activityCaption = pose == .walking ? "Strolling around" : "Hanging out"
            if pose == .walking && !reduceMotion {
                startStrideLoop()
            } else {
                walkTask?.cancel()
                walkPhase = 0
            }
        }
    }

    // MARK: - Loops

    private func restartLoops(reduceMotion: Bool) {
        restartBehaviorLoop(reduceMotion: reduceMotion)
        if !reduceMotion {
            startBlinkLoop()
        }
    }

    private func restartBehaviorLoop(reduceMotion: Bool) {
        behaviorTask?.cancel()
        behaviorTask = Task { @MainActor [weak self] in
            // First spontaneous move happens quickly so Nyx feels alive right away.
            try? await Task.sleep(for: .seconds(5))
            while !Task.isCancelled {
                guard let self else { return }
                if self.isIndependentMode {
                    if let pauseUntil = self.manualPauseUntil, Date() < pauseUntil {
                        try? await Task.sleep(for: .seconds(3))
                        continue
                    }
                    let next = self.pickNextSpot()
                    self.lastSpotID = next.id
                    self.performWalk(
                        to: next.point,
                        arrivalPose: next.pose,
                        arrivalExpression: next.expression,
                        arrivalAccessory: next.accessory,
                        arrivalCaption: next.caption,
                        reduceMotion: reduceMotion
                    )
                    let dwell = Double.random(in: next.minDwellSeconds...next.maxDwellSeconds)
                    try? await Task.sleep(for: .seconds(dwell))
                } else {
                    try? await Task.sleep(for: .seconds(3))
                }
            }
        }
    }

    private func startBlinkLoop() {
        blinkTask?.cancel()
        blinkTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                let wait = Double.random(in: 3.8...6.8)
                try? await Task.sleep(for: .seconds(wait))
                guard !Task.isCancelled, let self else { return }
                guard self.expression != .asleep else { continue }
                self.isBlinking = true
                try? await Task.sleep(for: .milliseconds(140))
                self.isBlinking = false
            }
        }
    }

    private func pickNextSpot() -> RoomActivitySpot {
        let options = spots.filter { $0.id != lastSpotID }
        return options.randomElement() ?? spots[0]
    }

    private func performWalk(
        to target: CGPoint,
        arrivalPose: NyxPose,
        arrivalExpression: NyxExpression,
        arrivalAccessory: NyxAccessory,
        arrivalCaption: String,
        reduceMotion: Bool
    ) {
        walkTask?.cancel()
        let dx = target.x - position.x
        let dy = target.y - position.y
        let distance = hypot(dx, dy)

        if distance < 0.025 {
            pose = arrivalPose
            expression = arrivalExpression
            accessory = arrivalAccessory
            activityCaption = arrivalCaption
            walkPhase = 0
            return
        }

        facingLeft = dx < -0.02
        activityCaption = "Strolling around"

        if reduceMotion {
            position = target
            pose = arrivalPose
            expression = arrivalExpression
            accessory = arrivalAccessory
            activityCaption = arrivalCaption
            walkPhase = 0
            return
        }

        let duration = min(max(Double(distance) * 3.0, 0.9), 2.1)
        pose = .walking
        expression = arrivalExpression == .asleep ? .sleepy : arrivalExpression
        startStrideLoop()

        withAnimation(.easeInOut(duration: duration)) {
            position = target
        }

        walkTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(Int(duration * 1000)))
            guard !Task.isCancelled, let self else { return }
            withAnimation(.easeOut(duration: 0.22)) {
                self.walkPhase = 0
            }
            self.facingLeft = false
            self.pose = arrivalPose
            self.expression = arrivalExpression
            self.accessory = arrivalAccessory
            self.activityCaption = arrivalCaption
        }
    }

    private func movePositionSmoothly(to target: CGPoint, reduceMotion: Bool) {
        walkTask?.cancel()
        walkPhase = 0
        facingLeft = (target.x - position.x) < -0.02
        if reduceMotion {
            position = target
        } else {
            withAnimation(.easeInOut(duration: 0.75)) {
                position = target
            }
        }
    }

    private func startStrideLoop() {
        walkPhase = -1
        withAnimation(.easeInOut(duration: 0.38).repeatForever(autoreverses: true)) {
            walkPhase = 1
        }
    }
}
