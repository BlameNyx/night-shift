import SwiftUI

/// Maps logical `nyx.svg` character coordinates into any SwiftUI view `CGRect`.
public struct NyxCoord: Sendable {
    public let minX: CGFloat
    public let minY: CGFloat
    public let scale: CGFloat
    public let offsetX: CGFloat
    public let offsetY: CGFloat

    public init(rect: CGRect, viewport: CGRect) {
        self.minX = viewport.minX
        self.minY = viewport.minY
        let sx = rect.width / viewport.width
        let sy = rect.height / viewport.height
        self.scale = min(sx, sy)
        self.offsetX = rect.midX - (viewport.width * scale) / 2.0
        self.offsetY = rect.midY - (viewport.height * scale) / 2.0
    }

    public func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
        CGPoint(
            x: offsetX + (x - minX) * scale,
            y: offsetY + (y - minY) * scale
        )
    }

    public func len(_ v: CGFloat) -> CGFloat {
        v * scale
    }

    public func ellipse(cx: CGFloat, cy: CGFloat, rx: CGFloat, ry: CGFloat) -> CGRect {
        let p = pt(cx - rx, cy - ry)
        return CGRect(x: p.x, y: p.y, width: len(rx * 2), height: len(ry * 2))
    }

    public func box(x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat) -> CGRect {
        let p = pt(x, y)
        return CGRect(x: p.x, y: p.y, width: len(w), height: len(h))
    }
}

public enum NyxViewport {
    /// Full standing/walking/sitting/reading/sleeping character inside Her Room.
    public static let fullBody = CGRect(x: -10, y: 2, width: 122, height: 226)
    /// Full portrait (hair, face, choker, oversized hoodie, chest moon).
    public static let full = CGRect(x: -4, y: 2, width: 110, height: 156)
    /// Expanded Dynamic Island & Lock Screen bust (head, choker, upper shoulders).
    public static let medium = CGRect(x: 4, y: 2, width: 94, height: 114)
    /// Compact & Minimal Dynamic Island (~32pt tight head-only crop).
    public static let compact = CGRect(x: 13, y: 12, width: 76, height: 76)

    public static func forDetail(_ detail: NyxDetailLevel) -> CGRect {
        switch detail {
        case .fullBody: fullBody
        case .full: full
        case .medium: medium
        case .compact: compact
        }
    }
}

// MARK: - Hair & Body Shapes (rebuilt from nyx.svg)

public struct NyxBackHairShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.full) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(10, 58))
        p.addCurve(to: c.pt(51, 6), control1: c.pt(6, 14), control2: c.pt(32, 6))
        p.addCurve(to: c.pt(92, 58), control1: c.pt(70, 6), control2: c.pt(96, 14))
        p.addCurve(to: c.pt(102, 152), control1: c.pt(91, 84), control2: c.pt(97, 118))
        p.addLine(to: c.pt(0, 152))
        p.addCurve(to: c.pt(10, 58), control1: c.pt(5, 118), control2: c.pt(11, 84))
        p.closeSubpath()
        return p
    }
}

public struct NyxFullBackHairShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.fullBody) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(10, 58))
        p.addCurve(to: c.pt(51, 6), control1: c.pt(6, 14), control2: c.pt(32, 6))
        p.addCurve(to: c.pt(92, 58), control1: c.pt(70, 6), control2: c.pt(96, 14))
        p.addCurve(to: c.pt(99, 166), control1: c.pt(91, 90), control2: c.pt(98, 128))
        p.addQuadCurve(to: c.pt(3, 166), control: c.pt(51, 174))
        p.addCurve(to: c.pt(10, 58), control1: c.pt(4, 128), control2: c.pt(11, 90))
        p.closeSubpath()
        return p
    }
}

