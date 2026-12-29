import SwiftUI

/// Maps logical anime character coordinates into any SwiftUI view `CGRect`.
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
    /// Slim ~5.5-head anime full-body viewport for Her Room poses.
    public static let fullBody = CGRect(x: -14, y: 0, width: 130, height: 268)
    /// Full portrait (hair, face, choker, upper hoodie/outfit, chest motif).
    public static let full = CGRect(x: -4, y: 2, width: 110, height: 156)
    /// Expanded Dynamic Island & Lock Screen bust (head, choker, shoulders, headgear).
    public static let medium = CGRect(x: 4, y: 0, width: 94, height: 116)
    /// Compact & Minimal Dynamic Island (~34pt tight head-only crop).
    public static let compact = CGRect(x: 13, y: 11, width: 76, height: 76)

    public static func forDetail(_ detail: NyxDetailLevel) -> CGRect {
        switch detail {
        case .fullBody: fullBody
        case .full: full
        case .medium: medium
        case .compact: compact
        }
    }
}

// MARK: - Anime Head & Layered Hair Shapes

/// Soft anime oval forehead tapering gracefully into delicate cheeks and chin.
public struct NyxAnimeFaceShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.full) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(23, 52))
        p.addCurve(to: c.pt(51, 26), control1: c.pt(23, 33), control2: c.pt(35, 26))
        p.addCurve(to: c.pt(79, 52), control1: c.pt(67, 26), control2: c.pt(79, 33))
        p.addCurve(to: c.pt(72, 74), control1: c.pt(79, 62), control2: c.pt(76, 69))
        p.addQuadCurve(to: c.pt(51, 84.5), control: c.pt(62, 82.5))
        p.addQuadCurve(to: c.pt(30, 74), control: c.pt(40, 82.5))
        p.addCurve(to: c.pt(23, 52), control1: c.pt(26, 69), control2: c.pt(23, 62))
        p.closeSubpath()
        return p
    }
}

/// Flowing layered back hair for bust/portrait views with wispy tapered tips.
public struct NyxBackHairShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.full) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(14, 54))
        p.addCurve(to: c.pt(51, 10), control1: c.pt(10, 18), control2: c.pt(32, 10))
        p.addCurve(to: c.pt(88, 54), control1: c.pt(70, 10), control2: c.pt(92, 18))
        p.addCurve(to: c.pt(97, 134), control1: c.pt(89, 82), control2: c.pt(95, 108))
        p.addQuadCurve(to: c.pt(85, 149), control: c.pt(94, 145))
        p.addQuadCurve(to: c.pt(51, 152), control: c.pt(68, 154))
        p.addQuadCurve(to: c.pt(17, 149), control: c.pt(34, 154))
        p.addQuadCurve(to: c.pt(5, 134), control: c.pt(8, 145))
        p.addCurve(to: c.pt(14, 54), control1: c.pt(7, 108), control2: c.pt(13, 82))
        p.closeSubpath()
        return p
    }
}

/// Long flowing anime back hair reaching waist level with layered curved wispy ends.
public struct NyxFullBackHairShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.fullBody) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(14, 54))
        p.addCurve(to: c.pt(51, 9), control1: c.pt(10, 18), control2: c.pt(32, 9))
        p.addCurve(to: c.pt(88, 54), control1: c.pt(70, 9), control2: c.pt(92, 18))
        p.addCurve(to: c.pt(95, 144), control1: c.pt(89, 86), control2: c.pt(95, 114))
        p.addQuadCurve(to: c.pt(86, 178), control: c.pt(96, 166))
        p.addQuadCurve(to: c.pt(74, 170), control: c.pt(80, 182))
        p.addQuadCurve(to: c.pt(51, 180), control: c.pt(62, 182))
        p.addQuadCurve(to: c.pt(28, 170), control: c.pt(40, 182))
        p.addQuadCurve(to: c.pt(16, 178), control: c.pt(22, 182))
        p.addQuadCurve(to: c.pt(7, 144), control: c.pt(6, 166))
        p.addCurve(to: c.pt(14, 54), control1: c.pt(7, 114), control2: c.pt(13, 86))
        p.closeSubpath()
        return p
    }
}

