import SwiftUI

public enum CyanPose: String, Sendable, CaseIterable {
    case standingWithGift
    case waving
    case sitting
}

public enum CyanExpression: String, Sendable, CaseIterable {
    case smirk
    case wink
    case sleepy
}

/// Displays Cyan using the approved illustrated transparent anime sprites from her concept sheet.
public struct CyanCharacterView: View {
    public let pose: CyanPose
    public let expression: CyanExpression
    public let showGift: Bool
    public let isBlinking: Bool

    public init(
        pose: CyanPose = .standingWithGift,
        expression: CyanExpression = .smirk,
        showGift: Bool = true,
        isBlinking: Bool = false
    ) {
        self.pose = pose
        self.expression = expression
        self.showGift = showGift
        self.isBlinking = isBlinking
    }

    private var spriteAssetName: String {
        switch pose {
        case .sitting:
            return "CyanSprite_sitting"
        case .waving:
            return "CyanSprite_waving"
        case .standingWithGift:
            return showGift ? "CyanSprite_standingWithGift" : "CyanSprite_waving"
        }
    }

    public var body: some View {
        ZStack(alignment: .bottom) {
            Ellipse()
                .fill(
                    RadialGradient(
                        colors: [Color.black.opacity(0.42), Color.black.opacity(0.0)],
                        center: .center,
                        startRadius: 2,
                        endRadius: pose == .sitting ? 82 : 46
                    )
                )
                .frame(width: pose == .sitting ? 140 : 80, height: pose == .sitting ? 20 : 14)
                .offset(y: 4)

            Image(spriteAssetName)
                .resizable()
                .scaledToFit()
                .overlay(alignment: .topTrailing) {
                    if expression == .wink {
                        Image(systemName: "sparkle")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Color(red: 0.56, green: 0.96, blue: 1.0))
                            .shadow(color: Color(red: 0.25, green: 0.90, blue: 1.0).opacity(0.85), radius: 5)
                            .offset(x: -6, y: 12)
                    }
                }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(showGift ? "Cyan, visiting with a wrapped gift for the shelf" : "Cyan, visiting Nyx in her room")
    }
}
