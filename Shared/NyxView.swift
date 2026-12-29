import SwiftUI

/// Detailed anime-proportioned, ink-outlined, cel-shaded SwiftUI character view matching the
/// upgraded Nyx concept sheet. Parts layer cleanly across 9 outfits (4 everyday + 5 holiday),
/// 5 poses, 8 expressions, and 4 detail levels (fullBody in Her Room down to 30pt Island).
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

    private var viewport: CGRect { NyxViewport.forDetail(detailLevel) }
    private var isFullBody: Bool { detailLevel == .fullBody }
    private var showBody: Bool { detailLevel != .compact }
    private var showChoker: Bool { detailLevel != .compact }
    private var showFineDetails: Bool { detailLevel != .compact }
    private var isCompact: Bool { detailLevel == .compact }

    private let inkColor = Color(red: 0.075, green: 0.052, blue: 0.118)       // #130d1e
    private let hairBase = Color(red: 0.086, green: 0.067, blue: 0.129)       // #161121
    private let hairHighlight = Color(red: 0.196, green: 0.153, blue: 0.275)  // #322746
    private let hairSheen = Color(red: 0.502, green: 0.408, blue: 0.722)      // violet strand sheen
    private let skinBase = Color(red: 0.992, green: 0.914, blue: 0.882)       // #fde9e1
    private let skinShadow = Color(red: 0.910, green: 0.745, blue: 0.690)     // #e8beb0
    private let irisDeep = Color(red: 0.294, green: 0.145, blue: 0.620)
    private let irisViolet = Color(red: 0.510, green: 0.298, blue: 0.925)
    private let irisBright = Color(red: 0.808, green: 0.663, blue: 1.000)
    private let linerDark = Color(red: 0.078, green: 0.047, blue: 0.133)
    private let browViolet = Color(red: 0.340, green: 0.255, blue: 0.470)
    private let blushPink = Color(red: 0.953, green: 0.640, blue: 0.706)
    private let lipWine = Color(red: 0.490, green: 0.195, blue: 0.310)
    private let chokerDark = Color(red: 0.090, green: 0.063, blue: 0.122)
    private let chokerMoon = Color(red: 0.918, green: 0.902, blue: 0.969)
    private let moonGold = Color(red: 1.000, green: 0.878, blue: 0.541)
    private let sockDark = Color(red: 0.110, green: 0.082, blue: 0.165)
    private let sockStripe = Color(red: 0.286, green: 0.212, blue: 0.416)
    private let bootBlack = Color(red: 0.086, green: 0.067, blue: 0.122)
    private let bootSole = Color(red: 0.196, green: 0.161, blue: 0.271)

    public var body: some View {
        GeometryReader { geo in
            let rect = CGRect(origin: .zero, size: geo.size)
            let c = NyxCoord(rect: rect, viewport: viewport)
            let inkW = max(0.75, c.len(isCompact ? 1.7 : 1.85))
            let bodyDrop: CGFloat = (isFullBody && (pose == .sitting || pose == .reading)) ? c.len(18) : 0
            let sleepTilt: Double = (isFullBody && pose == .sleeping) ? -10 : 0

            ZStack {
                if isFullBody {
                    groundShadowLayer(c)
                    if pose == .sitting || pose == .reading || pose == .sleeping {
                        floorCushionLayer(c, inkW: inkW)
                    }
                }

                ZStack {
                    backHairLayer(c, inkW: inkW)
                    if isFullBody {
                        legsAndBootsLayer(c, inkW: inkW)
                        fullBodyOutfitLayer(c, inkW: inkW)
                    } else if showBody {
                        portraitOutfitLayer(c, inkW: inkW)
                    }
                    sideHairLayer(c, inkW: inkW)
                    faceLayer(c, inkW: inkW)
                    bangsLayer(c, inkW: inkW)
                    eyesLayer(c)
                    if showFineDetails {
                        noseLayer(c)
                    }
                    if showFineDetails || expression == .blushing {
                        blushLayer(c)
                    }
                    if expression == .worried && showFineDetails {
                        sweatDropLayer(c, inkW: inkW)
                    }
                    mouthLayer(c)
                    if showChoker {
                        chokerLayer(c, inkW: inkW)
                    }
                    if accessory != .hardHat {
                        hairClipLayer(c, inkW: inkW)
                        holidayHeadgearLayer(c, inkW: inkW)
                    }
                    if isFullBody {
                        sleevesAndPropLayer(c, inkW: inkW)
                    }
                    accessoryLayer(c, inkW: inkW)
                }
                .offset(y: bodyDrop)
                .rotationEffect(.degrees(sleepTilt + Double(moodSway)), anchor: .bottom)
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
        parts.append("wearing \(outfit.displayName.lowercased())")
        if accessory != .none {
            parts.append("with \(accessory.displayName.lowercased())")
        }
        return parts.joined(separator: ", ")
    }

    // MARK: - Ground Shadow & Floor Cushion

    private func groundShadowLayer(_ c: NyxCoord) -> some View {
        let shadowWidth: CGFloat = (pose == .sitting || pose == .reading || pose == .sleeping) ? 94 : 68
        let shadowY: CGFloat = (pose == .sitting || pose == .reading || pose == .sleeping) ? 242 : 258
        return Path(ellipseIn: c.ellipse(cx: 51, cy: shadowY, rx: shadowWidth * 0.5, ry: 7.5))
            .fill(
                RadialGradient(
                    colors: [Color.black.opacity(0.38), Color.black.opacity(0.0)],
                    center: .center,
                    startRadius: 2,
                    endRadius: c.len(shadowWidth * 0.5)
                )
            )
    }

    private func floorCushionLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let outer = Path(ellipseIn: c.ellipse(cx: 51, cy: 224, rx: 42, ry: 17))
        let top = Path(ellipseIn: c.ellipse(cx: 51, cy: 220, rx: 35, ry: 12))
        return ZStack {
            outer.fill(
                LinearGradient(
                    colors: [Color(red: 0.36, green: 0.27, blue: 0.52), Color(red: 0.22, green: 0.16, blue: 0.35)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            top.fill(Color(red: 0.44, green: 0.34, blue: 0.62).opacity(0.55))
            outer.stroke(inkColor, lineWidth: inkW * 0.9)
        }
    }

    // MARK: - Slim Anime Legs, Thigh-High Striped Socks & Laced Combat Boots

    private func legsAndBootsLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let stride = pose == .walking ? walkPhase : 0

        return Group {
            switch pose {
            case .sitting, .reading:
                ZStack {
                    // Crossed/tucked striped thigh-highs on cushion
                    let leftLeg = c.box(x: 22, y: 186, w: 32, h: 15)
                    let rightLeg = c.box(x: 48, y: 186, w: 32, h: 15)
                    Path(roundedRect: leftLeg, cornerRadius: c.len(7))
                        .fill(sockDark)
                        .overlay(Path(roundedRect: leftLeg, cornerRadius: c.len(7)).stroke(inkColor, lineWidth: inkW))
                    Path(roundedRect: rightLeg, cornerRadius: c.len(7))
                        .fill(sockDark)
                        .overlay(Path(roundedRect: rightLeg, cornerRadius: c.len(7)).stroke(inkColor, lineWidth: inkW))
                    lacedBoot(c, x: 18, y: 188, w: 23, h: 20, inkW: inkW)
                    lacedBoot(c, x: 61, y: 188, w: 23, h: 20, inkW: inkW)
                }

            case .sleeping:
                ZStack {
                    let legRect = c.box(x: 34, y: 180, w: 50, h: 16)
                    Path(roundedRect: legRect, cornerRadius: c.len(8))
                        .fill(sockDark)
                        .overlay(Path(roundedRect: legRect, cornerRadius: c.len(8)).stroke(inkColor, lineWidth: inkW))
                    lacedBoot(c, x: 68, y: 180, w: 21, h: 18, inkW: inkW)
                }

            case .standing, .walking:
                let leftLift: CGFloat = max(0, stride) * 8.0
                let rightLift: CGFloat = max(0, -stride) * 8.0
                let leftSwing: CGFloat = stride * 5.0
                let rightSwing: CGFloat = -stride * 5.0

                ZStack {
                    singleLegAndBoot(c, centerX: 40 + leftSwing, topY: 170, lift: leftLift, footDir: -1, inkW: inkW)
                    singleLegAndBoot(c, centerX: 62 + rightSwing, topY: 170, lift: rightLift, footDir: 1, inkW: inkW)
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
        let bottomY = 236 - lift
        let legH = max(36, bottomY - topY)
        let bootX = centerX - (footDir < 0 ? 11.5 : 8.5)

        switch outfit {
        case .moonPajamas:
            let legBox = c.box(x: centerX - 7.8, y: topY - 8, w: 15.6, h: legH + 8)
            return AnyView(
                ZStack {
                    Path(roundedRect: legBox, cornerRadius: c.len(5.5))
                        .fill(LinearGradient(colors: [Color(red: 0.16, green: 0.15, blue: 0.34), Color(red: 0.11, green: 0.10, blue: 0.24)], startPoint: .top, endPoint: .bottom))
                    ZStack {
                        Circle().fill(moonGold.opacity(0.85)).frame(width: c.len(2.4), height: c.len(2.4)).position(c.pt(centerX - 3, topY + 18))
                        NyxCrescentMoonShape().fill(moonGold.opacity(0.82)).frame(width: c.len(5.2), height: c.len(5.2)).position(c.pt(centerX + 2.5, topY + 42))
                    }
                    .clipShape(Path(roundedRect: legBox, cornerRadius: c.len(5.5)))
                    Path(roundedRect: legBox, cornerRadius: c.len(5.5)).stroke(inkColor, lineWidth: inkW)
                    plushSlipper(c, x: bootX - 0.5, y: bottomY - 2, w: 22, h: 15, inkW: inkW)
                }
            )

        case .blackDress, .birthday, .halloween, .newYear:
            let legBox = c.box(x: centerX - 6.0, y: topY, w: 12.0, h: legH)
            return AnyView(
                ZStack {
                    Path(roundedRect: legBox, cornerRadius: c.len(4.5))
                        .fill(Color(red: 0.125, green: 0.098, blue: 0.175))
                    Path(roundedRect: legBox, cornerRadius: c.len(4.5))
                        .stroke(inkColor, lineWidth: inkW)
                    Path(c.box(x: centerX - 5.5, y: topY + 5, w: 11, h: 7))
                        .fill(Color.black.opacity(0.26))
                    tallGothicBoot(c, x: bootX, y: bottomY - 18, w: 20, h: 35, inkW: inkW)
                }
            )

        case .hanukkah:
            return AnyView(stripedThighHighLeg(
                c, centerX: centerX, topY: topY, bottomY: bottomY, bootX: bootX,
                sockBase: Color(red: 0.11, green: 0.17, blue: 0.34),
                stripeColor: Color(red: 0.62, green: 0.78, blue: 0.98),
                inkW: inkW
            ))

        case .purim:
            return AnyView(stripedThighHighLeg(
                c, centerX: centerX, topY: topY, bottomY: bottomY, bootX: bootX,
                sockBase: Color(red: 0.18, green: 0.10, blue: 0.30),
                stripeColor: Color(red: 0.92, green: 0.74, blue: 0.32),
                inkW: inkW
            ))

        case .hoodie, .bandShirt:
            return AnyView(stripedThighHighLeg(
                c, centerX: centerX, topY: topY, bottomY: bottomY, bootX: bootX,
                sockBase: sockDark,
                stripeColor: sockStripe,
                inkW: inkW
            ))
        }
    }

    private func stripedThighHighLeg(
        _ c: NyxCoord,
        centerX: CGFloat,
        topY: CGFloat,
        bottomY: CGFloat,
        bootX: CGFloat,
        sockBase: Color,
        stripeColor: Color,
        inkW: CGFloat
    ) -> some View {
        let thighBox = c.box(x: centerX - 6.3, y: topY, w: 12.6, h: 24)
        let sockTopY = topY + 20
        let sockH = max(24, bottomY - sockTopY)
        let sockBox = c.box(x: centerX - 6.0, y: sockTopY, w: 12.0, h: sockH)

        return ZStack {
            // Bare upper thigh peek beneath hoodie/skirt hem
            Path(roundedRect: thighBox, cornerRadius: c.len(4.5))
                .fill(LinearGradient(colors: [skinShadow, skinBase], startPoint: .top, endPoint: .bottom))
                .overlay(Path(roundedRect: thighBox, cornerRadius: c.len(4.5)).stroke(inkColor, lineWidth: inkW * 0.9))

            // Striped thigh-high sock
            Path(roundedRect: sockBox, cornerRadius: c.len(4.2))
                .fill(sockBase)
            ZStack {
                ForEach(0..<6, id: \.self) { idx in
                    let sy = sockTopY + 5 + CGFloat(idx) * 8.0
                    if sy + 3.2 < bottomY - 2 {
                        Path(c.box(x: centerX - 6.5, y: sy, w: 13.0, h: 3.6))
                            .fill(stripeColor.opacity(0.92))
                    }
                }
            }
            .clipShape(Path(roundedRect: sockBox, cornerRadius: c.len(4.2)))
            Path(roundedRect: sockBox, cornerRadius: c.len(4.2))
                .stroke(inkColor, lineWidth: inkW)

            // Laced combat boot
            lacedBoot(c, x: bootX, y: bottomY - 12, w: 20.5, h: 29, inkW: inkW)
        }
    }

    private func tallGothicBoot(_ c: NyxCoord, x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, inkW: CGFloat) -> some View {
        let shaftBox = c.box(x: x + 2.5, y: y, w: w - 5, h: h - 10)
        let upperBox = c.box(x: x, y: y + h - 16, w: w, h: 12.0)
        let soleBox = c.box(x: x - 0.5, y: y + h - 5.5, w: w + 1, h: 6.0)
        return ZStack {
            Path(roundedRect: shaftBox, cornerRadius: c.len(3.5))
                .fill(bootBlack)
                .overlay(Path(roundedRect: shaftBox, cornerRadius: c.len(3.5)).stroke(inkColor, lineWidth: inkW * 0.9))
            Path(c.box(x: x + 2.5, y: y + 5.0, w: w - 5, h: 2.2))
                .fill(chokerMoon.opacity(0.75))
            Path(roundedRect: upperBox, cornerRadius: c.len(5.5))
                .fill(LinearGradient(colors: [Color(red: 0.16, green: 0.13, blue: 0.22), bootBlack], startPoint: .top, endPoint: .bottom))
                .overlay(Path(roundedRect: upperBox, cornerRadius: c.len(5.5)).stroke(inkColor, lineWidth: inkW))
            Path(roundedRect: soleBox, cornerRadius: c.len(2.5))
                .fill(bootSole)
                .overlay(Path(roundedRect: soleBox, cornerRadius: c.len(2.5)).stroke(inkColor, lineWidth: inkW * 0.9))
        }
    }

    private func plushSlipper(_ c: NyxCoord, x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, inkW: CGFloat) -> some View {
        let box = c.box(x: x, y: y, w: w, h: h)
        return ZStack {
            Path(roundedRect: box, cornerRadius: c.len(7.5))
                .fill(LinearGradient(colors: [Color(red: 0.58, green: 0.49, blue: 0.84), Color(red: 0.42, green: 0.34, blue: 0.67)], startPoint: .top, endPoint: .bottom))
                .overlay(Path(roundedRect: box, cornerRadius: c.len(7.5)).stroke(inkColor, lineWidth: inkW * 0.9))
            NyxCrescentMoonShape()
                .fill(moonGold)
                .frame(width: c.len(6.5), height: c.len(6.5))
                .position(c.pt(x + w * 0.5, y + h * 0.48))
        }
    }

    private func lacedBoot(_ c: NyxCoord, x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, inkW: CGFloat) -> some View {
        let shaftBox = c.box(x: x + 2.8, y: y, w: w - 5.6, h: max(10, h - 10))
        let upperBox = c.box(x: x, y: y + h - 14.5, w: w, h: 10.5)
        let soleBox = c.box(x: x - 0.5, y: y + h - 5.2, w: w + 1, h: 5.5)

        return ZStack {
            Path(roundedRect: shaftBox, cornerRadius: c.len(3.0))
                .fill(bootBlack)
                .overlay(Path(roundedRect: shaftBox, cornerRadius: c.len(3.0)).stroke(inkColor, lineWidth: inkW * 0.9))
            Path(roundedRect: upperBox, cornerRadius: c.len(5.2))
                .fill(LinearGradient(colors: [Color(red: 0.16, green: 0.13, blue: 0.22), bootBlack], startPoint: .top, endPoint: .bottom))
                .overlay(Path(roundedRect: upperBox, cornerRadius: c.len(5.2)).stroke(inkColor, lineWidth: inkW))
            Path { p in
                let mid = x + w * 0.5
                for offset in [3.5, 7.5, 11.5] {
                    if offset < h - 9 {
                        p.move(to: c.pt(mid - 3.0, y + offset))
                        p.addLine(to: c.pt(mid + 3.0, y + offset + 2.2))
                        p.move(to: c.pt(mid + 3.0, y + offset))
                        p.addLine(to: c.pt(mid - 3.0, y + offset + 2.2))
                    }
                }
            }
            .stroke(Color.white.opacity(0.36), style: StrokeStyle(lineWidth: max(0.6, c.len(0.95)), lineCap: .round))
            Path(roundedRect: soleBox, cornerRadius: c.len(2.4))
                .fill(bootSole)
                .overlay(Path(roundedRect: soleBox, cornerRadius: c.len(2.4)).stroke(inkColor, lineWidth: inkW * 0.9))
        }
    }

    // MARK: - Hair & Bust/Portrait Outfits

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
            // Subtle vertical strand lines for anime hair depth
            if showFineDetails {
                Path { p in
                    p.move(to: c.pt(22, 66)); p.addQuadCurve(to: c.pt(18, isFullBody ? 168 : 140), control: c.pt(16, 116))
                    p.move(to: c.pt(80, 66)); p.addQuadCurve(to: c.pt(84, isFullBody ? 168 : 140), control: c.pt(86, 116))
                }
                .stroke(hairSheen.opacity(0.28), style: StrokeStyle(lineWidth: c.len(1.4), lineCap: .round))
                .clipShape(shape)
            }
            shape.stroke(inkColor, lineWidth: inkW)
        }
    }

    private func portraitOutfitLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let bodyColors: (top: Color, bottom: Color, trim: Color, accent: Color) = switch outfit {
        case .hoodie: (hoodieColor.hoodColor, hoodieColor.bodyColor, hoodieColor.trimColor, hoodieColor.accentColor)
        case .blackDress: (Color(red: 0.145, green: 0.114, blue: 0.212), Color(red: 0.067, green: 0.047, blue: 0.106), Color(red: 0.78, green: 0.71, blue: 0.96), chokerMoon)
        case .bandShirt: (Color(red: 0.18, green: 0.17, blue: 0.22), Color(red: 0.11, green: 0.10, blue: 0.14), Color(red: 0.34, green: 0.30, blue: 0.44), Color(red: 0.78, green: 0.66, blue: 1.0))
        case .moonPajamas: (Color(red: 0.18, green: 0.16, blue: 0.36), Color(red: 0.12, green: 0.11, blue: 0.27), Color(red: 0.74, green: 0.68, blue: 0.98), moonGold)
        case .birthday: (Color(red: 0.28, green: 0.12, blue: 0.28), Color(red: 0.15, green: 0.07, blue: 0.18), moonGold, moonGold)
        case .halloween: (Color(red: 0.14, green: 0.09, blue: 0.20), Color(red: 0.07, green: 0.05, blue: 0.11), Color(red: 0.98, green: 0.56, blue: 0.22), Color(red: 1.0, green: 0.74, blue: 0.32))
        case .purim: (Color(red: 0.29, green: 0.14, blue: 0.45), Color(red: 0.16, green: 0.08, blue: 0.26), moonGold, moonGold)
        case .hanukkah: (Color(red: 0.13, green: 0.22, blue: 0.45), Color(red: 0.08, green: 0.14, blue: 0.30), Color(red: 0.78, green: 0.88, blue: 1.0), moonGold)
        case .newYear: (Color(red: 0.11, green: 0.13, blue: 0.28), Color(red: 0.07, green: 0.08, blue: 0.18), Color(red: 0.98, green: 0.88, blue: 0.58), moonGold)
        }

        return ZStack {
            if outfit == .hoodie {
                NyxHoodBackShape(viewport: viewport)
                    .fill(bodyColors.top)
                NyxHoodBackShape(viewport: viewport)
                    .stroke(inkColor, lineWidth: inkW)
            }

            Path(c.box(x: 44, y: 80, w: 14, h: 20))
                .fill(LinearGradient(colors: [skinShadow, skinBase], startPoint: .top, endPoint: .bottom))

            NyxHoodieBodyShape(viewport: viewport)
                .fill(LinearGradient(colors: [bodyColors.top, bodyColors.bottom], startPoint: .top, endPoint: .bottom))
            NyxHoodieBodyShape(viewport: viewport)
                .stroke(inkColor, lineWidth: inkW)

            NyxHoodieCollarTrimShape(viewport: viewport)
                .stroke(bodyColors.trim, style: StrokeStyle(lineWidth: c.len(2.6), lineCap: .round))

            if detailLevel == .full {
                if outfit == .hoodie {
                    Path { p in
                        p.move(to: c.pt(43, 103)); p.addLine(to: c.pt(43, 121))
                        p.move(to: c.pt(59, 103)); p.addLine(to: c.pt(59, 118))
                    }
                    .stroke(bodyColors.accent, style: StrokeStyle(lineWidth: c.len(2.0), lineCap: .round))
                }
                NyxCrescentMoonShape()
                    .fill(bodyColors.accent)
                    .frame(width: c.len(17), height: c.len(17))
                    .position(c.pt(51, 134))
            }
        }
    }

    @ViewBuilder
    private func fullBodyOutfitLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        switch outfit {
        case .hoodie: fullBodyHoodieLayer(c, inkW: inkW)
        case .blackDress: fullBodyBlackDressLayer(c, inkW: inkW)
        case .bandShirt: fullBodyBandShirtLayer(c, inkW: inkW)
        case .moonPajamas: fullBodyMoonPajamasLayer(c, inkW: inkW)
        case .birthday: fullBodyBirthdayLayer(c, inkW: inkW)
        case .halloween: fullBodyHalloweenLayer(c, inkW: inkW)
        case .purim: fullBodyPurimLayer(c, inkW: inkW)
        case .hanukkah: fullBodyHanukkahLayer(c, inkW: inkW)
        case .newYear: fullBodyNewYearLayer(c, inkW: inkW)
        }
    }

    // MARK: - Everyday Full-Body Outfits

    private func fullBodyHoodieLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        ZStack {
            NyxHoodBackShape(viewport: viewport)
                .fill(hoodieColor.hoodColor)
                .overlay(NyxHoodBackShape(viewport: viewport).stroke(inkColor, lineWidth: inkW))
            Path(c.box(x: 44, y: 80, w: 14, h: 20))
                .fill(LinearGradient(colors: [skinShadow, skinBase], startPoint: .top, endPoint: .bottom))

            NyxOversizedHoodieTunicShape(viewport: viewport)
                .fill(LinearGradient(colors: [hoodieColor.hoodColor, hoodieColor.bodyColor, Color(red: 0.08, green: 0.06, blue: 0.13)], startPoint: .top, endPoint: .bottom))

            // Fabric fold shadows
            Path { p in
                p.move(to: c.pt(31, 120)); p.addQuadCurve(to: c.pt(28, 165), control: c.pt(27, 144))
                p.move(to: c.pt(71, 120)); p.addQuadCurve(to: c.pt(74, 165), control: c.pt(75, 144))
            }
            .stroke(Color.black.opacity(0.24), style: StrokeStyle(lineWidth: c.len(2.4), lineCap: .round))

            // Ribbed bottom hem
            Path { p in
                p.move(to: c.pt(23, 171)); p.addQuadCurve(to: c.pt(79, 171), control: c.pt(51, 178))
            }
            .stroke(hoodieColor.trimColor.opacity(0.32), style: StrokeStyle(lineWidth: c.len(5.0), lineCap: .round))
            NyxOversizedHoodieTunicShape(viewport: viewport).stroke(inkColor, lineWidth: inkW)

            NyxHoodieCollarTrimShape(viewport: viewport)
                .stroke(hoodieColor.trimColor, style: StrokeStyle(lineWidth: c.len(2.4), lineCap: .round))
            Path { p in
                p.move(to: c.pt(43, 102)); p.addLine(to: c.pt(42.5, 118))
                p.move(to: c.pt(59, 102)); p.addLine(to: c.pt(59.5, 115))
            }
            .stroke(hoodieColor.accentColor, style: StrokeStyle(lineWidth: c.len(1.9), lineCap: .round))

            NyxCrescentMoonShape()
                .fill(hoodieColor.accentColor)
                .frame(width: c.len(18), height: c.len(18))
                .position(c.pt(51, 130))
                .shadow(color: hoodieColor.trimColor.opacity(0.45), radius: c.len(3))

            NyxKangarooPocketShape(viewport: viewport)
                .fill(hoodieColor.hoodColor.opacity(0.42))
                .overlay(NyxKangarooPocketShape(viewport: viewport).stroke(inkColor, lineWidth: inkW * 0.85))
        }
    }

    private func fullBodyBlackDressLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let lace = Color(red: 0.78, green: 0.71, blue: 0.96)
        return ZStack {
            Path(c.box(x: 44, y: 80, w: 14, h: 20))
                .fill(LinearGradient(colors: [skinShadow, skinBase], startPoint: .top, endPoint: .bottom))
            NyxGothicDressShape(viewport: viewport)
                .fill(LinearGradient(colors: [Color(red: 0.145, green: 0.114, blue: 0.212), Color(red: 0.067, green: 0.047, blue: 0.106)], startPoint: .top, endPoint: .bottom))
            Path { p in
                p.move(to: c.pt(42, 134)); p.addLine(to: c.pt(32, 180))
                p.move(to: c.pt(51, 134)); p.addLine(to: c.pt(51, 183))
                p.move(to: c.pt(60, 134)); p.addLine(to: c.pt(70, 180))
            }
            .stroke(Color.black.opacity(0.32), style: StrokeStyle(lineWidth: c.len(2.0), lineCap: .round))
            Path { p in
                p.move(to: c.pt(18, 177)); p.addQuadCurve(to: c.pt(51, 181), control: c.pt(34, 184))
                p.addQuadCurve(to: c.pt(84, 177), control: c.pt(68, 184))
            }
            .stroke(lace.opacity(0.45), style: StrokeStyle(lineWidth: c.len(2.2), lineCap: .round, dash: [c.len(3), c.len(2)]))
            NyxGothicDressShape(viewport: viewport).stroke(inkColor, lineWidth: inkW)

            // Peter-Pan collar + waist sash
            Path { p in
                p.addEllipse(in: c.ellipse(cx: 43, cy: 101, rx: 8.2, ry: 4.2))
                p.addEllipse(in: c.ellipse(cx: 59, cy: 101, rx: 8.2, ry: 4.2))
            }
            .fill(lace.opacity(0.88))
            .overlay(
                Path { p in
                    p.addEllipse(in: c.ellipse(cx: 43, cy: 101, rx: 8.2, ry: 4.2))
                    p.addEllipse(in: c.ellipse(cx: 59, cy: 101, rx: 8.2, ry: 4.2))
                }.stroke(inkColor, lineWidth: inkW * 0.65)
            )
            Path(c.box(x: 36, y: 130, w: 30, h: 5.5))
                .fill(Color(red: 0.25, green: 0.19, blue: 0.39))
                .overlay(Path(c.box(x: 36, y: 130, w: 30, h: 5.5)).stroke(inkColor, lineWidth: inkW * 0.65))
            NyxCrescentMoonShape().fill(chokerMoon).frame(width: c.len(7.5), height: c.len(7.5)).position(c.pt(51, 132.7))
        }
    }

    private func fullBodyBandShirtLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let waveColor = Color(red: 0.62, green: 0.90, blue: 0.88)
        return ZStack {
            Path(c.box(x: 44, y: 80, w: 14, h: 20))
                .fill(LinearGradient(colors: [skinShadow, skinBase], startPoint: .top, endPoint: .bottom))
            NyxPleatedSkirtShape(viewport: viewport).fill(Color(red: 0.10, green: 0.08, blue: 0.15))
            Path { p in
                for x in [32.0, 41.5, 51.0, 60.5, 70.0] {
                    p.move(to: c.pt(x, 154)); p.addLine(to: c.pt(x + (x - 51.0) * 0.18, 181))
                }
            }
            .stroke(Color.black.opacity(0.38), lineWidth: c.len(1.7))
            NyxPleatedSkirtShape(viewport: viewport).stroke(inkColor, lineWidth: inkW)

            NyxBandShirtShape(viewport: viewport)
                .fill(LinearGradient(colors: [Color(red: 0.18, green: 0.17, blue: 0.22), Color(red: 0.11, green: 0.10, blue: 0.14)], startPoint: .top, endPoint: .bottom))
                .overlay(NyxBandShirtShape(viewport: viewport).stroke(inkColor, lineWidth: inkW))
            Path { p in
                p.move(to: c.pt(40, 98)); p.addQuadCurve(to: c.pt(62, 98), control: c.pt(51, 106))
            }
            .stroke(Color(red: 0.34, green: 0.30, blue: 0.44), style: StrokeStyle(lineWidth: c.len(2.4), lineCap: .round))

            NyxCrescentMoonShape().fill(Color(red: 0.78, green: 0.66, blue: 1.0)).frame(width: c.len(15), height: c.len(15)).position(c.pt(51, 123))
            Path { p in
                p.move(to: c.pt(34, 139)); p.addLine(to: c.pt(39, 139)); p.addLine(to: c.pt(42, 133))
                p.addLine(to: c.pt(46, 145)); p.addLine(to: c.pt(50, 131)); p.addLine(to: c.pt(54, 146))
                p.addLine(to: c.pt(58, 135)); p.addLine(to: c.pt(62, 141)); p.addLine(to: c.pt(68, 139))
            }
            .stroke(waveColor, style: StrokeStyle(lineWidth: c.len(2.0), lineCap: .round, lineJoin: .round))
        }
    }

    private func fullBodyMoonPajamasLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let pjTop = Color(red: 0.18, green: 0.16, blue: 0.36)
        let pjBottom = Color(red: 0.12, green: 0.11, blue: 0.27)
        let piping = Color(red: 0.74, green: 0.68, blue: 0.98)
        return ZStack {
            Path(c.box(x: 44, y: 80, w: 14, h: 20))
                .fill(LinearGradient(colors: [skinShadow, skinBase], startPoint: .top, endPoint: .bottom))
            Path(roundedRect: c.box(x: 27, y: 158, w: 48, h: 16), cornerRadius: c.len(6))
                .fill(pjBottom)
                .overlay(Path(roundedRect: c.box(x: 27, y: 158, w: 48, h: 16), cornerRadius: c.len(6)).stroke(inkColor, lineWidth: inkW))
            NyxPajamaTopShape(viewport: viewport)
                .fill(LinearGradient(colors: [pjTop, pjBottom], startPoint: .top, endPoint: .bottom))
            ZStack {
                NyxCrescentMoonShape().fill(moonGold.opacity(0.85)).frame(width: c.len(7.5), height: c.len(7.5)).position(c.pt(37, 124))
                NyxCrescentMoonShape().fill(moonGold.opacity(0.82)).frame(width: c.len(6.5), height: c.len(6.5)).position(c.pt(65, 137))
                NyxCrescentMoonShape().fill(moonGold.opacity(0.80)).frame(width: c.len(6.5), height: c.len(6.5)).position(c.pt(39, 150))
                ForEach(Array([(63.0, 120.0), (42.0, 138.0), (61.0, 154.0), (32.0, 136.0)].enumerated()), id: \.offset) { _, s in
                    Circle().fill(moonGold.opacity(0.9)).frame(width: c.len(2.4), height: c.len(2.4)).position(c.pt(s.0, s.1))
                }
            }
            .clipShape(NyxPajamaTopShape(viewport: viewport))
            NyxPajamaTopShape(viewport: viewport).stroke(inkColor, lineWidth: inkW)
            Path { p in
                p.move(to: c.pt(42, 97)); p.addLine(to: c.pt(51, 107)); p.addLine(to: c.pt(60, 97))
                p.move(to: c.pt(51, 107)); p.addLine(to: c.pt(51, 165))
            }
            .stroke(piping, style: StrokeStyle(lineWidth: c.len(1.8), lineCap: .round))
            ForEach([118.0, 131.0, 144.0, 157.0], id: \.self) { by in
                Circle().fill(moonGold).frame(width: c.len(2.8), height: c.len(2.8)).position(c.pt(51, by))
            }
        }
    }

    // MARK: - 5 Holiday Full-Body Outfits

    private func fullBodyBirthdayLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        ZStack {
            Path(c.box(x: 44, y: 80, w: 14, h: 20))
                .fill(LinearGradient(colors: [skinShadow, skinBase], startPoint: .top, endPoint: .bottom))
            NyxGothicDressShape(viewport: viewport)
                .fill(LinearGradient(colors: [Color(red: 0.30, green: 0.13, blue: 0.31), Color(red: 0.16, green: 0.06, blue: 0.19)], startPoint: .top, endPoint: .bottom))
            // Gold celebratory stars on velvet dress
            ZStack {
                ForEach(Array([(35.0, 148.0), (67.0, 154.0), (47.0, 166.0), (62.0, 170.0), (29.0, 168.0)].enumerated()), id: \.offset) { _, s in
                    Image(systemName: "sparkle")
                        .font(.system(size: c.len(6.5), weight: .bold))
                        .foregroundStyle(moonGold.opacity(0.88))
                        .position(c.pt(s.0, s.1))
                }
            }
            .clipShape(NyxGothicDressShape(viewport: viewport))
            NyxGothicDressShape(viewport: viewport).stroke(inkColor, lineWidth: inkW)
            // Satin gold waist ribbon & bow
            Path(c.box(x: 35, y: 129.5, w: 32, h: 6.0))
                .fill(moonGold)
                .overlay(Path(c.box(x: 35, y: 129.5, w: 32, h: 6.0)).stroke(inkColor, lineWidth: inkW * 0.65))
            NyxCrescentMoonShape().fill(Color(red: 0.30, green: 0.13, blue: 0.31)).frame(width: c.len(6.5), height: c.len(6.5)).position(c.pt(51, 132.5))
        }
    }

    private func fullBodyHalloweenLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let amber = Color(red: 0.99, green: 0.58, blue: 0.22)
        return ZStack {
            Path(c.box(x: 44, y: 80, w: 14, h: 20))
                .fill(LinearGradient(colors: [skinShadow, skinBase], startPoint: .top, endPoint: .bottom))
            NyxGothicDressShape(viewport: viewport)
                .fill(LinearGradient(colors: [Color(red: 0.14, green: 0.08, blue: 0.20), Color(red: 0.06, green: 0.04, blue: 0.10)], startPoint: .top, endPoint: .bottom))
                .overlay(NyxGothicDressShape(viewport: viewport).stroke(inkColor, lineWidth: inkW))
            // Bat-scalloped capelet
            NyxWitchCapeShape(viewport: viewport)
                .fill(LinearGradient(colors: [Color(red: 0.20, green: 0.10, blue: 0.28), Color(red: 0.09, green: 0.05, blue: 0.15)], startPoint: .top, endPoint: .bottom))
                .overlay(NyxWitchCapeShape(viewport: viewport).stroke(inkColor, lineWidth: inkW))
            // Glowing pumpkin-amber crescent clasp
            NyxCrescentMoonShape()
                .fill(amber)
                .frame(width: c.len(10), height: c.len(10))
                .position(c.pt(51, 108))
                .shadow(color: amber.opacity(0.6), radius: c.len(3))
        }
    }

    private func fullBodyPurimLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        ZStack {
            Path(c.box(x: 44, y: 80, w: 14, h: 20))
                .fill(LinearGradient(colors: [skinShadow, skinBase], startPoint: .top, endPoint: .bottom))
            NyxGothicDressShape(viewport: viewport)
                .fill(LinearGradient(colors: [Color(red: 0.30, green: 0.14, blue: 0.46), Color(red: 0.16, green: 0.08, blue: 0.28)], startPoint: .top, endPoint: .bottom))
                .overlay(NyxGothicDressShape(viewport: viewport).stroke(inkColor, lineWidth: inkW))
            // Gold harlequin diamonds
            ForEach(Array([(51.0, 120.0), (51.0, 140.0), (51.0, 160.0)].enumerated()), id: \.offset) { _, pt in
                Path { p in
                    p.move(to: c.pt(pt.0, pt.1 - 5)); p.addLine(to: c.pt(pt.0 + 4.5, pt.1))
                    p.addLine(to: c.pt(pt.0, pt.1 + 5)); p.addLine(to: c.pt(pt.0 - 4.5, pt.1)); p.closeSubpath()
                }
                .fill(moonGold)
                .overlay(Path { p in
                    p.move(to: c.pt(pt.0, pt.1 - 5)); p.addLine(to: c.pt(pt.0 + 4.5, pt.1))
                    p.addLine(to: c.pt(pt.0, pt.1 + 5)); p.addLine(to: c.pt(pt.0 - 4.5, pt.1)); p.closeSubpath()
                }.stroke(inkColor, lineWidth: inkW * 0.55))
            }
            // Gold scalloped masquerade collar
            ForEach([36.0, 46.0, 56.0, 66.0], id: \.self) { cx in
                Path(ellipseIn: c.ellipse(cx: cx, cy: 103, rx: 6.2, ry: 4.5))
                    .fill(moonGold)
                    .overlay(Path(ellipseIn: c.ellipse(cx: cx, cy: 103, rx: 6.2, ry: 4.5)).stroke(inkColor, lineWidth: inkW * 0.6))
            }
        }
    }

    private func fullBodyHanukkahLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let frost = Color(red: 0.78, green: 0.89, blue: 1.0)
        return ZStack {
            Path(c.box(x: 44, y: 80, w: 14, h: 20))
                .fill(LinearGradient(colors: [skinShadow, skinBase], startPoint: .top, endPoint: .bottom))
            NyxOversizedHoodieTunicShape(viewport: viewport)
                .fill(LinearGradient(colors: [Color(red: 0.14, green: 0.24, blue: 0.48), Color(red: 0.08, green: 0.15, blue: 0.34)], startPoint: .top, endPoint: .bottom))
                .overlay(NyxOversizedHoodieTunicShape(viewport: viewport).stroke(inkColor, lineWidth: inkW))
            // Frost-silver knit stripe bands
            Path { p in
                p.move(to: c.pt(24, 158)); p.addQuadCurve(to: c.pt(78, 158), control: c.pt(51, 163))
                p.move(to: c.pt(25, 166)); p.addQuadCurve(to: c.pt(77, 166), control: c.pt(51, 171))
            }
            .stroke(frost.opacity(0.65), style: StrokeStyle(lineWidth: c.len(2.4), lineCap: .round, dash: [c.len(3), c.len(2.2)]))
            // Woven golden menorah motif on chest
            Path { p in
                p.move(to: c.pt(51, 146)); p.addLine(to: c.pt(51, 122))
                p.move(to: c.pt(44, 146)); p.addLine(to: c.pt(58, 146))
                for span in [4.5, 9.0, 13.5] {
                    p.move(to: c.pt(51 - span, 126)); p.addLine(to: c.pt(51 - span, 134)); p.addQuadCurve(to: c.pt(51, 137), control: c.pt(51 - span * 0.6, 137))
                    p.move(to: c.pt(51 + span, 126)); p.addLine(to: c.pt(51 + span, 134)); p.addQuadCurve(to: c.pt(51, 137), control: c.pt(51 + span * 0.6, 137))
                }
            }
            .stroke(frost, style: StrokeStyle(lineWidth: c.len(1.8), lineCap: .round, lineJoin: .round))
            ForEach([-13.5, -9.0, -4.5, 0.0, 4.5, 9.0, 13.5], id: \.self) { dx in
                Circle()
                    .fill(dx == 0 ? Color(red: 1.0, green: 0.94, blue: 0.60) : moonGold)
                    .frame(width: c.len(2.4), height: c.len(2.4))
                    .position(c.pt(51 + dx, dx == 0 ? 120.0 : 124.0))
            }
        }
    }

    private func fullBodyNewYearLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let champagne = Color(red: 1.0, green: 0.91, blue: 0.64)
        return ZStack {
            Path(c.box(x: 44, y: 80, w: 14, h: 20))
                .fill(LinearGradient(colors: [skinShadow, skinBase], startPoint: .top, endPoint: .bottom))
            NyxGothicDressShape(viewport: viewport)
                .fill(LinearGradient(colors: [Color(red: 0.12, green: 0.14, blue: 0.30), Color(red: 0.06, green: 0.07, blue: 0.18)], startPoint: .top, endPoint: .bottom))
            ZStack {
                ForEach(Array([(32.0, 152.0), (68.0, 148.0), (42.0, 168.0), (59.0, 162.0), (51.0, 144.0), (74.0, 170.0)].enumerated()), id: \.offset) { _, s in
                    Circle().fill(champagne.opacity(0.9)).frame(width: c.len(2.6), height: c.len(2.6)).position(c.pt(s.0, s.1))
                }
            }
            .clipShape(NyxGothicDressShape(viewport: viewport))
            NyxGothicDressShape(viewport: viewport).stroke(inkColor, lineWidth: inkW)
            Path(c.box(x: 36, y: 130, w: 30, h: 4.5))
                .fill(champagne)
                .overlay(Path(c.box(x: 36, y: 130, w: 30, h: 4.5)).stroke(inkColor, lineWidth: inkW * 0.55))
        }
    }

    // MARK: - Holiday Headgear (visible in Room + Dynamic Island!)

    @ViewBuilder
    private func holidayHeadgearLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        switch outfit {
        case .birthday:
            // Tilted gold-and-silver mini birthday crown
            Path { p in
                p.move(to: c.pt(33, 22))
                p.addLine(to: c.pt(35, 11)); p.addLine(to: c.pt(42, 18))
                p.addLine(to: c.pt(48, 8)); p.addLine(to: c.pt(54, 18))
                p.addLine(to: c.pt(61, 12)); p.addLine(to: c.pt(63, 22))
                p.closeSubpath()
            }
            .fill(LinearGradient(colors: [Color(red: 1.0, green: 0.94, blue: 0.68), Color(red: 0.92, green: 0.72, blue: 0.25)], startPoint: .top, endPoint: .bottom))
            .overlay(
                Path { p in
                    p.move(to: c.pt(33, 22))
                    p.addLine(to: c.pt(35, 11)); p.addLine(to: c.pt(42, 18))
                    p.addLine(to: c.pt(48, 8)); p.addLine(to: c.pt(54, 18))
                    p.addLine(to: c.pt(61, 12)); p.addLine(to: c.pt(63, 22))
                    p.closeSubpath()
                }.stroke(inkColor, lineWidth: inkW * 0.75)
            )
            .rotationEffect(.degrees(-8), anchor: .center)

        case .halloween:
            let amber = Color(red: 0.99, green: 0.58, blue: 0.22)
            ZStack {
                NyxWitchHatShape(viewport: viewport)
                    .fill(LinearGradient(colors: [Color(red: 0.20, green: 0.12, blue: 0.30), Color(red: 0.09, green: 0.06, blue: 0.15)], startPoint: .top, endPoint: .bottom))
                    .overlay(NyxWitchHatShape(viewport: viewport).stroke(inkColor, lineWidth: inkW * 0.9))
                Path(c.box(x: 26, y: 24.5, w: 50, h: 4.6))
                    .fill(amber)
                    .overlay(Path(c.box(x: 47, y: 24.0, w: 8, h: 5.6)).stroke(moonGold, lineWidth: max(0.8, c.len(1.4))))
                Path(ellipseIn: c.ellipse(cx: 51, cy: 30.5, rx: 38, ry: 7.5))
                    .fill(Color(red: 0.11, green: 0.07, blue: 0.18))
                    .overlay(Path(ellipseIn: c.ellipse(cx: 51, cy: 30.5, rx: 38, ry: 7.5)).stroke(inkColor, lineWidth: inkW * 0.9))
            }

        case .purim:
            // Violet-gold masquerade mask perched stylishly on her brow
            ZStack {
                Path { p in
                    p.move(to: c.pt(28, 36))
                    p.addQuadCurve(to: c.pt(51, 32), control: c.pt(39, 25))
                    p.addQuadCurve(to: c.pt(74, 36), control: c.pt(63, 25))
                    p.addQuadCurve(to: c.pt(51, 41), control: c.pt(62, 43))
                    p.addQuadCurve(to: c.pt(28, 36), control: c.pt(40, 43))
                    p.closeSubpath()
                }
                .fill(Color(red: 0.34, green: 0.17, blue: 0.56))
                .overlay(
                    Path { p in
                        p.move(to: c.pt(28, 36))
                        p.addQuadCurve(to: c.pt(51, 32), control: c.pt(39, 25))
                        p.addQuadCurve(to: c.pt(74, 36), control: c.pt(63, 25))
                        p.addQuadCurve(to: c.pt(51, 41), control: c.pt(62, 43))
                        p.addQuadCurve(to: c.pt(28, 36), control: c.pt(40, 43))
                        p.closeSubpath()
                    }.stroke(moonGold, lineWidth: max(0.8, c.len(1.5)))
                )
                Path(ellipseIn: c.ellipse(cx: 41, cy: 35.5, rx: 4.5, ry: 2.3)).fill(inkColor)
                Path(ellipseIn: c.ellipse(cx: 61, cy: 35.5, rx: 4.5, ry: 2.3)).fill(inkColor)
            }

        case .newYear:
            // Delicate twin-star midnight headband
            ZStack {
                Path { p in
                    p.move(to: c.pt(22, 34))
                    p.addQuadCurve(to: c.pt(80, 34), control: c.pt(51, 13))
                }
                .stroke(moonGold, style: StrokeStyle(lineWidth: max(0.8, c.len(1.8)), lineCap: .round))
                Image(systemName: "star.fill")
                    .font(.system(size: c.len(8.5)))
                    .foregroundStyle(moonGold)
                    .position(c.pt(39, 14))
                Image(systemName: "star.fill")
                    .font(.system(size: c.len(7.5)))
                    .foregroundStyle(Color(red: 0.88, green: 0.94, blue: 1.0))
                    .position(c.pt(62, 15))
            }

        case .hoodie, .blackDress, .bandShirt, .moonPajamas, .hanukkah:
            EmptyView()
        }
    }

    // MARK: - Sleeves & Props

    private func sleevesAndPropLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let sway = pose == .walking ? walkPhase * 10 : 0
        return Group {
            switch pose {
            case .standing, .walking:
                ZStack {
                    cozySleeve(c, x: 22, y: 133, angle: 10 - sway, inkW: inkW)
                    cozySleeve(c, x: 80, y: 133, angle: -10 - sway, inkW: inkW)
                }
            case .sitting:
                ZStack {
                    cozySleeve(c, x: 27, y: 145, angle: -24, inkW: inkW)
                    cozySleeve(c, x: 75, y: 145, angle: 24, inkW: inkW)
                }
            case .reading:
                ZStack {
                    readingBookLayer(c, inkW: inkW)
                    cozySleeve(c, x: 28, y: 143, angle: -36, inkW: inkW)
                    cozySleeve(c, x: 74, y: 143, angle: 36, inkW: inkW)
                }
            case .sleeping:
                ZStack {
                    cozySleeve(c, x: 30, y: 136, angle: -42, inkW: inkW)
                    cozySleeve(c, x: 72, y: 139, angle: 30, inkW: inkW)
                }
            }
        }
    }

    private func cozySleeve(_ c: NyxCoord, x: CGFloat, y: CGFloat, angle: Double, inkW: CGFloat) -> some View {
        let isFitted = (outfit == .blackDress || outfit == .birthday || outfit == .purim || outfit == .newYear)
        let w = c.len(isFitted ? 11.5 : 15.0)
        let h = c.len(isFitted ? 44 : 46)
        let colors: (top: Color, bottom: Color, cuff: Color) = switch outfit {
        case .hoodie: (hoodieColor.hoodColor, hoodieColor.bodyColor, hoodieColor.trimColor.opacity(0.35))
        case .blackDress: (Color(red: 0.145, green: 0.114, blue: 0.212), Color(red: 0.067, green: 0.047, blue: 0.106), Color(red: 0.78, green: 0.71, blue: 0.96).opacity(0.75))
        case .bandShirt: (sockDark, sockDark, sockStripe.opacity(0.88))
        case .moonPajamas: (Color(red: 0.18, green: 0.16, blue: 0.36), Color(red: 0.12, green: 0.11, blue: 0.27), Color(red: 0.74, green: 0.68, blue: 0.98).opacity(0.68))
        case .birthday: (Color(red: 0.30, green: 0.13, blue: 0.31), Color(red: 0.16, green: 0.06, blue: 0.19), moonGold.opacity(0.85))
        case .halloween: (Color(red: 0.18, green: 0.10, blue: 0.24), Color(red: 0.08, green: 0.05, blue: 0.13), Color(red: 0.99, green: 0.58, blue: 0.22).opacity(0.72))
        case .purim: (Color(red: 0.30, green: 0.14, blue: 0.46), Color(red: 0.16, green: 0.08, blue: 0.28), moonGold.opacity(0.85))
        case .hanukkah: (Color(red: 0.14, green: 0.24, blue: 0.48), Color(red: 0.08, green: 0.15, blue: 0.34), Color(red: 0.78, green: 0.89, blue: 1.0).opacity(0.75))
        case .newYear: (Color(red: 0.12, green: 0.14, blue: 0.30), Color(red: 0.06, green: 0.07, blue: 0.18), moonGold.opacity(0.82))
        }

        return ZStack(alignment: .bottom) {
            Circle()
                .fill(skinBase)
                .frame(width: c.len(9.5), height: c.len(9.5))
                .overlay(Circle().stroke(inkColor, lineWidth: inkW * 0.85))
                .offset(y: c.len(4.2))
            Capsule()
                .fill(LinearGradient(colors: [colors.top, colors.bottom], startPoint: .top, endPoint: .bottom))
                .frame(width: w, height: h)
                .overlay(Capsule().stroke(inkColor, lineWidth: inkW))
            if outfit == .bandShirt {
                Capsule()
                    .fill(Color(red: 0.18, green: 0.17, blue: 0.22))
                    .frame(width: w * 1.12, height: h * 0.42)
                    .overlay(Capsule().stroke(inkColor, lineWidth: inkW * 0.85))
                    .offset(y: -h * 0.58)
            }
            RoundedRectangle(cornerRadius: c.len(3.5), style: .continuous)
                .fill(colors.cuff)
                .frame(width: w * 0.84, height: c.len(5.0))
                .overlay(RoundedRectangle(cornerRadius: c.len(3.5), style: .continuous).stroke(inkColor, lineWidth: inkW * 0.7))
                .offset(y: -c.len(1.0))
        }
        .rotationEffect(.degrees(angle))
        .position(c.pt(x, y))
    }

    private func readingBookLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let w = c.len(42)
        let h = c.len(26)
        return ZStack {
            RoundedRectangle(cornerRadius: c.len(4.5), style: .continuous)
                .fill(Color(red: 0.27, green: 0.16, blue: 0.39))
                .frame(width: w, height: h)
                .overlay(RoundedRectangle(cornerRadius: c.len(4.5), style: .continuous).stroke(inkColor, lineWidth: inkW * 0.85))
            HStack(spacing: c.len(2.5)) {
                RoundedRectangle(cornerRadius: c.len(2)).fill(Color(red: 0.98, green: 0.95, blue: 0.88))
                RoundedRectangle(cornerRadius: c.len(2)).fill(Color(red: 0.94, green: 0.89, blue: 0.80))
            }
            .padding(c.len(3.0))
            .frame(width: w, height: h)
            Rectangle().fill(hoodieColor.trimColor).frame(width: c.len(2.4), height: h * 0.88)
        }
        .position(c.pt(51, 152))
        .shadow(color: .black.opacity(0.3), radius: c.len(3), y: c.len(2))
    }

    // MARK: - Face, Layered Anime Hair & Features

    private func sideHairLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        ZStack {
            NyxSideHairShape(viewport: viewport)
                .fill(LinearGradient(colors: [hairHighlight, hairBase], startPoint: .top, endPoint: .bottom))
            NyxSideHairShape(viewport: viewport)
                .stroke(inkColor, lineWidth: inkW * 0.88)
        }
    }

    private func faceLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let face = NyxAnimeFaceShape(viewport: viewport)
        return ZStack {
            face.fill(LinearGradient(colors: [skinBase, skinBase, skinShadow.opacity(0.45)], startPoint: .top, endPoint: .bottom))
            // Soft cast shadow beneath wispy bangs
            Path(ellipseIn: c.ellipse(cx: 51, cy: 40, rx: 25, ry: 8.5))
                .fill(skinShadow.opacity(0.36))
                .clipShape(face)
            face.stroke(inkColor, lineWidth: inkW)
        }
    }

    private func bangsLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        ZStack {
            NyxBangsShape(viewport: viewport)
                .fill(LinearGradient(colors: [hairHighlight, hairBase], startPoint: .top, endPoint: .bottom))
            // Glossy anime violet hair shine band
            Path { p in
                p.move(to: c.pt(26, 30)); p.addQuadCurve(to: c.pt(46, 26), control: c.pt(36, 23.5))
                p.move(to: c.pt(55, 26)); p.addQuadCurve(to: c.pt(69, 29), control: c.pt(62, 23.5))
            }
            .stroke(hairSheen.opacity(0.55), style: StrokeStyle(lineWidth: c.len(2.8), lineCap: .round))
            .clipShape(NyxBangsShape(viewport: viewport))
            NyxBangsShape(viewport: viewport)
                .stroke(inkColor, lineWidth: inkW * 0.92)
        }
    }

    private func noseLayer(_ c: NyxCoord) -> some View {
        Circle()
            .fill(skinShadow.opacity(0.9))
            .frame(width: c.len(1.8), height: c.len(1.8))
            .position(c.pt(51, 66.8))
    }

    private func sweatDropLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let drop = Path { p in
            p.move(to: c.pt(71.5, 58))
            p.addQuadCurve(to: c.pt(74.8, 65.5), control: c.pt(75.5, 62.5))
            p.addQuadCurve(to: c.pt(68.2, 65.5), control: c.pt(71.5, 69.5))
            p.addQuadCurve(to: c.pt(71.5, 58), control: c.pt(67.5, 62.5))
            p.closeSubpath()
        }
        return drop
            .fill(Color(red: 0.72, green: 0.90, blue: 1.0).opacity(0.92))
            .overlay(drop.stroke(Color(red: 0.25, green: 0.42, blue: 0.65), lineWidth: max(0.6, inkW * 0.5)))
    }

    // MARK: - Layered Anime Eyes

    private func eyesLayer(_ c: NyxCoord) -> some View {
        let vibingClosed = (expression == .vibing && accessory == .headphones)
        return ZStack {
            if isBlinking || expression == .asleep || vibingClosed {
                closedEyes(c, happy: vibingClosed)
            } else {
                switch expression {
                case .asleep:
                    closedEyes(c, happy: false)
                case .proud:
                    openEyes(c, openness: 1.05, linerTilt: -0.4, glintScale: 1.2)
                case .vibing:
                    openEyes(c, openness: 0.98, linerTilt: -0.2, glintScale: 1.18)
                case .focused:
                    openEyes(c, openness: 0.88, linerTilt: 0.35, glintScale: 1.0)
                case .worried:
                    openEyes(c, openness: 1.14, linerTilt: -0.8, glintScale: 1.32)
                case .grumpy:
                    openEyes(c, openness: 0.76, linerTilt: 1.5, glintScale: 0.85)
                case .blushing:
                    openEyes(c, openness: 0.94, linerTilt: -0.2, glintScale: 1.28)
                case .sleepy:
                    openEyes(c, openness: 0.92, linerTilt: 0.1, glintScale: 1.05)
                }
            }
            if showFineDetails {
                eyebrowsLayer(c)
            }
        }
    }

    private func openEyes(_ c: NyxCoord, openness: CGFloat, linerTilt: CGFloat, glintScale: CGFloat) -> some View {
        let linerWidth = c.len(isCompact ? 3.5 : 2.65)
        let bigGlint = c.len((isCompact ? 1.9 : 1.45) * glintScale)
        let smallGlint = c.len((isCompact ? 0.95 : 0.75) * glintScale)

        return ZStack {
            // Soft sclera backdrop
            if showFineDetails {
                Path { p in
                    p.addEllipse(in: c.ellipse(cx: 38.7, cy: 59.5, rx: 8.6, ry: 5.0 * openness))
                    p.addEllipse(in: c.ellipse(cx: 63.3, cy: 59.5, rx: 8.6, ry: 5.0 * openness))
                }
                .fill(Color.white.opacity(0.95))
            }

            NyxIrisShape(viewport: viewport, openness: openness)
                .fill(LinearGradient(colors: [irisDeep, irisViolet, irisBright], startPoint: .top, endPoint: .bottom))

            NyxPupilShape(viewport: viewport, openness: openness)
                .fill(linerDark)

            // Dual anime catchlights
            Path { p in
                p.addEllipse(in: CGRect(x: c.pt(41.2, 58.2).x - bigGlint, y: c.pt(41.2, 58.2).y - bigGlint, width: bigGlint * 2, height: bigGlint * 2))
                p.addEllipse(in: CGRect(x: c.pt(65.8, 58.2).x - bigGlint, y: c.pt(65.8, 58.2).y - bigGlint, width: bigGlint * 2, height: bigGlint * 2))
                if showFineDetails {
                    p.addEllipse(in: CGRect(x: c.pt(36.0, 62.6).x - smallGlint, y: c.pt(36.0, 62.6).y - smallGlint, width: smallGlint * 2, height: smallGlint * 2))
                    p.addEllipse(in: CGRect(x: c.pt(60.6, 62.6).x - smallGlint, y: c.pt(60.6, 62.6).y - smallGlint, width: smallGlint * 2, height: smallGlint * 2))
                }
            }
            .fill(.white)

            // Sharp winged eyeliner
            NyxEyelinerShape(viewport: viewport, tiltY: linerTilt)
                .stroke(linerDark, style: StrokeStyle(lineWidth: linerWidth, lineCap: .round, lineJoin: .round))

            // Subtle lower lid hint
            if showFineDetails {
                Path { p in
                    p.move(to: c.pt(34, 65.4)); p.addQuadCurve(to: c.pt(43.5, 65.4), control: c.pt(38.7, 66.8))
                    p.move(to: c.pt(58.5, 65.4)); p.addQuadCurve(to: c.pt(68, 65.4), control: c.pt(63.3, 66.8))
                }
                .stroke(linerDark.opacity(0.32), style: StrokeStyle(lineWidth: c.len(0.9), lineCap: .round))
            }
        }
    }

    private func closedEyes(_ c: NyxCoord, happy: Bool) -> some View {
        Path { p in
            if happy {
                p.move(to: c.pt(31, 60.5)); p.addQuadCurve(to: c.pt(46, 60.5), control: c.pt(38.5, 55.0))
                p.move(to: c.pt(56, 60.5)); p.addQuadCurve(to: c.pt(71, 60.5), control: c.pt(63.5, 55.0))
            } else {
                p.move(to: c.pt(31, 59.5)); p.addQuadCurve(to: c.pt(46, 59.5), control: c.pt(38.5, 64.5))
                p.move(to: c.pt(56, 59.5)); p.addQuadCurve(to: c.pt(71, 59.5), control: c.pt(63.5, 64.5))
            }
        }
        .stroke(linerDark, style: StrokeStyle(lineWidth: c.len(isCompact ? 3.5 : 2.65), lineCap: .round, lineJoin: .round))
    }

    private func eyebrowsLayer(_ c: NyxCoord) -> some View {
        Path { p in
            switch expression {
            case .worried:
                p.move(to: c.pt(31, 52.8)); p.addQuadCurve(to: c.pt(44, 48.8), control: c.pt(37.5, 49.5))
                p.move(to: c.pt(58, 48.8)); p.addQuadCurve(to: c.pt(71, 52.8), control: c.pt(64.5, 49.5))
            case .grumpy:
                p.move(to: c.pt(31, 48.8)); p.addQuadCurve(to: c.pt(44.5, 52.8), control: c.pt(38, 50.5))
                p.move(to: c.pt(57.5, 52.8)); p.addQuadCurve(to: c.pt(71, 48.8), control: c.pt(64, 50.5))
            default:
                p.move(to: c.pt(32, 51.0)); p.addQuadCurve(to: c.pt(44.5, 50.5), control: c.pt(38.2, 48.2))
                p.move(to: c.pt(57.5, 50.5)); p.addQuadCurve(to: c.pt(70, 51.0), control: c.pt(63.8, 48.2))
            }
        }
        .stroke(browViolet, style: StrokeStyle(lineWidth: c.len(1.85), lineCap: .round))
    }

    // MARK: - Blush & Mouth

    private func blushLayer(_ c: NyxCoord) -> some View {
        let opacity: Double = expression == .blushing ? 0.88 : (isCompact ? 0.50 : 0.60)
        let rx: CGFloat = expression == .blushing ? 7.4 : 5.4
        let ry: CGFloat = expression == .blushing ? 3.5 : 2.6
        return Path { p in
            p.addEllipse(in: c.ellipse(cx: 31, cy: 69, rx: rx, ry: ry))
            p.addEllipse(in: c.ellipse(cx: 71, cy: 69, rx: rx, ry: ry))
        }
        .fill(blushPink.opacity(opacity))
    }

    private func mouthLayer(_ c: NyxCoord) -> some View {
        let strokeW = c.len(isCompact ? 3.0 : 2.2)
        return Group {
            switch expression {
            case .worried:
                Path(ellipseIn: c.ellipse(cx: 51, cy: 74.6, rx: 3.1, ry: 3.3))
                    .fill(lipWine.opacity(0.92))
            case .asleep:
                Path { p in
                    p.move(to: c.pt(47.8, 74.0)); p.addQuadCurve(to: c.pt(54.2, 74.0), control: c.pt(51, 75.8))
                }
                .stroke(lipWine, style: StrokeStyle(lineWidth: strokeW * 0.9, lineCap: .round))
            case .grumpy:
                Path { p in
                    p.move(to: c.pt(46.0, 76.0)); p.addQuadCurve(to: c.pt(56.0, 76.0), control: c.pt(51, 72.4))
                }
                .stroke(lipWine, style: StrokeStyle(lineWidth: strokeW, lineCap: .round))
            case .proud:
                // Expressive open grin matching the hard-hat portrait in the upgraded sheet
                let smile = Path { p in
                    p.move(to: c.pt(43.5, 72.2))
                    p.addQuadCurve(to: c.pt(58.5, 72.2), control: c.pt(51, 73.2))
                    p.addQuadCurve(to: c.pt(43.5, 72.2), control: c.pt(51, 80.5))
                    p.closeSubpath()
                }
                ZStack {
                    smile.fill(.white)
                    smile.stroke(lipWine, style: StrokeStyle(lineWidth: strokeW * 0.85, lineJoin: .round))
                }
            case .vibing:
                Path { p in
                    p.move(to: c.pt(45.0, 73.2)); p.addQuadCurve(to: c.pt(57.0, 73.2), control: c.pt(51, 78.2))
                }
                .stroke(lipWine, style: StrokeStyle(lineWidth: strokeW, lineCap: .round))
            case .blushing:
                Path { p in
                    p.move(to: c.pt(46.8, 73.8)); p.addQuadCurve(to: c.pt(55.2, 73.8), control: c.pt(51, 77.2))
                }
                .stroke(lipWine, style: StrokeStyle(lineWidth: strokeW, lineCap: .round))
            case .focused:
                Path { p in
                    p.move(to: c.pt(46.5, 74.2)); p.addQuadCurve(to: c.pt(55.5, 73.6), control: c.pt(51, 75.0))
                }
                .stroke(lipWine, style: StrokeStyle(lineWidth: strokeW, lineCap: .round))
            case .sleepy:
                Path { p in
                    p.move(to: c.pt(45.5, 73.8)); p.addQuadCurve(to: c.pt(56.5, 71.8), control: c.pt(51.8, 77.4))
                }
                .stroke(lipWine, style: StrokeStyle(lineWidth: strokeW, lineCap: .round))
            }
        }
    }

    // MARK: - Choker & Moon Hair Clip

    private func chokerLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        ZStack {
            Path { p in
                p.move(to: c.pt(43.2, 89.2)); p.addQuadCurve(to: c.pt(58.8, 89.2), control: c.pt(51, 93.4))
            }
            .stroke(chokerDark, style: StrokeStyle(lineWidth: c.len(3.8), lineCap: .round))
            NyxCrescentMoonShape()
                .fill(chokerMoon)
                .overlay(NyxCrescentMoonShape().stroke(inkColor, lineWidth: inkW * 0.45))
                .frame(width: c.len(7.6), height: c.len(7.6))
                .position(c.pt(51, 93.8))
        }
    }

    private func hairClipLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let size: CGFloat = isCompact ? 17.0 : 14.5
        return NyxCrescentMoonShape()
            .fill(moonGold)
            .overlay(NyxCrescentMoonShape().stroke(inkColor, lineWidth: inkW * 0.5))
            .frame(width: c.len(size), height: c.len(size))
            .position(c.pt(71.0, 29.0))
            .shadow(color: moonGold.opacity(showFineDetails ? 0.35 : 0), radius: c.len(2.5))
    }

    // MARK: - Accessories

    @ViewBuilder
    private func accessoryLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        switch accessory {
        case .none: EmptyView()
        case .headphones: headphonesLayer(c, inkW: inkW)
        case .hardHat: hardHatLayer(c, inkW: inkW)
        case .clock: clockLayer(c, inkW: inkW)
        }
    }

    private func headphonesLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let bandColor = Color(red: 0.72, green: 0.68, blue: 0.98)
        let cupOuter = Color(red: 0.77, green: 0.71, blue: 1.00)
        let cupGlow = Color(red: 0.56, green: 0.95, blue: 0.90)

        return ZStack {
            NyxHeadphonesBandShape(viewport: viewport)
                .stroke(inkColor, style: StrokeStyle(lineWidth: c.len(isCompact ? 7.6 : 6.4), lineCap: .round))
            NyxHeadphonesBandShape(viewport: viewport)
                .stroke(bandColor, style: StrokeStyle(lineWidth: c.len(isCompact ? 5.2 : 4.2), lineCap: .round))
            Path(roundedRect: c.box(x: 13.5, y: 47, w: 11.5, h: 23), cornerRadius: c.len(5.5))
                .fill(cupOuter)
                .overlay(Path(roundedRect: c.box(x: 13.5, y: 47, w: 11.5, h: 23), cornerRadius: c.len(5.5)).stroke(inkColor, lineWidth: inkW * 0.9))
            Path(roundedRect: c.box(x: 77, y: 47, w: 11.5, h: 23), cornerRadius: c.len(5.5))
                .fill(cupOuter)
                .overlay(Path(roundedRect: c.box(x: 77, y: 47, w: 11.5, h: 23), cornerRadius: c.len(5.5)).stroke(inkColor, lineWidth: inkW * 0.9))
            if !isCompact {
                Path(roundedRect: c.box(x: 16, y: 51, w: 5.0, h: 15), cornerRadius: c.len(2.5))
                    .fill(cupGlow.opacity(0.75))
                Path(roundedRect: c.box(x: 81, y: 51, w: 5.0, h: 15), cornerRadius: c.len(2.5))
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
                .fill(LinearGradient(colors: [hatHighlight, hatGold, hatAmber], startPoint: .top, endPoint: .bottom))
                .overlay(NyxHardHatDomeShape(viewport: viewport).stroke(inkColor, lineWidth: inkW))
            Path(roundedRect: c.box(x: 47, y: 10, w: 8, h: 21), cornerRadius: c.len(3.5))
                .fill(hatHighlight.opacity(0.65))
                .overlay(Path(roundedRect: c.box(x: 47, y: 10, w: 8, h: 21), cornerRadius: c.len(3.5)).stroke(inkColor, lineWidth: inkW * 0.6))
            NyxHardHatBrimShape(viewport: viewport)
                .fill(hatAmber)
                .overlay(NyxHardHatBrimShape(viewport: viewport).stroke(inkColor, lineWidth: inkW))
        }
    }

    private func clockLayer(_ c: NyxCoord, inkW: CGFloat) -> some View {
        let clockCenter = isCompact ? c.pt(76, 75) : (isFullBody ? c.pt(81, 148) : c.pt(76, 118))
        let r = c.len(isCompact ? 11.0 : (isFullBody ? 13.0 : 15.5))
        let clockDark = Color(red: 0.220, green: 0.165, blue: 0.360)
        let clockFace = Color(red: 0.985, green: 0.960, blue: 0.900)

        return ZStack {
            Circle().fill(moonGold).frame(width: r * 0.56, height: r * 0.56)
                .overlay(Circle().stroke(inkColor, lineWidth: inkW * 0.6)).offset(x: -r * 0.68, y: -r * 0.78)
            Circle().fill(moonGold).frame(width: r * 0.56, height: r * 0.56)
                .overlay(Circle().stroke(inkColor, lineWidth: inkW * 0.6)).offset(x: r * 0.68, y: -r * 0.78)
            Circle().fill(clockDark).frame(width: r * 2.0, height: r * 2.0)
                .overlay(Circle().stroke(moonGold, lineWidth: max(1.1, r * 0.16)))
                .overlay(Circle().stroke(inkColor, lineWidth: inkW * 0.7))
            Circle().fill(clockFace).frame(width: r * 1.48, height: r * 1.48)
            Path { p in
                let mid = CGPoint(x: r, y: r)
                p.move(to: mid); p.addLine(to: CGPoint(x: r - r * 0.34, y: r - r * 0.26))
                p.move(to: mid); p.addLine(to: CGPoint(x: r + r * 0.26, y: r - r * 0.44))
            }
            .stroke(inkColor, style: StrokeStyle(lineWidth: max(0.9, r * 0.14), lineCap: .round))
            .frame(width: r * 2, height: r * 2)
        }
        .position(clockCenter)
    }
}