/// Slender layered cheek-framing hair locks tapering cleanly over shoulders.
public struct NyxSideHairShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.full) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()

        // Left framing lock
        p.move(to: c.pt(17, 50))
        p.addCurve(to: c.pt(16, 118), control1: c.pt(13, 72), control2: c.pt(13, 98))
        p.addQuadCurve(to: c.pt(22, 140), control: c.pt(17, 132))
        p.addCurve(to: c.pt(26, 108), control1: c.pt(24, 130), control2: c.pt(26, 118))
        p.addCurve(to: c.pt(25, 62), control1: c.pt(26, 90), control2: c.pt(25, 76))
        p.addQuadCurve(to: c.pt(31, 48), control: c.pt(27, 55))
        p.closeSubpath()

        // Right framing lock
        p.move(to: c.pt(85, 50))
        p.addCurve(to: c.pt(86, 118), control1: c.pt(89, 72), control2: c.pt(89, 98))
        p.addQuadCurve(to: c.pt(80, 140), control: c.pt(85, 132))
        p.addCurve(to: c.pt(76, 108), control1: c.pt(78, 130), control2: c.pt(76, 118))
        p.addCurve(to: c.pt(77, 62), control1: c.pt(76, 90), control2: c.pt(77, 76))
        p.addQuadCurve(to: c.pt(71, 48), control: c.pt(75, 55))
        p.closeSubpath()

        return p
    }
}

/// Multi-tuft wispy anime bangs parting slightly off-center above the eyes.
public struct NyxBangsShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.full) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(16, 56))
        p.addCurve(to: c.pt(51, 14), control1: c.pt(15, 24), control2: c.pt(34, 14))
        p.addCurve(to: c.pt(86, 56), control1: c.pt(68, 14), control2: c.pt(87, 24))
        // Right temple sweep
        p.addQuadCurve(to: c.pt(73, 45), control: c.pt(80, 52))
        // Right wispy tuft
        p.addQuadCurve(to: c.pt(64, 34), control: c.pt(69, 41))
        p.addQuadCurve(to: c.pt(60, 48), control: c.pt(62, 42))
        // Center-right delicate tuft
        p.addQuadCurve(to: c.pt(53, 35), control: c.pt(56, 44))
        p.addQuadCurve(to: c.pt(48, 49), control: c.pt(51, 42))
        // Center-left parted tuft
        p.addQuadCurve(to: c.pt(42, 34), control: c.pt(44, 43))
        p.addQuadCurve(to: c.pt(32, 48), control: c.pt(38, 43))
        // Left temple sweep
        p.addQuadCurve(to: c.pt(28, 39), control: c.pt(30, 45))
        p.addQuadCurve(to: c.pt(16, 56), control: c.pt(23, 50))
        p.closeSubpath()
        return p
    }
}

// MARK: - Body & Outfit Shapes

public struct NyxHoodBackShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.full) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(22, 108))
        p.addCurve(to: c.pt(51, 86), control1: c.pt(26, 90), control2: c.pt(39, 86))
        p.addCurve(to: c.pt(80, 108), control1: c.pt(63, 86), control2: c.pt(76, 90))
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
        p.move(to: c.pt(2, 158))
        p.addCurve(to: c.pt(42, 98), control1: c.pt(4, 118), control2: c.pt(28, 101))
        p.addQuadCurve(to: c.pt(60, 98), control: c.pt(51, 106))
        p.addCurve(to: c.pt(100, 158), control1: c.pt(74, 101), control2: c.pt(98, 118))
        p.closeSubpath()
        return p
    }
}

/// Relaxed oversized hoodie tunic for slim anime proportions (`y: 96...180`).
public struct NyxOversizedHoodieTunicShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.fullBody) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(22, 174))
        p.addCurve(to: c.pt(24, 114), control1: c.pt(20, 152), control2: c.pt(21, 128))
        p.addCurve(to: c.pt(42, 97), control1: c.pt(26, 103), control2: c.pt(33, 99))
        p.addQuadCurve(to: c.pt(60, 97), control: c.pt(51, 105))
        p.addCurve(to: c.pt(78, 114), control1: c.pt(69, 99), control2: c.pt(76, 103))
        p.addCurve(to: c.pt(80, 174), control1: c.pt(81, 128), control2: c.pt(82, 152))
        p.addQuadCurve(to: c.pt(22, 174), control: c.pt(51, 181))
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
        p.move(to: c.pt(34, 168))
        p.addLine(to: c.pt(37, 151))
        p.addQuadCurve(to: c.pt(42, 147), control: c.pt(39, 147))
        p.addLine(to: c.pt(60, 147))
        p.addQuadCurve(to: c.pt(65, 151), control: c.pt(63, 147))
        p.addLine(to: c.pt(68, 168))
        p.addQuadCurve(to: c.pt(34, 168), control: c.pt(51, 171))
        p.closeSubpath()
        return p
    }
}

