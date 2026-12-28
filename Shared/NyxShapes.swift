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
    /// Full character (hair, face, choker, oversized hoodie, chest moon).
    public static let full = CGRect(x: -4, y: 2, width: 110, height: 156)
    /// Expanded Dynamic Island & Lock Screen bust (head, choker, upper shoulders).
    public static let medium = CGRect(x: 4, y: 2, width: 94, height: 114)
    /// Compact & Minimal Dynamic Island (~24pt head-only crop).
    public static let compact = CGRect(x: 11, y: 7, width: 80, height: 86)

    public static func forDetail(_ detail: NyxDetailLevel) -> CGRect {
        switch detail {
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
        // M10 58 C6 14 32 6 51 6 C70 6 96 14 92 58 C91 84 97 118 102 152 H0 C5 118 11 84 10 58 Z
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

public struct NyxHoodBackShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.full) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        // M20 104 C24 88 38 84 51 84 C64 84 78 88 82 104 Z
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
        // M-2 156 C-2 116 26 100 42 97 Q51 106 60 97 C76 100 104 116 104 156 Z
        p.move(to: c.pt(-2, 156))
        p.addCurve(to: c.pt(42, 97), control1: c.pt(-2, 116), control2: c.pt(26, 100))
        p.addQuadCurve(to: c.pt(60, 97), control: c.pt(51, 106))
        p.addCurve(to: c.pt(104, 156), control1: c.pt(76, 100), control2: c.pt(104, 116))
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
        // Left strand: M13 60 C10 84 8 112 6 150 H18 C16 120 18 92 22 76 Z
        p.move(to: c.pt(13, 60))
        p.addCurve(to: c.pt(6, 150), control1: c.pt(10, 84), control2: c.pt(8, 112))
        p.addLine(to: c.pt(18, 150))
        p.addCurve(to: c.pt(22, 76), control1: c.pt(16, 120), control2: c.pt(18, 92))
        p.closeSubpath()

        // Right strand: M89 60 C92 84 94 112 96 150 H84 C86 120 84 92 80 76 Z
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
        // M17 56 C16 26 36 18 51 18 C66 18 86 26 85 56 C76 50 70 42 67 34 C61 43 47 48 33 48 C27 49 21 52 17 56 Z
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

        // Left iris
        p.move(to: c.pt(32, 58))
        p.addLine(to: c.pt(46.5, 58))
        p.addQuadCurve(to: c.pt(39.3, 58 + depth), control: c.pt(45.5, 58 + depth))
        p.addQuadCurve(to: c.pt(32, 58), control: c.pt(33.1, 58 + depth))
        p.closeSubpath()

        // Right iris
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

        // Left pupil
        p.move(to: c.pt(36, 58))
        p.addLine(to: c.pt(43, 58))
        p.addQuadCurve(to: c.pt(39.5, 58 + depth), control: c.pt(43, 58 + depth))
        p.addQuadCurve(to: c.pt(36, 58), control: c.pt(36, 58 + depth))
        p.closeSubpath()

        // Right pupil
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
        // Winged eyeliner from nyx.svg: M27.5 54.5 L32 57.8 H47
        p.move(to: c.pt(27.5, 54.5 + tiltY * 0.4))
        p.addLine(to: c.pt(32, 57.8 - tiltY * 0.2))
        p.addLine(to: c.pt(47, 57.8 + tiltY))

        // Right wing: M74.5 54.5 L70 57.8 H55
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