public struct NyxHoodBackShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.full) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(20, 104))
        p.addCurve(to: c.pt(51, 84), control1: c.pt(24, 88), control2: c.pt(38, 84))
        p.addCurve(to: c.pt(82, 104), control1: c.pt(64, 84), control2: c.pt(78, 88))
        p.closeSubpath()
        return p
    }
}

public struct NyxHoodieBodyShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.full) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(-2, 156))
        p.addCurve(to: c.pt(42, 97), control1: c.pt(-2, 116), control2: c.pt(26, 100))
        p.addQuadCurve(to: c.pt(60, 97), control: c.pt(51, 106))
        p.addCurve(to: c.pt(104, 156), control1: c.pt(76, 100), control2: c.pt(104, 116))
        p.closeSubpath()
        return p
    }
}

/// Oversized black hoodie tunic for full-body Her Room poses.
public struct NyxOversizedHoodieTunicShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.fullBody) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(15, 168))
        p.addCurve(to: c.pt(20, 112), control1: c.pt(15, 148), control2: c.pt(17, 126))
        p.addCurve(to: c.pt(42, 96), control1: c.pt(22, 102), control2: c.pt(32, 98))
        p.addQuadCurve(to: c.pt(60, 96), control: c.pt(51, 105))
        p.addCurve(to: c.pt(82, 112), control1: c.pt(70, 98), control2: c.pt(80, 102))
        p.addCurve(to: c.pt(87, 168), control1: c.pt(85, 126), control2: c.pt(87, 148))
        p.addQuadCurve(to: c.pt(15, 168), control: c.pt(51, 176))
        p.closeSubpath()
        return p
    }
}

public struct NyxKangarooPocketShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.fullBody) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(34, 162))
        p.addLine(to: c.pt(36, 150))
        p.addQuadCurve(to: c.pt(42, 146), control: c.pt(38, 146))
        p.addLine(to: c.pt(60, 146))
        p.addQuadCurve(to: c.pt(66, 150), control: c.pt(64, 146))
        p.addLine(to: c.pt(68, 162))
        p.addQuadCurve(to: c.pt(34, 162), control: c.pt(51, 165))
        p.closeSubpath()
        return p
    }
}

/// Fitted gothic bodice flaring into a layered A-line skirt with subtle scalloped hem.
public struct NyxGothicDressShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.fullBody) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(31, 102))
        p.addQuadCurve(to: c.pt(42, 96), control: c.pt(36, 97))
        p.addQuadCurve(to: c.pt(60, 96), control: c.pt(51, 104))
        p.addQuadCurve(to: c.pt(71, 102), control: c.pt(66, 97))
        p.addCurve(to: c.pt(66, 134), control1: c.pt(72, 114), control2: c.pt(68, 126))
        p.addCurve(to: c.pt(88, 171), control1: c.pt(74, 144), control2: c.pt(83, 158))
        p.addQuadCurve(to: c.pt(72, 175), control: c.pt(80, 177))
        p.addQuadCurve(to: c.pt(51, 176), control: c.pt(62, 179))
        p.addQuadCurve(to: c.pt(30, 175), control: c.pt(40, 179))
        p.addQuadCurve(to: c.pt(14, 171), control: c.pt(22, 177))
        p.addCurve(to: c.pt(36, 134), control1: c.pt(19, 158), control2: c.pt(28, 144))
        p.addCurve(to: c.pt(31, 102), control1: c.pt(34, 126), control2: c.pt(30, 114))
        p.closeSubpath()
        return p
    }
}

/// Relaxed boxy oversized band tee (`y: 96...156`).
public struct NyxBandShirtShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.fullBody) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(20, 155))
        p.addCurve(to: c.pt(23, 110), control1: c.pt(19, 138), control2: c.pt(20, 120))
        p.addCurve(to: c.pt(42, 96), control1: c.pt(25, 101), control2: c.pt(33, 97))
        p.addQuadCurve(to: c.pt(60, 96), control: c.pt(51, 104))
        p.addCurve(to: c.pt(79, 110), control1: c.pt(69, 97), control2: c.pt(77, 101))
        p.addCurve(to: c.pt(82, 155), control1: c.pt(82, 120), control2: c.pt(83, 138))
        p.addQuadCurve(to: c.pt(20, 155), control: c.pt(51, 160))
        p.closeSubpath()
        return p
    }
}

