import SwiftUI

/// Modular ink-outlined, cel-shaded SwiftUI character view matching Concept 1 & `nyx.svg`.
/// Parts (hair, hoodie, sleeves, legs/striped socks/laced boots, face, eyes, mouth, choker,
/// moon hair clip, accessories) layer cleanly so outfits, colors, poses, and expressions mix freely.
public struct NyxView: View {
    public let expression: NyxExpression
    public let accessory: NyxAccessory
    public let hoodieColor: NyxHoodieColor
    public let detailLevel: NyxDetailLevel
    public let pose: NyxPose
    public let walkPhase: CGFloat
    public let isBlinking: Bool

    public init(
        expression: NyxExpression = .sleepy,
        accessory: NyxAccessory = .none,
        hoodieColor: NyxHoodieColor = .gothicBlack,
        detailLevel: NyxDetailLevel = .full,
        pose: NyxPose = .standing,
        walkPhase: CGFloat = 0,
        isBlinking: Bool = false
    ) {
        self.expression = expression
        self.accessory = accessory
        self.hoodieColor = hoodieColor
        self.detailLevel = detailLevel
        self.pose = pose
        self.walkPhase = walkPhase
        self.isBlinking = isBlinking
    }

    private var viewport: CGRect { NyxViewport.forDetail(detailLevel) }
    private var isFullBody: Bool { detailLevel == .fullBody }
    private var showBody: Bool { detailLevel != .compact }
    private var showChoker: Bool { detailLevel != .compact }
    private var showFineDetails: Bool { detailLevel != .compact }
    private var isCompact: Bool { detailLevel == .compact }

    private let inkColor = Color(red: 0.078, green: 0.055, blue: 0.122)       // #140e1f
    private let hairBase = Color(red: 0.086, green: 0.067, blue: 0.129)       // #161121
    private let hairHighlight = Color(red: 0.184, green: 0.145, blue: 0.255)  // #2f2541
    private let hairSheen = Color(red: 0.420, green: 0.345, blue: 0.580)      // subtle violet gloss
    private let skinBase = Color(red: 0.988, green: 0.906, blue: 0.875)       // #fce7df
    private let skinShadow = Color(red: 0.910, green: 0.745, blue: 0.690)     // #e8beb0
    private let irisViolet = Color(red: 0.455, green: 0.247, blue: 0.890)     // #743fe3
    private let irisBright = Color(red: 0.710, green: 0.525, blue: 1.000)
    private let linerDark = Color(red: 0.086, green: 0.055, blue: 0.145)
    private let browViolet = Color(red: 0.340, green: 0.255, blue: 0.470)
    private let blushPink = Color(red: 0.953, green: 0.660, blue: 0.715)
    private let lipWine = Color(red: 0.450, green: 0.175, blue: 0.285)
    private let chokerDark = Color(red: 0.090, green: 0.063, blue: 0.122)
    private let chokerMoon = Color(red: 0.910, green: 0.894, blue: 0.961)
    private let moonGold = Color(red: 1.000, green: 0.878, blue: 0.541)
    private let sockDark = Color(red: 0.114, green: 0.082, blue: 0.169)       // #1d152b
    private let sockStripe = Color(red: 0.267, green: 0.200, blue: 0.388)     // #443363
    private let bootBlack = Color(red: 0.090, green: 0.071, blue: 0.125)
    private let bootSole = Color(red: 0.200, green: 0.161, blue: 0.275)

