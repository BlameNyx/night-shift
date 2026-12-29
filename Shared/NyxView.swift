import SwiftUI

/// Displays Nyx using the approved illustrated transparent anime sprites in Her Room
/// (`detailLevel == .fullBody`) and the matching upgraded shaded anime portraits at
/// portrait/Island sizes, keeping the exact modular public API across all targets.
public struct NyxView: View {
    public let expression: NyxExpression
    public let accessory: NyxAccessory
    public let outfit: NyxOutfit
    public let hoodieColor: NyxHoodieColor
    public let detailLevel: NyxDetailLevel
    public let pose: NyxPose
    public let walkPhase: CGFloat
    public let isBlinking: Bool
    public let moodSway: CGFloat

    public init(
        expression: NyxExpression = .sleepy,
        accessory: NyxAccessory = .none,
        outfit: NyxOutfit = .hoodie,
        hoodieColor: NyxHoodieColor = .gothicBlack,
        detailLevel: NyxDetailLevel = .full,
        pose: NyxPose = .standing,
        walkPhase: CGFloat = 0,
        isBlinking: Bool = false,
        moodSway: CGFloat = 0
    ) {
        self.expression = expression
        self.accessory = accessory
        self.outfit = outfit
        self.hoodieColor = hoodieColor
        self.detailLevel = detailLevel
        self.pose = pose
        self.walkPhase = walkPhase
        self.isBlinking = isBlinking
        self.moodSway = moodSway
    }

    private var isFullBody: Bool { detailLevel == .fullBody }

    private var spriteAssetName: String {
        switch pose {
        case .sleeping:
            return "NyxSprite_sleeping"
        case .reading:
            return "NyxSprite_reading"
        case .sitting:
            return "NyxSprite_sitting"
        case .walking:
            return outfit == .hoodie ? "NyxSprite_walking" : "NyxOutfit_\(outfit.rawValue)"
        case .standing:
            return outfit == .hoodie ? "NyxSprite_standing" : "NyxOutfit_\(outfit.rawValue)"
        }
    }

    private var portraitAssetName: String {
        let state: NyxIslandState = switch expression {
        case .asleep: .charging
        case .vibing: .music
        case .proud: .printDone
        case .focused: .timer
        case .worried: .nasTrouble
        case .sleepy, .grumpy, .blushing: .idle
        }
        return detailLevel == .compact ? state.compactPortraitAssetName : state.portraitAssetName
    }

    private var hoodieHueRotation: Angle {
        guard outfit == .hoodie else { return .zero }
        switch hoodieColor {
        case .gothicBlack, .charcoal: return .zero
        case .plum: return .degrees(20)
        case .midnightBlue: return .degrees(-30)
        }
    }

    private var hoodieSaturation: Double {
        guard outfit == .hoodie, hoodieColor == .charcoal else { return 1.0 }
        return 0.48
    }

    public var body: some View {
        Group {
            if isFullBody {
                fullBodySpriteView
            } else {
                Image(portraitAssetName)
                    .resizable()
                    .scaledToFill()
                    .hueRotation(hoodieHueRotation)
                    .saturation(hoodieSaturation)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityDescription)
    }

    private var fullBodySpriteView: some View {
        let bounceY: CGFloat = (pose == .walking) ? abs(walkPhase) * -5.0 : 0
        let walkLean: Double = (pose == .walking) ? Double(walkPhase) * 2.2 : 0
        let isGroundedPose = (pose == .sitting || pose == .reading || pose == .sleeping)

        return ZStack(alignment: .bottom) {
            // Soft grounded shadow under boots or cushion
            Ellipse()
                .fill(
                    RadialGradient(
                        colors: [Color.black.opacity(0.42), Color.black.opacity(0.0)],
                        center: .center,
                        startRadius: 2,
                        endRadius: isGroundedPose ? 90 : 46
                    )
                )
                .frame(width: isGroundedPose ? 156 : 78, height: isGroundedPose ? 22 : 14)
                .offset(y: 4)

            Image(spriteAssetName)
                .resizable()
                .scaledToFit()
                .hueRotation(hoodieHueRotation)
                .saturation(hoodieSaturation)
                .overlay {
                    if expression == .blushing {
                        RadialGradient(
                            colors: [Color(red: 1.0, green: 0.56, blue: 0.72).opacity(0.28), .clear],
                            center: UnitPoint(x: 0.5, y: 0.22),
                            startRadius: 4,
                            endRadius: 46
                        )
                        .blendMode(.screen)
                        .allowsHitTesting(false)
                    } else if expression == .grumpy {
                        RadialGradient(
                            colors: [Color(red: 0.96, green: 0.34, blue: 0.44).opacity(0.22), .clear],
                            center: UnitPoint(x: 0.5, y: 0.20),
                            startRadius: 4,
                            endRadius: 42
                        )
                        .allowsHitTesting(false)
                    }
                }
                .offset(y: bounceY)
                .rotationEffect(.degrees(walkLean + Double(moodSway)), anchor: .bottom)
        }
    }

    private var accessibilityDescription: String {
        var parts: [String] = ["Nyx", expression.displayName.lowercased()]
        if isFullBody {
            parts.append(pose.displayName.lowercased())
        }
        parts.append("wearing \(outfit.displayName.lowercased())")
        if accessory != .none {
            parts.append("with \(accessory.displayName.lowercased())")
        }
        return parts.joined(separator: ", ")
    }
}