/// Fitted gothic bodice flaring into a layered A-line skirt (`y: 97...182`).
public struct NyxGothicDressShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.fullBody) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(32, 102))
        p.addQuadCurve(to: c.pt(42, 97), control: c.pt(37, 98))
        p.addQuadCurve(to: c.pt(60, 97), control: c.pt(51, 105))
        p.addQuadCurve(to: c.pt(70, 102), control: c.pt(65, 98))
        p.addCurve(to: c.pt(64, 134), control1: c.pt(70, 114), control2: c.pt(66, 125))
        p.addCurve(to: c.pt(86, 179), control1: c.pt(72, 146), control2: c.pt(82, 162))
        p.addQuadCurve(to: c.pt(69, 183), control: c.pt(78, 185))
        p.addQuadCurve(to: c.pt(51, 184), control: c.pt(60, 187))
        p.addQuadCurve(to: c.pt(33, 183), control: c.pt(42, 187))
        p.addQuadCurve(to: c.pt(16, 179), control: c.pt(24, 185))
        p.addCurve(to: c.pt(38, 134), control1: c.pt(20, 162), control2: c.pt(30, 146))
        p.addCurve(to: c.pt(32, 102), control1: c.pt(36, 125), control2: c.pt(32, 114))
        p.closeSubpath()
        return p
    }
}

/// Relaxed boxy oversized band tee (`y: 97...158`).
public struct NyxBandShirtShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.fullBody) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(23, 158))
        p.addCurve(to: c.pt(25, 112), control1: c.pt(22, 140), control2: c.pt(23, 122))
        p.addCurve(to: c.pt(42, 97), control1: c.pt(27, 102), control2: c.pt(34, 98))
        p.addQuadCurve(to: c.pt(60, 97), control: c.pt(51, 105))
        p.addCurve(to: c.pt(77, 112), control1: c.pt(68, 98), control2: c.pt(75, 102))
        p.addCurve(to: c.pt(79, 158), control1: c.pt(79, 122), control2: c.pt(80, 140))
        p.addQuadCurve(to: c.pt(23, 158), control: c.pt(51, 163))
        p.closeSubpath()
        return p
    }
}

/// Dark pleated mini skirt under the band tee (`y: 152...182`).
public struct NyxPleatedSkirtShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.fullBody) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(27, 152))
        p.addLine(to: c.pt(75, 152))
        p.addLine(to: c.pt(84, 180))
        p.addQuadCurve(to: c.pt(18, 180), control: c.pt(51, 186))
        p.closeSubpath()
        return p
    }
}

/// Cozy buttoned pajama tunic with notch collar (`y: 97...166`).
public struct NyxPajamaTopShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.fullBody) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(24, 165))
        p.addCurve(to: c.pt(26, 113), control1: c.pt(23, 145), control2: c.pt(24, 124))
        p.addCurve(to: c.pt(42, 97), control1: c.pt(28, 103), control2: c.pt(34, 99))
        p.addLine(to: c.pt(51, 107))
        p.addLine(to: c.pt(60, 97))
        p.addCurve(to: c.pt(76, 113), control1: c.pt(68, 99), control2: c.pt(74, 103))
        p.addCurve(to: c.pt(78, 165), control1: c.pt(78, 124), control2: c.pt(79, 145))
        p.addQuadCurve(to: c.pt(24, 165), control: c.pt(51, 171))
        p.closeSubpath()
        return p
    }
}

/// Bat-scalloped capelet for the Halloween witch outfit.
public struct NyxWitchCapeShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.fullBody) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(40, 98))
        p.addLine(to: c.pt(62, 98))
        p.addCurve(to: c.pt(86, 134), control1: c.pt(74, 104), control2: c.pt(82, 118))
        p.addQuadCurve(to: c.pt(71, 130), control: c.pt(79, 139))
        p.addQuadCurve(to: c.pt(51, 136), control: c.pt(61, 124))
        p.addQuadCurve(to: c.pt(31, 130), control: c.pt(41, 124))
        p.addQuadCurve(to: c.pt(16, 134), control: c.pt(23, 139))
        p.addCurve(to: c.pt(40, 98), control1: c.pt(20, 118), control2: c.pt(28, 104))
        p.closeSubpath()
        return p
    }
}

