import SwiftUI

/// Modular SwiftUI character view rebuilt from `nyx.svg`.
/// Parts (hair, body/legs/boots, hoodie, sleeves, face, eyes, mouth, choker, moon clip, accessories)
/// layer cleanly so faces, outfits, and poses mix freely across Her Room, Dynamic Island, and Lock Screen.
public struct NyxView: View {
    public let expression: NyxExpression
    public let accessory: NyxAccessory
    public let hoodieColor: NyxHoodieColor
    public let detailLevel: NyxDetailLevel
    public let pose: NyxPose
    public let walkPhase: CGFloat

    public init(
        expression: NyxExpression = .sleepy,
        accessory: NyxAccessory = .none,
        hoodieColor: NyxHoodieColor = .gothicBlack,
        detailLevel: NyxDetailLevel = .full,
        pose: NyxPose = .standing,
        walkPhase: CGFloat = 0
    ) {
        self.expression = expression
        self.accessory = accessory
        self.hoodieColor = hoodieColor
        self.detailLevel = detailLevel
        self.pose = pose
        self.walkPhase = walkPhase
    }

    private var viewport: CGRect { NyxViewport.forDetail(detailLevel) }
    private var isFullBody: Bool { detailLevel == .fullBody }
    private var showBody: Bool { detailLevel != .compact }
    private var showChoker: Bool { detailLevel != .compact }
    private var showFineDetails: Bool { detailLevel != .compact }
    private var isCompact: Bool { detailLevel == .compact }

    private let hairBase = Color(red: 0.071, green: 0.051, blue: 0.094)       // #120d18
    private let hairHighlight = Color(red: 0.141, green: 0.106, blue: 0.188)  // #241b30
    private let skinBase = Color(red: 0.984, green: 0.902, blue: 0.875)       // #fbe6df
    private let skinShadow = Color(red: 0.937, green: 0.788, blue: 0.729)     // #efc9ba
    private let irisViolet = Color(red: 0.478, green: 0.271, blue: 0.902)     // #7a45e6
    private let irisBright = Color(red: 0.620, green: 0.440, blue: 1.000)
    private let linerDark = Color(red: 0.106, green: 0.071, blue: 0.188)      // #1b1230
    private let browViolet = Color(red: 0.604, green: 0.471, blue: 0.788)     // #9a78c9
    private let blushPink = Color(red: 0.953, green: 0.702, blue: 0.741)      // #f3b3bd
    private let lipWine = Color(red: 0.541, green: 0.184, blue: 0.298)        // #8a2f4c
    private let chokerDark = Color(red: 0.090, green: 0.063, blue: 0.122)     // #17101f
    private let chokerMoon = Color(red: 0.910, green: 0.894, blue: 0.961)     // #e8e4f5
    private let moonGold = Color(red: 1.000, green: 0.878, blue: 0.541)       // #ffe08a
    private let tightsDark = Color(red: 0.102, green: 0.078, blue: 0.157)     // #1a1428
    private let bootBlack = Color(red: 0.067, green: 0.047, blue: 0.098)      // #110c19
    private let bootSole = Color(red: 0.188, green: 0.145, blue: 0.267)       // #302544

