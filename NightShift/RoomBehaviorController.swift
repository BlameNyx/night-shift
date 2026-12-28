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
    let preferredFacingLeft: Bool?
}

/// Gives Nyx an autonomous, calm life inside Her Room with deterministic frame-interpolated
/// walking so mid-walk taps pivot smoothly from her exact visual spot without shifting or warping.
@MainActor
@Observable
final class RoomBehaviorController {
    private(set) var staticPosition = CGPoint(x: 0.50, y: 0.72)
    private(set) var isWalking = false
    private(set) var facingLeft = false
    private(set) var isBlinking = false
    private(set) var activityCaption = "Hanging out"
    private(set) var jumpOffset: CGFloat = 0
    private(set) var showBlushSparkles = false
    private(set) var pokeCount = 0
    private(set) var speechBubbleText: String?
    private(set) var isMirroringLiveMusic = false

    var pose: NyxPose = .standing
    var expression: NyxExpression = .sleepy
    var accessory: NyxAccessory = .none
    var isIndependentMode = true
    var onPokeRecorded: ((Bool) -> Void)?
    var onStrokeRecorded: (() -> Void)?
    private var lastMirroredTrackKey: String?

    private var walkStartPosition = CGPoint(x: 0.50, y: 0.72)
    private var walkTargetPosition = CGPoint(x: 0.50, y: 0.72)
    private var walkStartTime: Date = .now
    private var walkDuration: TimeInterval = 1.0

    private var lastSpotID = "rug-idle"
    private var behaviorTask: Task<Void, Never>?
    private var walkCompletionTask: Task<Void, Never>?
    private var blinkTask: Task<Void, Never>?
    private var reactionResetTask: Task<Void, Never>?
    private var jumpResetTask: Task<Void, Never>?
    private var speechDismissTask: Task<Void, Never>?
    private var recentPokeTimestamps: [Date] = []
    private var lastStrokeAt: Date?
    private var manualPauseUntil: Date?
    private var isStarted = false

    private let arrivalQuips = [
        "Moon's looking good tonight.",
        "Checking the shelves.",
        "This spot's cozy.",
        "Good track.",
        "Quiet shift so far.",
        "Still watching the clock.",
    ]

    private let pokeCaptions = [
        "Hey.",
        "Watch the hoodie.",
        "Easy there.",
        "One more poke...",
    ]
    private let strokeCaptions = [
        "Hmph… okay, fine.",
        "Don't get used to it.",
        "You're lucky I like you.",
    ]

    var position: CGPoint {
        resolvedMovement(at: .now).position
    }