/// Pointed gothic witch hat crown for Halloween.
public struct NyxWitchHatShape: Shape {
    public let viewport: CGRect

    public init(viewport: CGRect = NyxViewport.fullBody) {
        self.viewport = viewport
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        var p = Path()
        p.move(to: c.pt(24, 30))
        p.addQuadCurve(to: c.pt(54, 4), control: c.pt(36, 14))
        p.addQuadCurve(to: c.pt(76, 13), control: c.pt(65, 2))
        p.addQuadCurve(to: c.pt(66, 12), control: c.pt(71, 10))
        p.addQuadCurve(to: c.pt(78, 30), control: c.pt(70, 20))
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
        p.move(to: c.pt(42, 98))
        p.addQuadCurve(to: c.pt(60, 98), control: c.pt(51, 106))
        return p
    }
}

// MARK: - Detailed Layered Anime Eyes

public struct NyxIrisShape: Shape {
    public let viewport: CGRect
    public let openness: CGFloat

    public init(viewport: CGRect = NyxViewport.full, openness: CGFloat = 1.0) {
        self.viewport = viewport
        self.openness = openness
    }

    public func path(in rect: CGRect) -> Path {
        let c = NyxCoord(rect: rect, viewport: viewport)
        let depth: CGFloat = 9.4 * openness
        var p = Path()

        p.move(to: c.pt(31.8, 55.6))
        p.addQuadCurve(to: c.pt(45.6, 55.6), control: c.pt(38.7, 54.4))
        p.addQuadCurve(to: c.pt(38.7, 55.6 + depth), control: c.pt(45.2, 55.6 + depth))
        p.addQuadCurve(to: c.pt(31.8, 55.6), control: c.pt(32.2, 55.6 + depth))
        p.closeSubpath()

        p.move(to: c.pt(56.4, 55.6))
        p.addQuadCurve(to: c.pt(70.2, 55.6), control: c.pt(63.3, 54.4))
        p.addQuadCurve(to: c.pt(63.3, 55.6 + depth), control: c.pt(69.8, 55.6 + depth))
        p.addQuadCurve(to: c.pt(56.4, 55.6), control: c.pt(56.8, 55.6 + depth))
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
        let ry: CGFloat = 3.2 * openness
        var p = Path()
        p.addEllipse(in: c.ellipse(cx: 38.7, cy: 55.6 + ry * 1.15, rx: 3.1, ry: ry))
        p.addEllipse(in: c.ellipse(cx: 63.3, cy: 55.6 + ry * 1.15, rx: 3.1, ry: ry))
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
        // Left eye winged upper lash
        p.move(to: c.pt(26.6, 53.0 + tiltY * 0.4))
        p.addQuadCurve(to: c.pt(31.2, 55.8 - tiltY * 0.2), control: c.pt(28.8, 55.0))
        p.addQuadCurve(to: c.pt(46.2, 56.2 + tiltY), control: c.pt(38.8, 53.8 + tiltY * 0.3))

        // Right eye winged upper lash
        p.move(to: c.pt(75.4, 53.0 + tiltY * 0.4))
        p.addQuadCurve(to: c.pt(70.8, 55.8 - tiltY * 0.2), control: c.pt(73.2, 55.0))
        p.addQuadCurve(to: c.pt(55.8, 56.2 + tiltY), control: c.pt(63.2, 53.8 + tiltY * 0.3))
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
        p.move(to: c.pt(19, 56))
        p.addCurve(to: c.pt(51, 11), control1: c.pt(17, 20), control2: c.pt(33, 11))
        p.addCurve(to: c.pt(83, 56), control1: c.pt(69, 11), control2: c.pt(85, 20))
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
        p.move(to: c.pt(19, 34))
        p.addCurve(to: c.pt(51, 9), control1: c.pt(19, 16), control2: c.pt(34, 9))
        p.addCurve(to: c.pt(83, 34), control1: c.pt(68, 9), control2: c.pt(83, 16))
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
        return Path(roundedRect: c.box(x: 13, y: 31.5, w: 76, h: 7.2), cornerRadius: c.len(3.8))
    }
}