    public var body: some View {
        GeometryReader { geo in
            let rect = CGRect(origin: .zero, size: geo.size)
            let c = NyxCoord(rect: rect, viewport: viewport)
            let bodyDrop: CGFloat = (isFullBody && (pose == .sitting || pose == .reading)) ? c.len(12) : 0
            let sleepTilt: Double = (isFullBody && pose == .sleeping) ? -10 : 0

            ZStack {
                if isFullBody {
                    groundShadowLayer(c)
                }

                ZStack {
                    backHairLayer
                    if isFullBody {
                        legsAndBootsLayer(c)
                        fullBodyHoodieLayer(c)
                    } else if showBody {
                        hoodieLayer(c)
                    }
                    sideHairLayer
                    faceLayer(c)
                    bangsLayer
                    eyesLayer(c)
                    if showFineDetails || expression == .blushing {
                        blushLayer(c)
                    }
                    mouthLayer(c)
                    if showChoker {
                        chokerLayer(c)
                    }
                    if accessory != .hardHat {
                        hairClipLayer(c)
                    }
                    if isFullBody {
                        sleevesAndPropLayer(c)
                    }
                    accessoryLayer(c)
                }
                .offset(y: bodyDrop)
                .rotationEffect(.degrees(sleepTilt), anchor: .bottom)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
        .aspectRatio(viewport.width / viewport.height, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityDescription)
    }

    private var accessibilityDescription: String {
        var parts: [String] = ["Nyx", expression.displayName.lowercased()]
        if isFullBody {
            parts.append(pose.displayName.lowercased())
        }
        if accessory != .none {
            parts.append("wearing \(accessory.displayName.lowercased())")
        }
        return parts.joined(separator: ", ")
    }

    // MARK: - Ground Shadow & Full-Body Legs/Boots

    private func groundShadowLayer(_ c: NyxCoord) -> some View {
        let shadowWidth: CGFloat = (pose == .sitting || pose == .reading || pose == .sleeping) ? 84 : 68
        let shadowY: CGFloat = (pose == .sitting || pose == .reading || pose == .sleeping) ? 202 : 217
        return Path(ellipseIn: c.ellipse(cx: 51, cy: shadowY, rx: shadowWidth * 0.5, ry: 7.5))
            .fill(Color.black.opacity(0.28))
    }

    private func legsAndBootsLayer(_ c: NyxCoord) -> some View {
        let stride = pose == .walking ? walkPhase : 0

        return Group {
            switch pose {
            case .sitting, .reading:
                // Cozy tucked knees/boots peeking under the oversized hoodie hem
                ZStack {
                    Path(ellipseIn: c.ellipse(cx: 35, cy: 179, rx: 14, ry: 10))
                        .fill(tightsDark)
                    Path(ellipseIn: c.ellipse(cx: 67, cy: 179, rx: 14, ry: 10))
                        .fill(tightsDark)
                    // Little platform boots tucked forward
                    Path(roundedRect: c.box(x: 22, y: 174, w: 22, h: 16), cornerRadius: c.len(7))
                        .fill(bootBlack)
                    Path(roundedRect: c.box(x: 22, y: 185, w: 22, h: 5), cornerRadius: c.len(2.5))
                        .fill(bootSole)
                    Path(roundedRect: c.box(x: 58, y: 174, w: 22, h: 16), cornerRadius: c.len(7))
                        .fill(bootBlack)
                    Path(roundedRect: c.box(x: 58, y: 185, w: 22, h: 5), cornerRadius: c.len(2.5))
                        .fill(bootSole)
                }

            case .sleeping:
                // Curled resting legs under hoodie hem
                ZStack {
                    Path(roundedRect: c.box(x: 34, y: 168, w: 46, h: 16), cornerRadius: c.len(8))
                        .fill(tightsDark)
                    Path(roundedRect: c.box(x: 68, y: 170, w: 18, h: 14), cornerRadius: c.len(6))
                        .fill(bootBlack)
                }

            case .standing, .walking:
                let leftLift: CGFloat = max(0, stride) * 6.0
                let rightLift: CGFloat = max(0, -stride) * 6.0
                let leftSwing: CGFloat = stride * 4.5
                let rightSwing: CGFloat = -stride * 4.5

                ZStack {
                    singleLegAndBoot(c, centerX: 39 + leftSwing, topY: 164, lift: leftLift, footDir: -1)
                    singleLegAndBoot(c, centerX: 63 + rightSwing, topY: 164, lift: rightLift, footDir: 1)
                }
            }
        }
    }

    private func singleLegAndBoot(
        _ c: NyxCoord,
        centerX: CGFloat,
        topY: CGFloat,
        lift: CGFloat,
        footDir: CGFloat
    ) -> some View {
        let bottomY = 203 - lift
        return ZStack {
            // Tights leg
            Path(roundedRect: c.box(x: centerX - 6.5, y: topY, w: 13, h: max(20, bottomY - topY)), cornerRadius: c.len(5))
                .fill(tightsDark)

            // Gothic knee-high violet stripes
            Path(c.box(x: centerX - 6.5, y: topY + 17, w: 13, h: 2.8))
                .fill(hoodieColor.trimColor.opacity(0.85))
            Path(c.box(x: centerX - 6.5, y: topY + 23, w: 13, h: 2.2))
                .fill(hoodieColor.accentColor.opacity(0.65))

            // Chunky platform boot
            let bootX = centerX - (footDir < 0 ? 11.5 : 8.5)
            Path(roundedRect: c.box(x: bootX, y: bottomY - 4, w: 20, h: 16), cornerRadius: c.len(6))
                .fill(bootBlack)
            Path(roundedRect: c.box(x: bootX, y: bottomY + 8, w: 20, h: 6), cornerRadius: c.len(2.5))
                .fill(bootSole)
            // Tiny silver buckle dot
            Path(ellipseIn: c.ellipse(cx: centerX, cy: bottomY + 2, rx: 1.8, ry: 1.8))
                .fill(chokerMoon.opacity(0.8))
        }
    }

    // MARK: - Hair & Hoodie

    private var backHairLayer: some View {
        Group {
            if isFullBody {
                NyxFullBackHairShape(viewport: viewport)
                    .fill(
                        LinearGradient(
                            colors: [hairHighlight, hairBase, hairBase],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            } else {
                NyxBackHairShape(viewport: viewport)
                    .fill(
                        LinearGradient(
                            colors: [hairHighlight, hairBase, hairBase],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            }
        }
    }

    private func hoodieLayer(_ c: NyxCoord) -> some View {
        ZStack {
            NyxHoodBackShape(viewport: viewport)
                .fill(hoodieColor.hoodColor)

            Path(c.box(x: 43, y: 80, w: 16, h: 20))
                .fill(skinShadow)

            NyxHoodieBodyShape(viewport: viewport)
                .fill(
                    LinearGradient(
                        colors: [hoodieColor.hoodColor.opacity(0.92), hoodieColor.bodyColor],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            NyxHoodieCollarTrimShape(viewport: viewport)
                .stroke(
                    hoodieColor.trimColor,
                    style: StrokeStyle(lineWidth: c.len(2.4), lineCap: .round)
                )

            if detailLevel == .full {
                Path { p in
                    p.move(to: c.pt(43, 103))
                    p.addLine(to: c.pt(43, 120))
                    p.move(to: c.pt(59, 103))
                    p.addLine(to: c.pt(59, 117))
                }
                .stroke(
                    hoodieColor.accentColor,
                    style: StrokeStyle(lineWidth: c.len(2.2), lineCap: .round)
                )

                NyxCrescentMoonShape()
                    .fill(hoodieColor.accentColor)
                    .frame(width: c.len(18), height: c.len(18))
                    .position(c.pt(51, 134))
            }
        }
    }

    private func fullBodyHoodieLayer(_ c: NyxCoord) -> some View {
        ZStack {
            NyxHoodBackShape(viewport: viewport)
                .fill(hoodieColor.hoodColor)

            // Neck
            Path(c.box(x: 43, y: 80, w: 16, h: 20))
                .fill(skinShadow)

            // Oversized hoodie tunic
            NyxOversizedHoodieTunicShape(viewport: viewport)
                .fill(
                    LinearGradient(
                        colors: [hoodieColor.hoodColor.opacity(0.94), hoodieColor.bodyColor],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            // Subtle ribbed bottom hem band
            Path { p in
                p.move(to: c.pt(16, 165))
                p.addQuadCurve(to: c.pt(86, 165), control: c.pt(51, 173))
            }
            .stroke(
                hoodieColor.hoodColor.opacity(0.85),
                style: StrokeStyle(lineWidth: c.len(4.5), lineCap: .round)
            )

            // Violet collar trim
            NyxHoodieCollarTrimShape(viewport: viewport)
                .stroke(
                    hoodieColor.trimColor,
                    style: StrokeStyle(lineWidth: c.len(2.4), lineCap: .round)
                )

            // Drawstrings
            Path { p in
                p.move(to: c.pt(43, 102))
                p.addLine(to: c.pt(43, 118))
                p.move(to: c.pt(59, 102))
                p.addLine(to: c.pt(59, 115))
            }
            .stroke(
                hoodieColor.accentColor,
                style: StrokeStyle(lineWidth: c.len(2.2), lineCap: .round)
            )

            // Chest crescent moon
            NyxCrescentMoonShape()
                .fill(hoodieColor.accentColor)
                .frame(width: c.len(18), height: c.len(18))
                .position(c.pt(51, 130))

            // Kangaroo pocket
            NyxKangarooPocketShape(viewport: viewport)
                .fill(hoodieColor.hoodColor.opacity(0.45))
            NyxKangarooPocketShape(viewport: viewport)
                .stroke(hoodieColor.trimColor.opacity(0.28), lineWidth: c.len(1.4))
        }
    }

    private func sleevesAndPropLayer(_ c: NyxCoord) -> some View {
        let sway = pose == .walking ? walkPhase * 10 : 0
        return Group {
            switch pose {
            case .standing, .walking:
                ZStack {
                    sleeveCapsule(c, x: 18, y: 128, angle: 12 - sway)
                    sleeveCapsule(c, x: 84, y: 128, angle: -12 - sway)
                }

            case .sitting:
                ZStack {
                    sleeveCapsule(c, x: 26, y: 140, angle: -26)
                    sleeveCapsule(c, x: 76, y: 140, angle: 26)
                }

            case .reading:
                ZStack {
                    // Open gothic book held neatly in front
                    readingBookLayer(c)
                    sleeveCapsule(c, x: 27, y: 138, angle: -38)
                    sleeveCapsule(c, x: 75, y: 138, angle: 38)
                }

            case .sleeping:
                ZStack {
                    sleeveCapsule(c, x: 29, y: 132, angle: -42)
                    sleeveCapsule(c, x: 72, y: 136, angle: 30)
                }
            }
        }
    }

    private func sleeveCapsule(_ c: NyxCoord, x: CGFloat, y: CGFloat, angle: Double) -> some View {
        let w = c.len(16)
        let h = c.len(42)
        return ZStack(alignment: .bottom) {
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [hoodieColor.hoodColor, hoodieColor.bodyColor],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: w, height: h)
            // Little porcelain fingertips peeking out of cozy oversized cuff
            Circle()
                .fill(skinBase)
                .frame(width: c.len(10), height: c.len(10))
                .offset(y: c.len(3))
        }
        .rotationEffect(.degrees(angle))
        .position(c.pt(x, y))
    }

    private func readingBookLayer(_ c: NyxCoord) -> some View {
        let center = c.pt(51, 146)
        let w = c.len(42)
        let h = c.len(26)
        return ZStack {
            // Cover
            RoundedRectangle(cornerRadius: c.len(4), style: .continuous)
                .fill(Color(red: 0.27, green: 0.16, blue: 0.38))
                .frame(width: w, height: h)
            // Left & right cream pages
            HStack(spacing: c.len(2.5)) {
                RoundedRectangle(cornerRadius: c.len(2))
                    .fill(Color(red: 0.97, green: 0.94, blue: 0.87))
                RoundedRectangle(cornerRadius: c.len(2))
                    .fill(Color(red: 0.95, green: 0.91, blue: 0.83))
            }
            .padding(c.len(3))
            .frame(width: w, height: h)
            // Violet bookmark ribbon
            Rectangle()
                .fill(hoodieColor.trimColor)
                .frame(width: c.len(2.4), height: h * 0.85)
        }
        .position(center)
        .shadow(color: .black.opacity(0.28), radius: c.len(3), y: c.len(2))
    }

    private var sideHairLayer: some View {
        NyxSideHairShape(viewport: viewport)
            .fill(hairBase)
    }

    private func faceLayer(_ c: NyxCoord) -> some View {
        Path(ellipseIn: c.ellipse(cx: 51, cy: 58, rx: 32, ry: 29))
            .fill(
                LinearGradient(
                    colors: [skinBase, skinBase, skinShadow.opacity(0.55)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
    }

    private var bangsLayer: some View {
        NyxBangsShape(viewport: viewport)
            .fill(
                LinearGradient(
                    colors: [hairHighlight, hairBase.opacity(0.96)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
    }

    // MARK: - Eyes

    private func eyesLayer(_ c: NyxCoord) -> some View {
        ZStack {
            switch expression {
            case .asleep:
                closedEyes(c, relaxed: true)
            case .proud:
                openEyes(c, openness: 0.9, linerTilt: -0.4, glintScale: 1.15)
            case .vibing:
                openEyes(c, openness: 1.0, linerTilt: -0.2, glintScale: 1.2)
            case .focused:
                openEyes(c, openness: 0.85, linerTilt: 0.4, glintScale: 1.0)
            case .worried:
                openEyes(c, openness: 1.12, linerTilt: -0.6, glintScale: 1.35)
            case .grumpy:
                openEyes(c, openness: 0.72, linerTilt: 1.6, glintScale: 0.85)
            case .blushing:
                openEyes(c, openness: 0.92, linerTilt: -0.2, glintScale: 1.3)
            case .sleepy:
                openEyes(c, openness: 1.0, linerTilt: 0, glintScale: 1.0)
            }

            if showFineDetails {
                eyebrowsLayer(c)
            }
        }
    }

    private func openEyes(
        _ c: NyxCoord,
        openness: CGFloat,
        linerTilt: CGFloat,
        glintScale: CGFloat
    ) -> some View {
        let linerWidth = c.len(isCompact ? 3.8 : 2.8)
        let glintR = c.len((isCompact ? 2.1 : 1.4) * glintScale)

        return ZStack {
            NyxIrisShape(viewport: viewport, openness: openness)
                .fill(
                    LinearGradient(
                        colors: [irisViolet, irisBright],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            NyxPupilShape(viewport: viewport, openness: openness)
                .fill(linerDark)

            Path { p in
                p.addEllipse(in: CGRect(
                    x: c.pt(41.5, 60.5).x - glintR,
                    y: c.pt(41.5, 60.5).y - glintR,
                    width: glintR * 2,
                    height: glintR * 2
                ))
                p.addEllipse(in: CGRect(
                    x: c.pt(65.0, 60.5).x - glintR,
                    y: c.pt(65.0, 60.5).y - glintR,
                    width: glintR * 2,
                    height: glintR * 2
                ))
            }
            .fill(.white)

            NyxEyelinerShape(viewport: viewport, tiltY: linerTilt)
                .stroke(
                    linerDark,
                    style: StrokeStyle(lineWidth: linerWidth, lineCap: .round, lineJoin: .round)
                )
        }
    }

    private func closedEyes(_ c: NyxCoord, relaxed: Bool) -> some View {
        let yOffset: CGFloat = relaxed ? 0 : 1.0
        return Path { p in
            p.move(to: c.pt(31, 60 + yOffset))
            p.addQuadCurve(to: c.pt(46, 60 + yOffset), control: c.pt(38.5, 65.5 + yOffset))
            p.move(to: c.pt(56, 60 + yOffset))
            p.addQuadCurve(to: c.pt(71, 60 + yOffset), control: c.pt(63.5, 65.5 + yOffset))
        }
        .stroke(
            linerDark,
            style: StrokeStyle(
                lineWidth: c.len(isCompact ? 3.8 : 2.8),
                lineCap: .round,
                lineJoin: .round
            )
        )
    }

    private func eyebrowsLayer(_ c: NyxCoord) -> some View {
        Path { p in
            switch expression {
            case .worried:
                p.move(to: c.pt(32, 54.5))
                p.addQuadCurve(to: c.pt(44, 51.0), control: c.pt(38, 51.5))
                p.move(to: c.pt(58, 51.0))
                p.addQuadCurve(to: c.pt(70, 54.5), control: c.pt(64, 51.5))
            case .grumpy:
                p.move(to: c.pt(32, 50.5))
                p.addQuadCurve(to: c.pt(45, 54.5), control: c.pt(39, 52))
                p.move(to: c.pt(57, 54.5))
                p.addQuadCurve(to: c.pt(70, 50.5), control: c.pt(63, 52))
            case .proud:
                p.move(to: c.pt(33, 52.5))
                p.addQuadCurve(to: c.pt(45, 52.0), control: c.pt(39, 49.0))
                p.move(to: c.pt(57, 52.0))
                p.addQuadCurve(to: c.pt(69, 52.5), control: c.pt(63, 49.0))
            default:
                p.move(to: c.pt(33, 53.5))
                p.addQuadCurve(to: c.pt(45, 53.0), control: c.pt(39, 50.5))
                p.move(to: c.pt(57, 53.0))
                p.addQuadCurve(to: c.pt(69, 53.5), control: c.pt(63, 50.5))
            }
        }
        .stroke(browViolet, style: StrokeStyle(lineWidth: c.len(2.0), lineCap: .round))
    }

    // MARK: - Blush & Mouth

    private func blushLayer(_ c: NyxCoord) -> some View {
        let opacity: Double = expression == .blushing ? 0.92 : (isCompact ? 0.55 : 0.72)
        let rx: CGFloat = expression == .blushing ? 7.8 : 6.0
        let ry: CGFloat = expression == .blushing ? 4.0 : 3.2
        return Path { p in
            p.addEllipse(in: c.ellipse(cx: 29, cy: 69, rx: rx, ry: ry))
            p.addEllipse(in: c.ellipse(cx: 73, cy: 69, rx: rx, ry: ry))
        }
        .fill(blushPink.opacity(opacity))
    }

    private func mouthLayer(_ c: NyxCoord) -> some View {
        let strokeW = c.len(isCompact ? 3.3 : 2.6)
        return Group {
            switch expression {
            case .worried:
                Path(ellipseIn: c.ellipse(cx: 51, cy: 74.2, rx: 3.1, ry: 3.5))
                    .fill(lipWine.opacity(0.92))
            case .asleep:
                Path { p in
                    p.move(to: c.pt(47.5, 73.5))
                    p.addQuadCurve(to: c.pt(54.5, 73.5), control: c.pt(51, 75.5))
                }
                .stroke(lipWine, style: StrokeStyle(lineWidth: strokeW * 0.9, lineCap: .round))
            case .grumpy:
                Path { p in
                    p.move(to: c.pt(45.5, 75.5))
                    p.addQuadCurve(to: c.pt(56.5, 75.5), control: c.pt(51, 71.5))
                }
                .stroke(lipWine, style: StrokeStyle(lineWidth: strokeW, lineCap: .round))
            case .proud:
                Path { p in
                    p.move(to: c.pt(44, 72.5))
                    p.addQuadCurve(to: c.pt(58.5, 70.5), control: c.pt(52.5, 78.2))
                }
                .stroke(lipWine, style: StrokeStyle(lineWidth: strokeW, lineCap: .round))
            case .vibing:
                Path { p in
                    p.move(to: c.pt(44.5, 72.2))
                    p.addQuadCurve(to: c.pt(57.5, 72.2), control: c.pt(51, 78.0))
                }
                .stroke(lipWine, style: StrokeStyle(lineWidth: strokeW, lineCap: .round))
            case .blushing:
                Path { p in
                    p.move(to: c.pt(46.5, 73.0))
                    p.addQuadCurve(to: c.pt(55.5, 73.0), control: c.pt(51, 76.8))
                }
                .stroke(lipWine, style: StrokeStyle(lineWidth: strokeW, lineCap: .round))
            case .focused:
                Path { p in
                    p.move(to: c.pt(46, 73.5))
                    p.addQuadCurve(to: c.pt(56, 73.0), control: c.pt(51, 74.5))
                }
                .stroke(lipWine, style: StrokeStyle(lineWidth: strokeW, lineCap: .round))
            case .sleepy:
                Path { p in
                    p.move(to: c.pt(45, 73))
                    p.addQuadCurve(to: c.pt(57, 71), control: c.pt(52, 77))
                }
                .stroke(lipWine, style: StrokeStyle(lineWidth: strokeW, lineCap: .round))
            }
        }
    }

    // MARK: - Choker & Moon Hair Clip

    private func chokerLayer(_ c: NyxCoord) -> some View {
        ZStack {
            Path { p in
                p.move(to: c.pt(42.5, 89))
                p.addQuadCurve(to: c.pt(59.5, 89), control: c.pt(51, 94))
            }
            .stroke(chokerDark, style: StrokeStyle(lineWidth: c.len(4.0), lineCap: .round))

            NyxCrescentMoonShape()
                .fill(chokerMoon)
                .frame(width: c.len(8.2), height: c.len(8.2))
                .position(c.pt(51, 94.2))
        }
    }

    private func hairClipLayer(_ c: NyxCoord) -> some View {
        let size: CGFloat = isCompact ? 18.5 : 16.5
        return NyxCrescentMoonShape()
            .fill(moonGold)
            .frame(width: c.len(size), height: c.len(size))
            .position(c.pt(71.5, 31.0))
            .shadow(color: moonGold.opacity(showFineDetails ? 0.35 : 0), radius: c.len(3))
    }

    // MARK: - Accessories

    @ViewBuilder
    private func accessoryLayer(_ c: NyxCoord) -> some View {
        switch accessory {
        case .none:
            EmptyView()
        case .headphones:
            headphonesLayer(c)
        case .hardHat:
            hardHatLayer(c)
        case .clock:
            clockLayer(c)
        }
    }

    private func headphonesLayer(_ c: NyxCoord) -> some View {
        let bandColor = Color(red: 0.659, green: 0.902, blue: 0.855)
        let cupOuter = Color(red: 0.770, green: 0.710, blue: 1.000)
        let cupInner = Color(red: 0.435, green: 0.353, blue: 0.788)

        return ZStack {
            NyxHeadphonesBandShape(viewport: viewport)
                .stroke(
                    bandColor,
                    style: StrokeStyle(lineWidth: c.len(isCompact ? 6.5 : 5.2), lineCap: .round)
                )

            Path(roundedRect: c.box(x: 11.5, y: 49, w: 12.5, h: 24), cornerRadius: c.len(6))
                .fill(cupOuter)
            Path(roundedRect: c.box(x: 78, y: 49, w: 12.5, h: 24), cornerRadius: c.len(6))
                .fill(cupOuter)

            if !isCompact {
                Path(roundedRect: c.box(x: 14, y: 52.5, w: 6, h: 17), cornerRadius: c.len(3))
                    .fill(cupInner.opacity(0.65))
                Path(roundedRect: c.box(x: 82, y: 52.5, w: 6, h: 17), cornerRadius: c.len(3))
                    .fill(cupInner.opacity(0.65))
            }
        }
    }

    private func hardHatLayer(_ c: NyxCoord) -> some View {
        let hatGold = Color(red: 1.000, green: 0.816, blue: 0.341)
        let hatAmber = Color(red: 0.898, green: 0.659, blue: 0.173)
        let hatHighlight = Color(red: 1.000, green: 0.933, blue: 0.690)

        return ZStack {
            NyxHardHatDomeShape(viewport: viewport)
                .fill(
                    LinearGradient(
                        colors: [hatHighlight, hatGold, hatAmber],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            Path(roundedRect: c.box(x: 47, y: 11, w: 8, h: 22), cornerRadius: c.len(3.5))
                .fill(hatHighlight.opacity(0.65))

            NyxHardHatBrimShape(viewport: viewport)
                .fill(hatAmber)
        }
    }

    private func clockLayer(_ c: NyxCoord) -> some View {
        let clockCenter = isCompact ? c.pt(76, 75) : (isFullBody ? c.pt(83, 144) : c.pt(76, 118))
        let r = c.len(isCompact ? 11.5 : (isFullBody ? 13.5 : 16.0))
        let clockDark = Color(red: 0.165, green: 0.125, blue: 0.278)
        let clockFace = Color(red: 0.985, green: 0.960, blue: 0.900)

        return ZStack {
            Circle()
                .fill(moonGold)
                .frame(width: r * 0.56, height: r * 0.56)
                .offset(x: -r * 0.68, y: -r * 0.78)
            Circle()
                .fill(moonGold)
                .frame(width: r * 0.56, height: r * 0.56)
                .offset(x: r * 0.68, y: -r * 0.78)

            Circle()
                .fill(clockDark)
                .frame(width: r * 2.0, height: r * 2.0)
                .overlay(Circle().stroke(moonGold, lineWidth: max(1.2, r * 0.18)))

            Circle()
                .fill(clockFace)
                .frame(width: r * 1.48, height: r * 1.48)

            Path { p in
                let mid = CGPoint(x: r, y: r)
                p.move(to: mid)
                p.addLine(to: CGPoint(x: r - r * 0.34, y: r - r * 0.26))
                p.move(to: mid)
                p.addLine(to: CGPoint(x: r + r * 0.26, y: r - r * 0.44))
            }
            .stroke(clockDark, style: StrokeStyle(lineWidth: max(1.0, r * 0.14), lineCap: .round))
            .frame(width: r * 2, height: r * 2)
        }
        .position(clockCenter)
    }
}
