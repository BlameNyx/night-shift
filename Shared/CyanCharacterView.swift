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

/// Detailed anime-proportioned SwiftUI character view for Cyan (a friend's Nyx, all in cyan).
/// Matches the upgraded Cyan concept sheet and shares Nyx's anime coordinate system.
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

    private let viewport = NyxViewport.fullBody
    private let inkColor = Color(red: 0.028, green: 0.086, blue: 0.125)
    private let hairBase = Color(red: 0.031, green: 0.125, blue: 0.188)       // #082030
    private let hairHighlight = Color(red: 0.071, green: 0.259, blue: 0.345)
    private let hairSheen = Color(red: 0.176, green: 0.910, blue: 1.000)      // #2de8ff
    private let skinBase = Color(red: 0.992, green: 0.914, blue: 0.882)
    private let skinShadow = Color(red: 0.906, green: 0.745, blue: 0.690)
    private let irisDeep = Color(red: 0.059, green: 0.560, blue: 0.720)
    private let irisCyan = Color(red: 0.149, green: 0.910, blue: 1.000)       // #26e8ff
    private let irisIce = Color(red: 0.659, green: 1.000, blue: 1.000)        // #a8ffff
    private let hoodieTop = Color(red: 0.078, green: 0.290, blue: 0.384)
    private let hoodieBody = Color(red: 0.055, green: 0.208, blue: 0.290)     // #0e354a
    private let hoodieDark = Color(red: 0.035, green: 0.133, blue: 0.196)
    private let glowCyan = Color(red: 0.420, green: 0.957, blue: 1.000)
    private let iceCyan = Color(red: 0.720, green: 0.992, blue: 1.000)
    private let sockDark = Color(red: 0.043, green: 0.122, blue: 0.173)
    private let sockStripe = Color(red: 0.196, green: 0.875, blue: 0.969)
    private let bootBlack = Color(red: 0.039, green: 0.094, blue: 0.133)
    private let bootSole = Color(red: 0.106, green: 0.259, blue: 0.333)
    private let blushPink = Color(red: 0.953, green: 0.640, blue: 0.706)
    private let lipWine = Color(red: 0.470, green: 0.185, blue: 0.295)

    public var body: some View {
        GeometryReader { geo in
            let rect = CGRect(origin: .zero, size: geo.size)
            let c = NyxCoord(rect: rect, viewport: viewport)
            let inkW = max(0.75, c.len(1.85))
            let bodyDrop: CGFloat = (pose == .sitting) ? c.len(18) : 0

            ZStack {
                groundShadowLayer(c)
                if pose == .sitting {
                    cushionLayer(c, inkW: inkW)
                }

                ZStack {
                    // Long midnight-cyan hair with electric cyan sheen
                    let backHair = NyxFullBackHairShape(viewport: viewport)
                    backHair.fill(LinearGradient(colors: [hairHighlight, hairBase, Color(red: 0.02, green: 0.08, blue: 0.12)], startPoint: .top, endPoint: .bottom))
                    Path { p in
                        p.move(to: c.pt(22, 66)); p.addQuadCurve(to: c.pt(18, 168), control: c.pt(16, 116))
                        p.move(to: c.pt(80, 66)); p.addQuadCurve(to: c.pt(84, 168), control: c.pt(86, 116))
                    }
                    .stroke(hairSheen.opacity(0.45), style: StrokeStyle(lineWidth: c.len(1.6), lineCap: .round))
                    .clipShape(backHair)
                    backHair.stroke(inkColor, lineWidth: inkW)

                    legsAndBootsLayer(c, inkW: inkW)
                    hoodieLayer(c, inkW: inkW)

                    // Side hair & face
                    let sideHair = NyxSideHairShape(viewport: viewport)
                    sideHair.fill(LinearGradient(colors: [hairHighlight, hairBase], startPoint: .top, endPoint: .bottom))
                    sideHair.stroke(inkColor, lineWidth: inkW * 0.88)

                    let face = NyxAnimeFaceShape(viewport: viewport)
                    face.fill(LinearGradient(colors: [skinBase, skinBase, skinShadow.opacity(0.45)], startPoint: .top, endPoint: .bottom))
                    Path(ellipseIn: c.ellipse(cx: 51, cy: 40, rx: 25, ry: 8.5))
                        .fill(skinShadow.opacity(0.36))
                        .clipShape(face)
                    face.stroke(inkColor, lineWidth: inkW)

                    // Bangs with cyan highlight ribbon
                    let bangs = NyxBangsShape(viewport: viewport)
                    bangs.fill(LinearGradient(colors: [hairHighlight, hairBase], startPoint: .top, endPoint: .bottom))
                    Path { p in
                        p.move(to: c.pt(26, 30)); p.addQuadCurve(to: c.pt(46, 26), control: c.pt(36, 23.5))
                        p.move(to: c.pt(55, 26)); p.addQuadCurve(to: c.pt(69, 29), control: c.pt(62, 23.5))
                    }
                    .stroke(hairSheen.opacity(0.75), style: StrokeStyle(lineWidth: c.len(2.6), lineCap: .round))
                    .clipShape(bangs)
                    bangs.stroke(inkColor, lineWidth: inkW * 0.92)

                    eyesAndFeaturesLayer(c, inkW: inkW)
                    chokerAndClipLayer(c, inkW: inkW)
                    sleevesLayer(c, inkW: inkW)

                    if showGift {
                        cyanGiftBox(c, inkW: inkW)
                            .position(pose == .sitting ? c.pt(88, 214) : c.pt(84, 152))
                            .rotationEffect(.degrees(pose == .sitting ? 4 : -6))
                    }
                }
                .offset(y: bodyDrop)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
        .aspectRatio(viewport.width / viewport.height, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(showGift ? "Cyan, visiting with a wrapped gift for the shelf" : "Cyan, visiting Nyx in her room")
    }

    private func groundShadowLayer(_ c: NyxCoord) -> some View {
        let w: CGFloat = (pose == .sitting) ? 94 : 68
        let y: CGFloat = (pose == .sitting) ? 242 : 258
        return Path(ellipseIn: c.ellipse(cx: 51, cy: y, rx: w * 0.5, ry: 7.5))
            .fill(RadialGradient(colors: [Color.black.opacity(0.38), .clear], center: .center, startRadius: 2, endRadius: c.len(w * 0.5)))
    }

    private func cushionLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let outer = Path(ellipseIn: c.ellipse(cx: 51, cy: 224, rx: 42, ry: 17))
        let top = Path(ellipseIn: c.ellipse(cx: 51, cy: 220, rx: 35, ry: 12))
        return ZStack {
            outer.fill(LinearGradient(colors: [Color(red: 0.11, green: 0.34, blue: 0.44), Color(red: 0.06, green: 0.19, blue: 0.27)], startPoint: .top, endPoint: .bottom))
            top.fill(Color(red: 0.16, green: 0.44, blue: 0.55).opacity(0.55))
            outer.stroke(inkColor, lineWidth: inkW * 0.9)
        }
    }

    private func legsAndBootsLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        Group {
            if pose == .sitting {
                ZStack {
                    Path(roundedRect: c.box(x: 22, y: 186, w: 32, h: 15), cornerRadius: c.len(7))
                        .fill(sockDark).overlay(Path(roundedRect: c.box(x: 22, y: 186, w: 32, h: 15), cornerRadius: c.len(7)).stroke(inkColor, lineWidth: inkW))
                    Path(roundedRect: c.box(x: 48, y: 186, w: 32, h: 15), cornerRadius: c.len(7))
                        .fill(sockDark).overlay(Path(roundedRect: c.box(x: 48, y: 186, w: 32, h: 15), cornerRadius: c.len(7)).stroke(inkColor, lineWidth: inkW))
                    cyanBoot(c, x: 18, y: 188, w: 23, h: 20, inkW: inkW)
                    cyanBoot(c, x: 61, y: 188, w: 23, h: 20, inkW: inkW)
                }
            } else {
                ZStack {
                    cyanLeg(c, centerX: 40, topY: 170, bottomY: 236, bootX: 28.5, inkW: inkW)
                    cyanLeg(c, centerX: 62, topY: 170, bottomY: 236, bootX: 53.5, inkW: inkW)
                }
            }
        }
    }

    private func cyanLeg(_ c: NyxCoord, centerX: CGFloat, topY: CGFloat, bottomY: CGFloat, bootX: CGFloat, inkW: CGFloat) -> some View {
        let thighBox = c.box(x: centerX - 6.3, y: topY, w: 12.6, h: 24)
        let sockBox = c.box(x: centerX - 6.0, y: topY + 20, w: 12.0, h: max(24, bottomY - (topY + 20)))
        return ZStack {
            Path(roundedRect: thighBox, cornerRadius: c.len(4.5))
                .fill(LinearGradient(colors: [skinShadow, skinBase], startPoint: .top, endPoint: .bottom))
                .overlay(Path(roundedRect: thighBox, cornerRadius: c.len(4.5)).stroke(inkColor, lineWidth: inkW * 0.9))
            Path(roundedRect: sockBox, cornerRadius: c.len(4.2)).fill(sockDark)
            ZStack {
                ForEach(0..<6, id: \.self) { idx in
                    let sy = topY + 25 + CGFloat(idx) * 8.0
                    if sy + 3.2 < bottomY - 2 {
                        Path(c.box(x: centerX - 6.5, y: sy, w: 13.0, h: 3.6)).fill(sockStripe)
                    }
                }
            }
            .clipShape(Path(roundedRect: sockBox, cornerRadius: c.len(4.2)))
            Path(roundedRect: sockBox, cornerRadius: c.len(4.2)).stroke(inkColor, lineWidth: inkW)
            cyanBoot(c, x: bootX, y: bottomY - 12, w: 20.5, h: 29, inkW: inkW)
        }
    }

    private func cyanBoot(_ c: NyxCoord, x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, inkW: CGFloat) -> some View {
        let shaft = c.box(x: x + 2.8, y: y, w: w - 5.6, h: max(10, h - 10))
        let upper = c.box(x: x, y: y + h - 14.5, w: w, h: 10.5)
        let sole = c.box(x: x - 0.5, y: y + h - 5.2, w: w + 1, h: 5.5)
        return ZStack {
            Path(roundedRect: shaft, cornerRadius: c.len(3.0)).fill(bootBlack)
                .overlay(Path(roundedRect: shaft, cornerRadius: c.len(3.0)).stroke(inkColor, lineWidth: inkW * 0.9))
            Path(roundedRect: upper, cornerRadius: c.len(5.2)).fill(bootBlack)
                .overlay(Path(roundedRect: upper, cornerRadius: c.len(5.2)).stroke(inkColor, lineWidth: inkW))
            Path { p in
                let mid = x + w * 0.5
                for offset in [3.5, 7.5, 11.5] {
                    if offset < h - 9 {
                        p.move(to: c.pt(mid - 3.0, y + offset)); p.addLine(to: c.pt(mid + 3.0, y + offset + 2.0))
                        p.move(to: c.pt(mid + 3.0, y + offset)); p.addLine(to: c.pt(mid - 3.0, y + offset + 2.0))
                    }
                }
            }
            .stroke(glowCyan.opacity(0.85), style: StrokeStyle(lineWidth: max(0.7, c.len(1.0)), lineCap: .round))
            Path(roundedRect: sole, cornerRadius: c.len(2.4)).fill(bootSole)
                .overlay(Path(roundedRect: sole, cornerRadius: c.len(2.4)).stroke(inkColor, lineWidth: inkW * 0.9))
        }
    }

    private func hoodieLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        ZStack {
            NyxHoodBackShape(viewport: viewport).fill(hoodieTop)
                .overlay(NyxHoodBackShape(viewport: viewport).stroke(inkColor, lineWidth: inkW))
            Path(c.box(x: 44, y: 80, w: 14, h: 20))
                .fill(LinearGradient(colors: [skinShadow, skinBase], startPoint: .top, endPoint: .bottom))
            NyxOversizedHoodieTunicShape(viewport: viewport)
                .fill(LinearGradient(colors: [hoodieTop, hoodieBody, hoodieDark], startPoint: .top, endPoint: .bottom))
            Path { p in
                p.move(to: c.pt(31, 120)); p.addQuadCurve(to: c.pt(28, 165), control: c.pt(27, 144))
                p.move(to: c.pt(71, 120)); p.addQuadCurve(to: c.pt(74, 165), control: c.pt(75, 144))
            }
            .stroke(Color.black.opacity(0.24), style: StrokeStyle(lineWidth: c.len(2.4), lineCap: .round))
            Path { p in
                p.move(to: c.pt(23, 171)); p.addQuadCurve(to: c.pt(79, 171), control: c.pt(51, 178))
            }
            .stroke(glowCyan.opacity(0.32), style: StrokeStyle(lineWidth: c.len(4.8), lineCap: .round))
            NyxOversizedHoodieTunicShape(viewport: viewport).stroke(inkColor, lineWidth: inkW)
            NyxHoodieCollarTrimShape(viewport: viewport)
                .stroke(glowCyan, style: StrokeStyle(lineWidth: c.len(2.4), lineCap: .round))
            Path { p in
                p.move(to: c.pt(43, 102)); p.addLine(to: c.pt(42.5, 118))
                p.move(to: c.pt(59, 102)); p.addLine(to: c.pt(59.5, 115))
            }
            .stroke(iceCyan, style: StrokeStyle(lineWidth: c.len(1.9), lineCap: .round))
            NyxCrescentMoonShape()
                .fill(glowCyan)
                .frame(width: c.len(18), height: c.len(18))
                .position(c.pt(51, 130))
                .shadow(color: glowCyan.opacity(0.65), radius: c.len(3.5))
            NyxKangarooPocketShape(viewport: viewport)
                .fill(hoodieDark.opacity(0.55))
                .overlay(NyxKangarooPocketShape(viewport: viewport).stroke(inkColor, lineWidth: inkW * 0.85))
        }
    }

    private func eyesAndFeaturesLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let bigGlint = c.len(1.45)
        let smallGlint = c.len(0.75)

        return ZStack {
            if isBlinking || expression == .sleepy {
                Path { p in
                    p.move(to: c.pt(31, 59.5)); p.addQuadCurve(to: c.pt(46, 59.5), control: c.pt(38.5, 64.5))
                    p.move(to: c.pt(56, 59.5)); p.addQuadCurve(to: c.pt(71, 59.5), control: c.pt(63.5, 64.5))
                }
                .stroke(inkColor, style: StrokeStyle(lineWidth: c.len(2.65), lineCap: .round))
            } else {
                Path { p in
                    p.addEllipse(in: c.ellipse(cx: 38.7, cy: 59.5, rx: 8.6, ry: 4.8))
                    if expression != .wink {
                        p.addEllipse(in: c.ellipse(cx: 63.3, cy: 59.5, rx: 8.6, ry: 4.8))
                    }
                }
                .fill(Color.white.opacity(0.95))

                NyxIrisShape(viewport: viewport, openness: 0.96)
                    .fill(LinearGradient(colors: [irisDeep, irisCyan, irisIce], startPoint: .top, endPoint: .bottom))
                NyxPupilShape(viewport: viewport, openness: 0.96)
                    .fill(inkColor)

                Path { p in
                    p.addEllipse(in: CGRect(x: c.pt(41.2, 58.2).x - bigGlint, y: c.pt(41.2, 58.2).y - bigGlint, width: bigGlint * 2, height: bigGlint * 2))
                    p.addEllipse(in: CGRect(x: c.pt(36.0, 62.6).x - smallGlint, y: c.pt(36.0, 62.6).y - smallGlint, width: smallGlint * 2, height: smallGlint * 2))
                    if expression != .wink {
                        p.addEllipse(in: CGRect(x: c.pt(65.8, 58.2).x - bigGlint, y: c.pt(65.8, 58.2).y - bigGlint, width: bigGlint * 2, height: bigGlint * 2))
                        p.addEllipse(in: CGRect(x: c.pt(60.6, 62.6).x - smallGlint, y: c.pt(60.6, 62.6).y - smallGlint, width: smallGlint * 2, height: smallGlint * 2))
                    }
                }
                .fill(.white)

                if expression == .wink {
                    // Hide right iris with skin cover and draw playful wink arc
                    Path(ellipseIn: c.ellipse(cx: 63.3, cy: 59.5, rx: 9.2, ry: 6.2)).fill(skinBase)
                    Path { p in
                        p.move(to: c.pt(56, 60.0)); p.addQuadCurve(to: c.pt(71, 60.0), control: c.pt(63.5, 55.2))
                    }
                    .stroke(inkColor, style: StrokeStyle(lineWidth: c.len(2.65), lineCap: .round))
                }

                NyxEyelinerShape(viewport: viewport, tiltY: 0)
                    .stroke(inkColor, style: StrokeStyle(lineWidth: c.len(2.65), lineCap: .round, lineJoin: .round))
            }

            // Cyan-tinted brows
            Path { p in
                p.move(to: c.pt(32, 50.8)); p.addQuadCurve(to: c.pt(44.5, 50.2), control: c.pt(38.2, 48.0))
                p.move(to: c.pt(57.5, 50.2)); p.addQuadCurve(to: c.pt(70, 50.8), control: c.pt(63.8, 48.0))
            }
            .stroke(Color(red: 0.14, green: 0.48, blue: 0.58), style: StrokeStyle(lineWidth: c.len(1.85), lineCap: .round))

            // Nose dot, blush, teasing smirk
            Circle().fill(skinShadow.opacity(0.9)).frame(width: c.len(1.8), height: c.len(1.8)).position(c.pt(51, 66.8))
            Path { p in
                p.addEllipse(in: c.ellipse(cx: 31, cy: 69, rx: 5.5, ry: 2.6))
                p.addEllipse(in: c.ellipse(cx: 71, cy: 69, rx: 5.5, ry: 2.6))
            }
            .fill(blushPink.opacity(0.62))

            Path { p in
                p.move(to: c.pt(45.2, 73.6))
                p.addQuadCurve(to: c.pt(57.0, 71.2), control: c.pt(52.0, 77.6))
            }
            .stroke(lipWine, style: StrokeStyle(lineWidth: c.len(2.2), lineCap: .round))
        }
    }

    private func chokerAndClipLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        ZStack {
            Path { p in
                p.move(to: c.pt(43.2, 89.2)); p.addQuadCurve(to: c.pt(58.8, 89.2), control: c.pt(51, 93.4))
            }
            .stroke(inkColor, style: StrokeStyle(lineWidth: c.len(3.8), lineCap: .round))
            NyxCrescentMoonShape()
                .fill(iceCyan)
                .frame(width: c.len(7.6), height: c.len(7.6))
                .position(c.pt(51, 93.8))
                .shadow(color: glowCyan.opacity(0.7), radius: c.len(2.0))
            NyxCrescentMoonShape()
                .fill(iceCyan)
                .overlay(NyxCrescentMoonShape().stroke(inkColor, lineWidth: inkW * 0.5))
                .frame(width: c.len(14.5), height: c.len(14.5))
                .position(c.pt(71.0, 29.0))
                .shadow(color: glowCyan.opacity(0.6), radius: c.len(2.5))
        }
    }

    private func sleevesLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let leftAngle: Double = pose == .waving ? 132 : (pose == .sitting ? -24 : 10)
        let rightAngle: Double = pose == .sitting ? 24 : (showGift ? -28 : -10)
        return ZStack {
            sleeve(c, x: 22, y: pose == .waving ? 114 : (pose == .sitting ? 145 : 133), angle: leftAngle, inkW: inkW)
            sleeve(c, x: 80, y: pose == .sitting ? 145 : 135, angle: rightAngle, inkW: inkW)
        }
    }

    private func sleeve(_ c: NyxCoord, x: CGFloat, y: CGFloat, angle: Double, inkW: CGFloat) -> some View {
        let w = c.len(15.0)
        let h = c.len(46)
        return ZStack(alignment: .bottom) {
            Circle().fill(skinBase).frame(width: c.len(9.5), height: c.len(9.5))
                .overlay(Circle().stroke(inkColor, lineWidth: inkW * 0.85)).offset(y: c.len(4.2))
            Capsule()
                .fill(LinearGradient(colors: [hoodieTop, hoodieBody], startPoint: .top, endPoint: .bottom))
                .frame(width: w, height: h)
                .overlay(Capsule().stroke(inkColor, lineWidth: inkW))
            RoundedRectangle(cornerRadius: c.len(3.5), style: .continuous)
                .fill(glowCyan.opacity(0.32))
                .frame(width: w * 0.84, height: c.len(5.0))
                .overlay(RoundedRectangle(cornerRadius: c.len(3.5), style: .continuous).stroke(inkColor, lineWidth: inkW * 0.7))
                .offset(y: -c.len(1.0))
        }
        .rotationEffect(.degrees(angle))
        .position(c.pt(x, y))
    }

    private func cyanGiftBox(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let w = c.len(26)
        let h = c.len(22)
        return ZStack {
            RoundedRectangle(cornerRadius: c.len(3.5), style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 0.44, green: 0.95, blue: 1.0), Color(red: 0.14, green: 0.72, blue: 0.84)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: w, height: h)
                .overlay(RoundedRectangle(cornerRadius: c.len(3.5), style: .continuous).stroke(inkColor, lineWidth: inkW * 0.85))
            Rectangle().fill(iceCyan).frame(width: c.len(5.5), height: h)
            Rectangle().fill(iceCyan.opacity(0.9)).frame(width: w, height: c.len(4.5))
            // Lid
            RoundedRectangle(cornerRadius: c.len(2.5), style: .continuous)
                .fill(Color(red: 0.62, green: 0.98, blue: 1.0))
                .frame(width: w * 1.14, height: c.len(6.5))
                .overlay(RoundedRectangle(cornerRadius: c.len(2.5), style: .continuous).stroke(inkColor, lineWidth: inkW * 0.8))
                .offset(y: -h * 0.42)
            // Ribbon bow
            HStack(spacing: c.len(1)) {
                Ellipse().fill(iceCyan).frame(width: c.len(9), height: c.len(5.5))
                    .overlay(Ellipse().stroke(inkColor, lineWidth: inkW * 0.65)).rotationEffect(.degrees(-18))
                Ellipse().fill(iceCyan).frame(width: c.len(9), height: c.len(5.5))
                    .overlay(Ellipse().stroke(inkColor, lineWidth: inkW * 0.65)).rotationEffect(.degrees(18))
            }
            .offset(y: -h * 0.62)
        }
        .shadow(color: glowCyan.opacity(0.45), radius: c.len(4))
    }
}