/// Dark pleated mini skirt under the band tee (`y: 150...175`).
public struct NyxPleatedSkirtShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.fullBody) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(25, 150))
        p.addLine(to: c.pt(77, 150))
        p.addLine(to: c.pt(85, 173))
        p.addQuadCurve(to: c.pt(17, 173), control: c.pt(51, 179))
        p.closeSubpath()
        return p
    }
}

/// Cozy buttoned pajama tunic with notch collar (`y: 96...158`).
public struct NyxPajamaTopShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.fullBody) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(22, 156))
        p.addCurve(to: c.pt(24, 111), control1: c.pt(21, 139), control2: c.pt(22, 121))
        p.addCurve(to: c.pt(42, 96), control1: c.pt(26, 102), control2: c.pt(33, 98))
        p.addLine(to: c.pt(51, 106))
        p.addLine(to: c.pt(60, 96))
        p.addCurve(to: c.pt(78, 111), control1: c.pt(69, 98), control2: c.pt(76, 102))
        p.addCurve(to: c.pt(80, 156), control1: c.pt(80, 121), control2: c.pt(81, 139))
        p.addQuadCurve(to: c.pt(22, 156), control: c.pt(51, 162))
        p.closeSubpath()
        return p
    }
}

public struct NyxHoodieCollarTrimShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.full) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(42, 97))
        p.addQuadCurve(to: c.pt(60, 97), control: c.pt(51, 106))
        return p
    }
}

public struct NyxSideHairShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.full) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(13, 60))
        p.addCurve(to: c.pt(6, 150), control1: c.pt(10, 84), control2: c.pt(8, 112))
        p.addLine(to: c.pt(18, 150))
        p.addCurve(to: c.pt(22, 76), control1: c.pt(16, 120), control2: c.pt(18, 92))
        p.closeSubpath()

        p.move(to: c.pt(89, 60))
        p.addCurve(to: c.pt(96, 150), control1: c.pt(92, 84), control2: c.pt(94, 112))
        p.addLine(to: c.pt(84, 150))
        p.addCurve(to: c.pt(80, 76), control1: c.pt(86, 120), control2: c.pt(84, 92))
        p.closeSubpath()
        return p
    }
}

public struct NyxBangsShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.full) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(17, 56))
        p.addCurve(to: c.pt(51, 18), control1: c.pt(16, 26), control2: c.pt(36, 18))
        p.addCurve(to: c.pt(85, 56), control1: c.pt(66, 18), control2: c.pt(86, 26))
        p.addCurve(to: c.pt(67, 34), control1: c.pt(76, 50), control2: c.pt(70, 42))
        p.addCurve(to: c.pt(33, 48), control1: c.pt(61, 43), control2: c.pt(47, 48))
        p.addCurve(to: c.pt(17, 56), control1: c.pt(27, 49), control2: c.pt(21, 52))
        p.closeSubpath()
        return p
    }
}

// MARK: - Eye Shapes (half-asleep almond from nyx.svg)

public struct NyxIrisShape: Shape {
    public let viewport: CGRect
    public let openness: CGFloat

