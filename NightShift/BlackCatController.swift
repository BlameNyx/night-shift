import Foundation
import Observation

enum BlackCatPose: String, Sendable, CaseIterable {
    case curled = "BlackCat_curled"
    case loaf = "BlackCat_loaf"
    case stretched = "BlackCat_stretched"
}

struct BlackCatSpot: Equatable, Sendable {
    let id: String
    let u: Double
    let v: Double
    let preferredPose: BlackCatPose
    let scale: CGFloat
}

/// The black cat sleeps on everything in Her Room and completely ignores you.
@MainActor
@Observable
final class BlackCatController {
    static let spots: [BlackCatSpot] = [
        .init(id: "rug", u: 0.62, v: 0.77, preferredPose: .curled, scale: 0.92),
        .init(id: "windowsill", u: 0.27, v: 0.37, preferredPose: .loaf, scale: 0.68),
        .init(id: "shelf", u: 0.74, v: 0.21, preferredPose: .stretched, scale: 0.62),
        .init(id: "desk", u: 0.87, v: 0.74, preferredPose: .loaf, scale: 0.72),
        .init(id: "floorLeft", u: 0.20, v: 0.83, preferredPose: .stretched, scale: 0.90),
    ]

    static let ignoreLines: [String] = [
        "The cat heard you. It chose violence (silence).",
        "One ear twitched. That's a five-star review.",
        "Zero thoughts. Just gravity and spite.",
        "It's not ignoring you specifically. Probably.",
        "Rent-free, completely unbothered.",
        "If it fits, it refuses to acknowledge us.",
        "Do not disturb the nocturnal loaf.",
        "He moved half an inch. Huge day for him."
    ]

    var currentSpot: BlackCatSpot
    var pose: BlackCatPose
    var earTwitch = false

    private var roamTask: Task<Void, Never>?
    private var lastLineIndex = -1

    init(initialSpot: BlackCatSpot = BlackCatController.spots[0]) {
        self.currentSpot = initialSpot
        self.pose = initialSpot.preferredPose
    }

    func start() {
        pickNextSpot(avoidCurrent: false)
        roamTask?.cancel()
        roamTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(Double.random(in: 180...300)))
                guard !Task.isCancelled, let self else { break }
                self.pickNextSpot(avoidCurrent: true)
            }
        }
    }

    func stop() {
        roamTask?.cancel()
        roamTask = nil
    }

    func pickNextSpot(avoidCurrent: Bool) {
        let pool = avoidCurrent
            ? Self.spots.filter { $0.id != currentSpot.id }
            : Self.spots
        guard let next = pool.randomElement() else { return }
        currentSpot = next
        pose = next.preferredPose
    }

    /// Triggers a tiny ear twitch without moving or waking up, returning a deadpan quip.
    func pokeAndIgnore() -> String {
        earTwitch = true
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(260))
            self?.earTwitch = false
        }
        let nextIndex = (lastLineIndex + 1 + Int.random(in: 0..<max(1, Self.ignoreLines.count - 1))) % Self.ignoreLines.count
        lastLineIndex = nextIndex
        return Self.ignoreLines[nextIndex]
    }
}