    /// Deterministic frame sample used by `RoomSceneView`'s `TimelineView`.
    /// Smoothstep eases position and a sine envelope smoothly ramps stride legs in and out of zero.
    func resolvedMovement(at date: Date) -> (position: CGPoint, walkPhase: CGFloat) {
        guard isWalking else {
            return (staticPosition, 0)
        }
        let elapsed = max(0, date.timeIntervalSince(walkStartTime))
        let t = min(1.0, elapsed / max(walkDuration, 0.001))
        let eased = t * t * (3.0 - 2.0 * t)
        let x = walkStartPosition.x + (walkTargetPosition.x - walkStartPosition.x) * eased
        let y = walkStartPosition.y + (walkTargetPosition.y - walkStartPosition.y) * eased
        let envelope = sin(t * .pi)
        let phase = CGFloat(envelope * sin(elapsed * 7.2))
        return (CGPoint(x: x, y: y), phase)
    }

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
            maxDwellSeconds: 20,
            preferredFacingLeft: nil
        ),
        RoomActivitySpot(
            id: "rug-music",
            point: CGPoint(x: 0.49, y: 0.74),
            pose: .sitting,
            expression: .vibing,
            accessory: .headphones,
            caption: "Listening to music",
            minDwellSeconds: 14,
            maxDwellSeconds: 24,
            preferredFacingLeft: false
        ),
        RoomActivitySpot(
            id: "window-moon",
            point: CGPoint(x: 0.34, y: 0.64),
            pose: .standing,
            expression: .sleepy,
            accessory: .none,
            caption: "Watching the moon",
            minDwellSeconds: 11,
            maxDwellSeconds: 19,
            preferredFacingLeft: nil
        ),
        RoomActivitySpot(
            id: "shelves-browse",
            point: CGPoint(x: 0.67, y: 0.64),
            pose: .standing,
            expression: .focused,
            accessory: .none,
            caption: "Looking at the shelves",
            minDwellSeconds: 10,
            maxDwellSeconds: 17,
            preferredFacingLeft: nil
        ),
        RoomActivitySpot(
            id: "chair-read",
            point: CGPoint(x: 0.27, y: 0.84),
            pose: .reading,
            expression: .focused,
            accessory: .none,
            caption: "Reading by the lamp",
            minDwellSeconds: 16,
            maxDwellSeconds: 26,
            preferredFacingLeft: false
        ),
        RoomActivitySpot(
            id: "chair-nap",
            point: CGPoint(x: 0.26, y: 0.83),
            pose: .sleeping,
            expression: .asleep,
            accessory: .none,
            caption: "Dozing by the lamp",
            minDwellSeconds: 16,
            maxDwellSeconds: 24,
            preferredFacingLeft: false
        ),
        RoomActivitySpot(
            id: "desk-check",
            point: CGPoint(x: 0.69, y: 0.77),
            pose: .standing,
            expression: .focused,
            accessory: .none,
            caption: "Checking her desk",
            minDwellSeconds: 12,
            maxDwellSeconds: 19,
            preferredFacingLeft: nil
        ),
    ]

    func start(reduceMotion: Bool) {
        guard !isStarted else { return }
        isStarted = true
        restartLoops(reduceMotion: reduceMotion)
    }

    func stop() {
        isStarted = false
        let current = resolvedMovement(at: .now).position
        behaviorTask?.cancel()
        walkCompletionTask?.cancel()
        blinkTask?.cancel()
        reactionResetTask?.cancel()
        jumpResetTask?.cancel()
        speechDismissTask?.cancel()
        behaviorTask = nil
        walkCompletionTask = nil
        blinkTask = nil
        reactionResetTask = nil
        jumpResetTask = nil
        speechDismissTask = nil
        staticPosition = current
        isWalking = false
        isBlinking = false
        jumpOffset = 0
        showBlushSparkles = false
        speechBubbleText = nil
    }

    func say(_ text: String, duration: TimeInterval = 4.5, reduceMotion: Bool = false) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        speechDismissTask?.cancel()
        if reduceMotion {
            speechBubbleText = trimmed
        } else {
            withAnimation(.easeOut(duration: 0.22)) {
                speechBubbleText = trimmed
            }
        }
        speechDismissTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(duration))
            guard !Task.isCancelled, let self else { return }
            self.clearSpeech(reduceMotion: reduceMotion)
        }
    }

    func clearSpeech(reduceMotion: Bool = false) {
        speechDismissTask?.cancel()
        speechDismissTask = nil
        if reduceMotion {
            speechBubbleText = nil
        } else {
            withAnimation(.easeOut(duration: 0.2)) {
                speechBubbleText = nil
            }
        }
    }

    func updateReduceMotion(_ reduceMotion: Bool) {
        guard isStarted else { return }
        if reduceMotion {
            if isWalking {
                staticPosition = walkTargetPosition
                isWalking = false
                walkCompletionTask?.cancel()
                walkCompletionTask = nil
            }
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
            arrivalFacingLeft: nil,
            reduceMotion: reduceMotion
        )
    }

    func walkToWindow(reduceMotion: Bool) {
        guard let windowSpot = spots.first(where: { $0.id == "window-moon" }) else { return }
        manualPauseUntil = Date().addingTimeInterval(18)
        lastSpotID = windowSpot.id
        performWalk(
            to: windowSpot.point,
            arrivalPose: windowSpot.pose,
            arrivalExpression: windowSpot.expression,
            arrivalAccessory: accessory,
            arrivalCaption: windowSpot.caption,
            arrivalFacingLeft: windowSpot.preferredFacingLeft,
            reduceMotion: reduceMotion
        )
    }

    /// Tapping Nyx makes her hop. Five quick pokes within 3 seconds make her grumpy for 5 seconds.
    func poke(reduceMotion: Bool, now: Date = .now) {
        if isWalking {
            staticPosition = resolvedMovement(at: now).position
            isWalking = false
            walkCompletionTask?.cancel()
            walkCompletionTask = nil
        }
        pose = .standing
        manualPauseUntil = now.addingTimeInterval(14)

        recentPokeTimestamps = recentPokeTimestamps.filter { now.timeIntervalSince($0) <= 3.0 }
        recentPokeTimestamps.append(now)
        pokeCount = recentPokeTimestamps.count

        reactionResetTask?.cancel()
        jumpResetTask?.cancel()

        if !reduceMotion {
            withAnimation(.spring(response: 0.16, dampingFraction: 0.58)) {
                jumpOffset = -22
            }
            jumpResetTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(190))
                guard !Task.isCancelled, let self else { return }
                withAnimation(.spring(response: 0.24, dampingFraction: 0.72)) {
                    self.jumpOffset = 0
                }
            }
        } else {
            jumpOffset = 0
        }

        if recentPokeTimestamps.count >= 5 {
            recentPokeTimestamps.removeAll()
            pokeCount = 5
            expression = .grumpy
            showBlushSparkles = false
            activityCaption = "Grumpy"
            say("Okay, that's five. Hands off.", duration: 5.0, reduceMotion: reduceMotion)
            onPokeRecorded?(true)

            reactionResetTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(5.0))
                guard !Task.isCancelled, let self else { return }
                self.expression = .sleepy
                self.pokeCount = 0
                self.activityCaption = "Hanging out"
            }
        } else {
            let idx = (recentPokeTimestamps.count - 1) % pokeCaptions.count
            expression = expression == .asleep ? .worried : (recentPokeTimestamps.count >= 3 ? .focused : .sleepy)
            showBlushSparkles = false
            activityCaption = "Startled"
            say(pokeCaptions[idx], duration: 2.5, reduceMotion: reduceMotion)
            onPokeRecorded?(false)

            reactionResetTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(2.5))
                guard !Task.isCancelled, let self else { return }
                self.expression = .sleepy
                self.pokeCount = 0
                self.activityCaption = "Hanging out"
            }
        }
    }

    /// Dragging gently across Nyx makes her blush and immediately calms her if she was grumpy.
    func stroke(reduceMotion: Bool, now: Date = .now) {
        if let lastStrokeAt, now.timeIntervalSince(lastStrokeAt) < 0.45 {
            return
        }
        lastStrokeAt = now

        if isWalking {
            staticPosition = resolvedMovement(at: now).position
            isWalking = false
            walkCompletionTask?.cancel()
            walkCompletionTask = nil
        }
        if pose == .walking {
            pose = .standing
        }
        manualPauseUntil = now.addingTimeInterval(14)
        recentPokeTimestamps.removeAll()
        pokeCount = 0

        expression = .blushing
        showBlushSparkles = !reduceMotion
        activityCaption = "Blushing"
        say(strokeCaptions.randomElement() ?? "Hmph… okay, fine.", duration: 4.5, reduceMotion: reduceMotion)
        onStrokeRecorded?()

        reactionResetTask?.cancel()
        reactionResetTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(4.5))
            guard !Task.isCancelled, let self else { return }
            self.expression = .sleepy
            self.showBlushSparkles = false
            self.activityCaption = "Hanging out"
        }
    }

    func applyManualSelection(
        pose: NyxPose,
        expression: NyxExpression,
        accessory: NyxAccessory,
        reduceMotion: Bool
    ) {
        manualPauseUntil = Date().addingTimeInterval(24)

        let targetSpot: RoomActivitySpot? = switch pose {
        case .reading: spots.first { $0.id == "chair-read" }
        case .sleeping: spots.first { $0.id == "chair-nap" }
        case .sitting: spots.first { $0.id == "rug-music" }
        case .standing, .walking: nil
        }

        if let targetSpot {
            lastSpotID = targetSpot.id
            performWalk(
                to: targetSpot.point,
                arrivalPose: pose,
                arrivalExpression: expression,
                arrivalAccessory: accessory,
                arrivalCaption: targetSpot.caption,
                arrivalFacingLeft: targetSpot.preferredFacingLeft,
                reduceMotion: reduceMotion
            )
        } else if pose == .walking {
            let next = pickNextSpot()
            lastSpotID = next.id
            performWalk(
                to: next.point,
                arrivalPose: .standing,
                arrivalExpression: expression,
                arrivalAccessory: accessory,
                arrivalCaption: "Strolling around",
                arrivalFacingLeft: nil,
                reduceMotion: reduceMotion
            )
        } else {
            self.pose = pose
            self.expression = expression
            self.accessory = accessory
            activityCaption = "Hanging out"
            if isWalking {
                staticPosition = resolvedMovement(at: .now).position
                isWalking = false
                walkCompletionTask?.cancel()
                walkCompletionTask = nil
            }
        }
    }

    /// Gently mirrors live on-phone island state (e.g. timer or charging) when user hasn't
    /// recently overridden Nyx manually.
    func syncFromIslandState(_ state: NyxIslandState, reduceMotion: Bool) {
        if let pauseUntil = manualPauseUntil, Date() < pauseUntil {
            return
        }
        switch state {
        case .timer:
            accessory = .clock
            if !isWalking {
                expression = .focused
                activityCaption = "Watching your timer"
            }
        case .charging:
            if let napSpot = spots.first(where: { $0.id == "chair-nap" }), lastSpotID != napSpot.id {
                lastSpotID = napSpot.id
                performWalk(
                    to: napSpot.point,
                    arrivalPose: .sleeping,
                    arrivalExpression: .asleep,
                    arrivalAccessory: .none,
                    arrivalCaption: "Asleep on the charger",
                    arrivalFacingLeft: napSpot.preferredFacingLeft,
                    reduceMotion: reduceMotion
                )
            }
        case .idle, .music, .printDone, .nasTrouble:
            if accessory == .clock {
                accessory = .none
            }
        }
    }

    /// Mirrors live Spotify playback from the Home Assistant / NAS bridge inside Her Room.
    /// Returns `true` when a brand-new music session started so the journal can log it honestly.
    @discardableResult
    func syncFromNASStatus(_ status: NASStatusSnapshot, reduceMotion: Bool) -> Bool {
        guard status.isConnected else { return false }
        if status.isPlayingMusic {
            let trackKey = "\(status.nowPlayingTitle ?? "")|\(status.nowPlayingArtist ?? "")"
            let startedNewSession = (!isMirroringLiveMusic || lastMirroredTrackKey != trackKey)
            isMirroringLiveMusic = true
            lastMirroredTrackKey = trackKey

            if let pauseUntil = manualPauseUntil, Date() < pauseUntil {
                return startedNewSession
            }
            accessory = .headphones
            if !isWalking && pose != .sleeping {
                expression = .vibing
                if let title = status.nowPlayingTitle, !title.isEmpty {
                    activityCaption = "Listening: \(title)"
                } else {
                    activityCaption = "Listening to music"
                }
            }
            return startedNewSession
        } else if isMirroringLiveMusic {
            isMirroringLiveMusic = false
            lastMirroredTrackKey = nil
            if accessory == .headphones {
                accessory = .none
            }
            if !isWalking && expression == .vibing {
                expression = .sleepy
                activityCaption = "Hanging out"
            }
        }
        return false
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
                        arrivalFacingLeft: next.preferredFacingLeft,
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

    /// Starts a walk from her exact live interpolated position so mid-walk retargeting never jumps.
    func performWalk(
        to target: CGPoint,
        arrivalPose: NyxPose,
        arrivalExpression: NyxExpression,
        arrivalAccessory: NyxAccessory,
        arrivalCaption: String,
        arrivalFacingLeft: Bool?,
        reduceMotion: Bool,
        now: Date = .now
    ) {
        let current = resolvedMovement(at: now).position
        walkCompletionTask?.cancel()
        walkCompletionTask = nil

        let dx = target.x - current.x
        let dy = target.y - current.y
        let distance = hypot(dx, dy)

        if distance < 0.02 {
            staticPosition = target
            isWalking = false
            pose = arrivalPose
            expression = arrivalExpression
            accessory = arrivalAccessory
            activityCaption = arrivalCaption
            if let arrivalFacingLeft {
                facingLeft = arrivalFacingLeft
            }
            return
        }

        // Only flip when movement has meaningful horizontal component.
        if abs(dx) > 0.025 {
            facingLeft = dx < 0
        }

        if reduceMotion {
            staticPosition = target
            isWalking = false
            pose = arrivalPose
            expression = arrivalExpression
            accessory = arrivalAccessory
            activityCaption = arrivalCaption
            if let arrivalFacingLeft {
                facingLeft = arrivalFacingLeft
            }
            return
        }

        let duration = min(max(Double(distance) * 3.1, 0.85), 2.15)
        walkStartPosition = current
        walkTargetPosition = target
        walkStartTime = now
        walkDuration = duration
        staticPosition = current
        isWalking = true

        pose = .walking
        expression = arrivalExpression == .asleep ? .sleepy : arrivalExpression
        activityCaption = "Strolling around"

        walkCompletionTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(Int(duration * 1000) + 16))
            guard !Task.isCancelled, let self else { return }
            self.staticPosition = target
            self.isWalking = false
            if let arrivalFacingLeft {
                self.facingLeft = arrivalFacingLeft
            }
            self.pose = arrivalPose
            self.expression = arrivalExpression
            self.accessory = arrivalAccessory
            self.activityCaption = arrivalCaption
            self.walkCompletionTask = nil
            if arrivalPose != .sleeping && self.speechBubbleText == nil && Double.random(in: 0..<1) < 0.35 {
                let quip = self.arrivalQuips.randomElement() ?? "Quiet shift so far."
                self.say(quip, duration: 4.0, reduceMotion: reduceMotion)
            }
        }
    }

    /// Exposed for unit testing smooth deterministic movement math.
    func beginWalkForTesting(from start: CGPoint, to target: CGPoint, startTime: Date, duration: TimeInterval) {
        staticPosition = start
        walkStartPosition = start
        walkTargetPosition = target
        walkStartTime = startTime
        walkDuration = duration
        isWalking = true
    }
}