    public init(viewport: CGRect = NyxViewport.full, openness: CGFloat = 1.0) {
        self.viewport = viewport
        self.openness = openness
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        let depth: CGFloat = 9.0 * openness
        var p = Path()

        p.move(to: c.pt(32, 58))
        p.addLine(to: c.pt(46.5, 58))
        p.addQuadCurve(to: c.pt(39.3, 58 + depth), control: c.pt(45.5, 58 + depth))
        p.addQuadCurve(to: c.pt(32, 58), control: c.pt(33.1, 58 + depth))
        p.closeSubpath()

        p.move(to: c.pt(55.5, 58))
        p.addLine(to: c.pt(70, 58))
        p.addQuadCurve(to: c.pt(62.8, 58 + depth), control: c.pt(69, 58 + depth))
        p.addQuadCurve(to: c.pt(55.5, 58), control: c.pt(56.6, 58 + depth))
        p.closeSubpath()
        return p
    }
}

public struct NyxPupilShape: Shape {
    public let viewport: CGRect
    public let openness: CGFloat

    public init(viewport: CGRect = NyxViewport.full, openness: CGFloat = 1.0) {
        self.viewport = viewport
        self.openness = openness
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        let depth: CGFloat = 6.0 * openness
        var p = Path()

        p.move(to: c.pt(36, 58))
        p.addLine(to: c.pt(43, 58))
        p.addQuadCurve(to: c.pt(39.5, 58 + depth), control: c.pt(43, 58 + depth))
        p.addQuadCurve(to: c.pt(36, 58), control: c.pt(36, 58 + depth))
        p.closeSubpath()

        p.move(to: c.pt(59.5, 58))
        p.addLine(to: c.pt(66.5, 58))
        p.addQuadCurve(to: c.pt(63, 58 + depth), control: c.pt(66.5, 58 + depth))
        p.addQuadCurve(to: c.pt(59.5, 58), control: c.pt(59.5, 58 + depth))
        p.closeSubpath()
        return p
    }
}

public struct NyxEyelinerShape: Shape {
    public let viewport: CGRect
    public let tiltY: CGFloat

    public init(viewport: CGRect = NyxViewport.full, tiltY: CGFloat = 0) {
        self.viewport = viewport
        self.tiltY = tiltY
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(27.5, 54.5 + tiltY * 0.4))
        p.addLine(to: c.pt(32, 57.8 - tiltY * 0.2))
        p.addLine(to: c.pt(47, 57.8 + tiltY))

        p.move(to: c.pt(74.5, 54.5 + tiltY * 0.4))
        p.addLine(to: c.pt(70, 57.8 - tiltY * 0.2))
        p.addLine(to: c.pt(55, 57.8 + tiltY))
        return p
    }
}

// MARK: - Geometric Crescent Moon (sharp at any size including 22pt)

public struct NyxCrescentMoonShape: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        let size = min(rect.width, rect.height)
        let r = size * 0.5
        let outer = Path(ellipseIn: CGRect(
            x: rect.midX - r,
            y: rect.midY - r,
            width: r * 2,
            height: r * 2
        ))
        let cutR = r * 0.84
        let cut = Path(ellipseIn: CGRect(
            x: rect.midX - cutR + r * 0.44,
            y: rect.midY - cutR - r * 0.22,
            width: cutR * 2,
            height: cutR * 2
        ))
        return outer.subtracting(cut)
    }
}

// MARK: - Accessory Shapes

public struct NyxHeadphonesBandShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.full) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(16, 56))
        p.addCurve(to: c.pt(51, 10), control1: c.pt(14, 20), control2: c.pt(32, 10))
        p.addCurve(to: c.pt(86, 56), control1: c.pt(70, 10), control2: c.pt(88, 20))
        return p
    }
}

public struct NyxHardHatDomeShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.full) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(19, 36))
        p.addCurve(to: c.pt(51, 10), control1: c.pt(19, 17), control2: c.pt(34, 10))
        p.addCurve(to: c.pt(83, 36), control1: c.pt(68, 10), control2: c.pt(83, 17))
        p.closeSubpath()
        return p
    }
}

public struct NyxHardHatBrimShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.full) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        return Path(roundedRect: c.box(x: 13, y: 33.5, w: 76, h: 7.5), cornerRadius: c.len(4))
    }
}