    public var body: some View {
        GeometryReader { geo in
            let rect = CGRect(origin: .zero, size: geo.size)
            let c = NyxCoord(rect: rect, viewport: viewport)
            let inkW = max(0.8, c.len(isCompact ? 1.8 : 2.1))
            let bodyDrop: CGFloat = (isFullBody && (pose == .sitting || pose == .reading)) ? c.len(12) : 0
            let sleepTilt: Double = (isFullBody && pose == .sleeping) ? -10 : 0

            ZStack {
                if isFullBody {
                    groundShadowLayer(c)
                }

                ZStack {
                    backHairLayer(c, inkW: inkW)
                    if isFullBody {
                        legsAndBootsLayer(c, inkW: inkW)
                        fullBodyHoodieLayer(c, inkW: inkW)
                    } else if showBody {
                        hoodieLayer(c, inkW: inkW)
                    }
                    sideHairLayer(c, inkW: inkW)
                    faceLayer(c, inkW: inkW)
                    bangsLayer(c, inkW: inkW)
                    eyesLayer(c)
                    if showFineDetails || expression == .blushing {
                        blushLayer(c)
                    }
                    mouthLayer(c)
                    if showChoker {
                        chokerLayer(c, inkW: inkW)
                    }
                    if accessory != .hardHat {
                        hairClipLayer(c, inkW: inkW)
                    }
                    if isFullBody {
                        sleevesAndPropLayer(c, inkW: inkW)
                    }
                    accessoryLayer(c, inkW: inkW)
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

    // MARK: - Ground Shadow & Full-Body Legs / Striped Socks / Laced Boots

    private func groundShadowLayer(_ c: NyxCoord) -> some View {
        let shadowWidth: CGFloat = (pose == .sitting || pose == .reading || pose == .sleeping) ? 88 : 72
        let shadowY: CGFloat = (pose == .sitting || pose == .reading || pose == .sleeping) ? 202 : 218
        return Path(ellipseIn: c.ellipse(cx: 51, cy: shadowY, rx: shadowWidth * 0.5, ry: 8))
            .fill(
                RadialGradient(
                    colors: [Color.black.opacity(0.36), Color.black.opacity(0.0)],
                    center: .center,
                    startRadius: 2,
                    endRadius: c.len(shadowWidth * 0.5)
                )
            )
    }

    private func legsAndBootsLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let stride = pose == .walking ? walkPhase : 0

        return Group {
            switch pose {
            case .sitting, .reading:
                ZStack {
                    // Cozy tucked thighs & striped knee-highs peeking under hoodie hem
                    Path(ellipseIn: c.ellipse(cx: 35, cy: 179, rx: 14, ry: 10.5))
                        .fill(sockDark)
                        .overlay(Path(ellipseIn: c.ellipse(cx: 35, cy: 179, rx: 14, ry: 10.5)).stroke(inkColor, lineWidth: inkW))
                    Path(ellipseIn: c.ellipse(cx: 67, cy: 179, rx: 14, ry: 10.5))
                        .fill(sockDark)
                        .overlay(Path(ellipseIn: c.ellipse(cx: 67, cy: 179, rx: 14, ry: 10.5)).stroke(inkColor, lineWidth: inkW))
                    lacedBoot(c, x: 21, y: 174, w: 23, h: 17, inkW: inkW)
                    lacedBoot(c, x: 58, y: 174, w: 23, h: 17, inkW: inkW)
                }

            case .sleeping:
                ZStack {
                    let legRect = c.box(x: 34, y: 168, w: 46, h: 16)
                    Path(roundedRect: legRect, cornerRadius: c.len(8))
                        .fill(sockDark)
                        .overlay(Path(roundedRect: legRect, cornerRadius: c.len(8)).stroke(inkColor, lineWidth: inkW))
                    lacedBoot(c, x: 66, y: 168, w: 20, h: 16, inkW: inkW)
                }

            case .standing, .walking:
                let leftLift: CGFloat = max(0, stride) * 6.5
                let rightLift: CGFloat = max(0, -stride) * 6.5
                let leftSwing: CGFloat = stride * 4.5
                let rightSwing: CGFloat = -stride * 4.5

                ZStack {
                    singleLegAndBoot(c, centerX: 39 + leftSwing, topY: 162, lift: leftLift, footDir: -1, inkW: inkW)
                    singleLegAndBoot(c, centerX: 63 + rightSwing, topY: 162, lift: rightLift, footDir: 1, inkW: inkW)
                }
            }
        }
    }

    private func singleLegAndBoot(
        _ c: NyxCoord,
        centerX: CGFloat,
        topY: CGFloat,
        lift: CGFloat,
        footDir: CGFloat,
        inkW: CGFloat
    ) -> some View {
        let bottomY = 202 - lift
        let legH = max(22, bottomY - topY)
        let legBox = c.box(x: centerX - 7, y: topY, w: 14, h: legH)
        let bootX = centerX - (footDir < 0 ? 12.0 : 9.0)

        return ZStack {
            // Striped gothic sock/thigh-high (Concept 1 look)
            Path(roundedRect: legBox, cornerRadius: c.len(5))
                .fill(sockDark)

            // Alternating muted-violet stripes clipped to leg
            ZStack {
                ForEach(0..<4, id: \.self) { idx in
                    let sy = topY + 7 + CGFloat(idx) * 8.5
                    if sy + 3.5 < bottomY - 2 {
                        Path(c.box(x: centerX - 7, y: sy, w: 14, h: 4.0))
                            .fill(sockStripe.opacity(0.92))
                    }
                }
            }
            .clipShape(Path(roundedRect: legBox, cornerRadius: c.len(5)))

            // Slight vertical highlight + crisp dark ink outline
            Path(roundedRect: legBox, cornerRadius: c.len(5))
                .stroke(inkColor, lineWidth: inkW)

            // Subtle upper hem shadow from hoodie
            Path(c.box(x: centerX - 6.5, y: topY + 4, w: 13, h: 4.5))
                .fill(Color.black.opacity(0.28))

            // Chunky laced platform boot
            lacedBoot(c, x: bootX, y: bottomY - 4, w: 21, h: 18, inkW: inkW)
        }
    }

    private func lacedBoot(
        _ c: NyxCoord,
        x: CGFloat,
        y: CGFloat,
        w: CGFloat,
        h: CGFloat,
        inkW: CGFloat
    ) -> some View {
        let upperBox = c.box(x: x, y: y, w: w, h: h - 4.5)
        let soleBox = c.box(x: x - 0.5, y: y + h - 6, w: w + 1, h: 6.2)

        return ZStack {
            // Boot upper
            Path(roundedRect: upperBox, cornerRadius: c.len(6))
                .fill(
                    LinearGradient(
                        colors: [Color(red: 0.16, green: 0.13, blue: 0.22), bootBlack],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            Path(roundedRect: upperBox, cornerRadius: c.len(6))
                .stroke(inkColor, lineWidth: inkW)

            // Subtle toe highlight
            Path(ellipseIn: c.ellipse(cx: x + w * 0.5, cy: y + h * 0.42, rx: w * 0.22, ry: 1.8))
                .fill(Color.white.opacity(0.16))

            // Tiny criss-cross laces
            Path { p in
                let mid = x + w * 0.5
                p.move(to: c.pt(mid - 3.2, y + 3.0))
                p.addLine(to: c.pt(mid + 3.2, y + 5.2))
                p.move(to: c.pt(mid + 3.2, y + 3.0))
                p.addLine(to: c.pt(mid - 3.2, y + 5.2))
            }
            .stroke(Color.white.opacity(0.32), style: StrokeStyle(lineWidth: max(0.7, c.len(1.1)), lineCap: .round))

            // Thick platform sole
            Path(roundedRect: soleBox, cornerRadius: c.len(2.8))
                .fill(bootSole)
            Path(roundedRect: soleBox, cornerRadius: c.len(2.8))
                .stroke(inkColor, lineWidth: inkW * 0.9)
        }
    }

    // MARK: - Hair & Hoodie

    private func backHairLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let shape: AnyShape = isFullBody
            ? AnyShape(NyxFullBackHairShape(viewport: viewport))
            : AnyShape(NyxBackHairShape(viewport: viewport))
        return ZStack {
            shape.fill(
                LinearGradient(
                    colors: [hairHighlight, hairBase, Color(red: 0.055, green: 0.039, blue: 0.082)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            shape.stroke(inkColor, lineWidth: inkW)
        }
    }

    private func hoodieLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        ZStack {
            NyxHoodBackShape(viewport: viewport)
                .fill(hoodieColor.hoodColor)
            NyxHoodBackShape(viewport: viewport)
                .stroke(inkColor, lineWidth: inkW)

            Path(c.box(x: 43, y: 80, w: 16, h: 20))
                .fill(skinShadow)

            NyxHoodieBodyShape(viewport: viewport)
                .fill(
                    LinearGradient(
                        colors: [hoodieColor.hoodColor, hoodieColor.bodyColor],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            NyxHoodieBodyShape(viewport: viewport)
                .stroke(inkColor, lineWidth: inkW)

            NyxHoodieCollarTrimShape(viewport: viewport)
                .stroke(hoodieColor.trimColor, style: StrokeStyle(lineWidth: c.len(2.6), lineCap: .round))

            if detailLevel == .full {
                Path { p in
                    p.move(to: c.pt(43, 103))
                    p.addLine(to: c.pt(43, 120))
                    p.move(to: c.pt(59, 103))
                    p.addLine(to: c.pt(59, 117))
                }
                .stroke(hoodieColor.accentColor, style: StrokeStyle(lineWidth: c.len(2.2), lineCap: .round))

                NyxCrescentMoonShape()
                    .fill(hoodieColor.accentColor)
                    .frame(width: c.len(18), height: c.len(18))
                    .position(c.pt(51, 134))
            }
        }
    }

    private func fullBodyHoodieLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        ZStack {
            // Hood bunched softly behind shoulders
            NyxHoodBackShape(viewport: viewport)
                .fill(hoodieColor.hoodColor)
            NyxHoodBackShape(viewport: viewport)
                .stroke(inkColor, lineWidth: inkW)

            // Neck with soft chin shadow
            Path(c.box(x: 43, y: 80, w: 16, h: 20))
                .fill(
                    LinearGradient(
                        colors: [skinShadow, skinBase],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            // Oversized hoodie tunic with smooth vertical cel-shading
            NyxOversizedHoodieTunicShape(viewport: viewport)
                .fill(
                    LinearGradient(
                        colors: [hoodieColor.hoodColor.opacity(0.96), hoodieColor.bodyColor, Color(red: 0.08, green: 0.06, blue: 0.13)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            // Soft fabric fold shadows along sides
            Path { p in
                p.move(to: c.pt(26, 118))
                p.addQuadCurve(to: c.pt(22, 160), control: c.pt(21, 139))
                p.move(to: c.pt(76, 118))
                p.addQuadCurve(to: c.pt(80, 160), control: c.pt(81, 139))
            }
            .stroke(Color.black.opacity(0.24), style: StrokeStyle(lineWidth: c.len(3.0), lineCap: .round))

            // Ribbed violet-tinted bottom hem band (Concept 1 look)
            Path { p in
                p.move(to: c.pt(16, 164.5))
                p.addQuadCurve(to: c.pt(86, 164.5), control: c.pt(51, 172.5))
            }
            .stroke(
                hoodieColor.trimColor.opacity(0.36),
                style: StrokeStyle(lineWidth: c.len(5.8), lineCap: .round)
            )
            NyxOversizedHoodieTunicShape(viewport: viewport)
                .stroke(inkColor, lineWidth: inkW)

            // Violet collar trim
            NyxHoodieCollarTrimShape(viewport: viewport)
                .stroke(hoodieColor.trimColor, style: StrokeStyle(lineWidth: c.len(2.6), lineCap: .round))

            // Lavender drawstrings with soft bead tips
            Path { p in
                p.move(to: c.pt(43, 102))
                p.addLine(to: c.pt(42.5, 117))
                p.move(to: c.pt(59, 102))
                p.addLine(to: c.pt(59.5, 114))
            }
            .stroke(hoodieColor.accentColor, style: StrokeStyle(lineWidth: c.len(2.1), lineCap: .round))
            Path { p in
                p.addEllipse(in: c.ellipse(cx: 42.5, cy: 117.5, rx: 1.5, ry: 1.5))
                p.addEllipse(in: c.ellipse(cx: 59.5, cy: 114.5, rx: 1.5, ry: 1.5))
            }
            .fill(hoodieColor.accentColor)

            // Chest crescent moon with soft glow
            NyxCrescentMoonShape()
                .fill(hoodieColor.accentColor)
                .frame(width: c.len(19), height: c.len(19))
                .position(c.pt(51, 129))
                .shadow(color: hoodieColor.trimColor.opacity(0.45), radius: c.len(3))

            // Kangaroo pocket with dark ink outline
            NyxKangarooPocketShape(viewport: viewport)
                .fill(hoodieColor.hoodColor.opacity(0.42))
            NyxKangarooPocketShape(viewport: viewport)
                .stroke(inkColor, lineWidth: inkW * 0.85)
        }
    }

    private func sleevesAndPropLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let sway = pose == .walking ? walkPhase * 10 : 0
        return Group {
            switch pose {
            case .standing, .walking:
                ZStack {
                    cozySleeve(c, x: 18, y: 129, angle: 13 - sway, inkW: inkW)
                    cozySleeve(c, x: 84, y: 129, angle: -13 - sway, inkW: inkW)
                }

            case .sitting:
                ZStack {
                    cozySleeve(c, x: 26, y: 141, angle: -26, inkW: inkW)
                    cozySleeve(c, x: 76, y: 141, angle: 26, inkW: inkW)
                }

            case .reading:
                ZStack {
                    readingBookLayer(c, inkW: inkW)
                    cozySleeve(c, x: 27, y: 139, angle: -38, inkW: inkW)
                    cozySleeve(c, x: 75, y: 139, angle: 38, inkW: inkW)
                }

            case .sleeping:
                ZStack {
                    cozySleeve(c, x: 29, y: 132, angle: -42, inkW: inkW)
                    cozySleeve(c, x: 72, y: 136, angle: 30, inkW: inkW)
                }
            }
        }
    }

    private func cozySleeve(_ c: NyxCoord, x: CGFloat, y: CGFloat, angle: Double, inkW: CGFloat) -> some View {
        let w = c.len(17.5)
        let h = c.len(43)
        return ZStack(alignment: .bottom) {
            // Soft warm porcelain hand peeking out
            Circle()
                .fill(skinBase)
                .frame(width: c.len(11), height: c.len(11))
                .overlay(Circle().stroke(inkColor, lineWidth: inkW * 0.85))
                .offset(y: c.len(4.5))

            // Sleeve body
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [hoodieColor.hoodColor, hoodieColor.bodyColor],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: w, height: h)
                .overlay(Capsule().stroke(inkColor, lineWidth: inkW))

            // Ribbed violet wrist cuff
            RoundedRectangle(cornerRadius: c.len(4), style: .continuous)
                .fill(hoodieColor.trimColor.opacity(0.32))
                .frame(width: w * 0.82, height: c.len(5.5))
                .overlay(
                    RoundedRectangle(cornerRadius: c.len(4), style: .continuous)
                        .stroke(inkColor, lineWidth: inkW * 0.7)
                )
                .offset(y: -c.len(1.2))
        }
        .rotationEffect(.degrees(angle))
        .position(c.pt(x, y))
    }

    private func readingBookLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let center = c.pt(51, 146)
        let w = c.len(44)
        let h = c.len(27)
        return ZStack {
            RoundedRectangle(cornerRadius: c.len(4.5), style: .continuous)
                .fill(Color(red: 0.27, green: 0.16, blue: 0.39))
                .frame(width: w, height: h)
                .overlay(
                    RoundedRectangle(cornerRadius: c.len(4.5), style: .continuous)
                        .stroke(inkColor, lineWidth: inkW * 0.85)
                )
            HStack(spacing: c.len(2.5)) {
                RoundedRectangle(cornerRadius: c.len(2))
                    .fill(Color(red: 0.98, green: 0.95, blue: 0.88))
                RoundedRectangle(cornerRadius: c.len(2))
                    .fill(Color(red: 0.94, green: 0.89, blue: 0.80))
            }
            .padding(c.len(3.2))
            .frame(width: w, height: h)
            Rectangle()
                .fill(hoodieColor.trimColor)
                .frame(width: c.len(2.6), height: h * 0.88)
        }
        .position(center)
        .shadow(color: .black.opacity(0.3), radius: c.len(3), y: c.len(2))
    }

    private func sideHairLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        ZStack {
            NyxSideHairShape(viewport: viewport)
                .fill(
                    LinearGradient(
                        colors: [hairHighlight, hairBase],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            NyxSideHairShape(viewport: viewport)
                .stroke(inkColor, lineWidth: inkW * 0.9)
        }
    }

    private func faceLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let faceOval = Path(ellipseIn: c.ellipse(cx: 51, cy: 58, rx: 32, ry: 29))
        return ZStack {
            faceOval.fill(
                LinearGradient(
                    colors: [skinBase, skinBase, skinShadow.opacity(0.55)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            // Soft cast shadow under bangs
            Path(ellipseIn: c.ellipse(cx: 51, cy: 43, rx: 28, ry: 9))
                .fill(skinShadow.opacity(0.36))
                .clipShape(faceOval)
            faceOval.stroke(inkColor, lineWidth: inkW)
        }
    }

    private func bangsLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        ZStack {
            NyxBangsShape(viewport: viewport)
                .fill(
                    LinearGradient(
                        colors: [hairHighlight, hairBase],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            // Glossy anime-style violet hair shine band across bangs
            Path { p in
                p.move(to: c.pt(26, 33))
                p.addQuadCurve(to: c.pt(46, 29), control: c.pt(36, 27))
                p.move(to: c.pt(55, 29))
                p.addQuadCurve(to: c.pt(68, 32), control: c.pt(62, 27))
            }
            .stroke(hairSheen.opacity(0.45), style: StrokeStyle(lineWidth: c.len(3.0), lineCap: .round))
            .clipShape(NyxBangsShape(viewport: viewport))

            NyxBangsShape(viewport: viewport)
                .stroke(inkColor, lineWidth: inkW * 0.95)
        }
    }

    // MARK: - Eyes (with gentle natural blink support)

    private func eyesLayer(_ c: NyxCoord) -> some View {
        ZStack {
            if isBlinking || expression == .asleep {
                closedEyes(c, relaxed: true)
            } else {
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
        let linerWidth = c.len(isCompact ? 3.8 : 2.9)
        let glintR = c.len((isCompact ? 2.1 : 1.5) * glintScale)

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
                lineWidth: c.len(isCompact ? 3.8 : 2.9),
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
        let opacity: Double = expression == .blushing ? 0.90 : (isCompact ? 0.55 : 0.65)
        let rx: CGFloat = expression == .blushing ? 8.0 : 6.2
        let ry: CGFloat = expression == .blushing ? 4.2 : 3.2
        return Path { p in
            p.addEllipse(in: c.ellipse(cx: 29, cy: 69, rx: rx, ry: ry))
            p.addEllipse(in: c.ellipse(cx: 73, cy: 69, rx: rx, ry: ry))
        }
        .fill(blushPink.opacity(opacity))
    }

    private func mouthLayer(_ c: NyxCoord) -> some View {
        let strokeW = c.len(isCompact ? 3.3 : 2.5)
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

    private func chokerLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        ZStack {
            Path { p in
                p.move(to: c.pt(42.5, 89))
                p.addQuadCurve(to: c.pt(59.5, 89), control: c.pt(51, 94))
            }
            .stroke(chokerDark, style: StrokeStyle(lineWidth: c.len(4.2), lineCap: .round))

            NyxCrescentMoonShape()
                .fill(chokerMoon)
                .overlay(NyxCrescentMoonShape().stroke(inkColor, lineWidth: inkW * 0.45))
                .frame(width: c.len(8.5), height: c.len(8.5))
                .position(c.pt(51, 94.2))
        }
    }

    private func hairClipLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let size: CGFloat = isCompact ? 18.5 : 16.5
        return NyxCrescentMoonShape()
            .fill(moonGold)
            .overlay(NyxCrescentMoonShape().stroke(inkColor, lineWidth: inkW * 0.55))
            .frame(width: c.len(size), height: c.len(size))
            .position(c.pt(71.5, 31.0))
            .shadow(color: moonGold.opacity(showFineDetails ? 0.35 : 0), radius: c.len(3))
    }

    // MARK: - Accessories

    @ViewBuilder
    private func accessoryLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        switch accessory {
        case .none:
            EmptyView()
        case .headphones:
            headphonesLayer(c, inkW: inkW)
        case .hardHat:
            hardHatLayer(c, inkW: inkW)
        case .clock:
            clockLayer(c, inkW: inkW)
        }
    }

    private func headphonesLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let bandColor = Color(red: 0.72, green: 0.68, blue: 0.98)
        let cupOuter = Color(red: 0.77, green: 0.71, blue: 1.00)
        let cupGlow = Color(red: 0.56, green: 0.95, blue: 0.90)

        return ZStack {
            NyxHeadphonesBandShape(viewport: viewport)
                .stroke(inkColor, style: StrokeStyle(lineWidth: c.len(isCompact ? 8.2 : 7.0), lineCap: .round))
            NyxHeadphonesBandShape(viewport: viewport)
                .stroke(bandColor, style: StrokeStyle(lineWidth: c.len(isCompact ? 5.6 : 4.5), lineCap: .round))

            Path(roundedRect: c.box(x: 11.5, y: 49, w: 12.5, h: 24), cornerRadius: c.len(6))
                .fill(cupOuter)
                .overlay(Path(roundedRect: c.box(x: 11.5, y: 49, w: 12.5, h: 24), cornerRadius: c.len(6)).stroke(inkColor, lineWidth: inkW * 0.9))
            Path(roundedRect: c.box(x: 78, y: 49, w: 12.5, h: 24), cornerRadius: c.len(6))
                .fill(cupOuter)
                .overlay(Path(roundedRect: c.box(x: 78, y: 49, w: 12.5, h: 24), cornerRadius: c.len(6)).stroke(inkColor, lineWidth: inkW * 0.9))

            if !isCompact {
                Path(roundedRect: c.box(x: 14, y: 53, w: 5.5, h: 16), cornerRadius: c.len(2.8))
                    .fill(cupGlow.opacity(0.75))
                Path(roundedRect: c.box(x: 82.5, y: 53, w: 5.5, h: 16), cornerRadius: c.len(2.8))
                    .fill(cupGlow.opacity(0.75))
            }
        }
    }

    private func hardHatLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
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
            NyxHardHatDomeShape(viewport: viewport)
                .stroke(inkColor, lineWidth: inkW)

            Path(roundedRect: c.box(x: 47, y: 11, w: 8, h: 22), cornerRadius: c.len(3.5))
                .fill(hatHighlight.opacity(0.65))
                .overlay(Path(roundedRect: c.box(x: 47, y: 11, w: 8, h: 22), cornerRadius: c.len(3.5)).stroke(inkColor, lineWidth: inkW * 0.6))

            NyxHardHatBrimShape(viewport: viewport)
                .fill(hatAmber)
            NyxHardHatBrimShape(viewport: viewport)
                .stroke(inkColor, lineWidth: inkW)
        }
    }

    private func clockLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let clockCenter = isCompact ? c.pt(76, 75) : (isFullBody ? c.pt(83, 144) : c.pt(76, 118))
        let r = c.len(isCompact ? 11.5 : (isFullBody ? 13.5 : 16.0))
        let clockDark = Color(red: 0.220, green: 0.165, blue: 0.360)
        let clockFace = Color(red: 0.985, green: 0.960, blue: 0.900)

        return ZStack {
            Circle()
                .fill(moonGold)
                .frame(width: r * 0.56, height: r * 0.56)
                .overlay(Circle().stroke(inkColor, lineWidth: inkW * 0.6))
                .offset(x: -r * 0.68, y: -r * 0.78)
            Circle()
                .fill(moonGold)
                .frame(width: r * 0.56, height: r * 0.56)
                .overlay(Circle().stroke(inkColor, lineWidth: inkW * 0.6))
                .offset(x: r * 0.68, y: -r * 0.78)

            Circle()
                .fill(clockDark)
                .frame(width: r * 2.0, height: r * 2.0)
                .overlay(Circle().stroke(moonGold, lineWidth: max(1.2, r * 0.16)))
                .overlay(Circle().stroke(inkColor, lineWidth: inkW * 0.7))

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
            .stroke(inkColor, style: StrokeStyle(lineWidth: max(1.0, r * 0.14), lineCap: .round))
            .frame(width: r * 2, height: r * 2)
        }
        .position(clockCenter)
    }
}
