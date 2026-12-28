import SwiftUI

/// Modular SwiftUI character view rebuilt from `nyx.svg`.
/// Parts (hair, hoodie, face, eyes, mouth, choker, moon clip, accessories) layer cleanly
/// so faces and outfits mix freely across Her Room, Dynamic Island, and Lock Screen.
public struct NyxView: View {
    public let expression: NyxExpression
    public let accessory: NyxAccessory
    public let hoodieColor: NyxHoodieColor
    public let detailLevel: NyxDetailLevel

    public init(
        expression: NyxExpression = .sleepy,
        accessory: NyxAccessory = .none,
        hoodieColor: NyxHoodieColor = .gothicBlack,
        detailLevel: NyxDetailLevel = .full
    ) {
        self.expression = expression
        self.accessory = accessory
        self.hoodieColor = hoodieColor
        self.detailLevel = detailLevel
    }

    private var viewport: CGRect { NyxViewport.forDetail(detailLevel) }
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

    public var body: some View {
        GeometryReader { geo in
            let rect = CGRect(origin: .zero, size: geo.size)
            let c = NyxCoord(rect: rect, viewport: viewport)

            ZStack {
                backHairLayer
                if showBody {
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
                accessoryLayer(c)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
        .aspectRatio(viewport.width / viewport.height, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityDescription)
    }

    private var accessibilityDescription: String {
        if accessory == .none {
            return "Nyx, \(expression.displayName.lowercased())"
        }
        return "Nyx, \(expression.displayName.lowercased()), wearing \(accessory.displayName.lowercased())"
    }

    // MARK: - Hair & Body

    private var backHairLayer: some View {
        NyxBackHairShape(viewport: viewport)
            .fill(
                LinearGradient(
                    colors: [hairHighlight, hairBase, hairBase],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
    }

    private func hoodieLayer(_ c: NyxCoord) -> some View {
        ZStack {
            NyxHoodBackShape(viewport: viewport)
                .fill(hoodieColor.hoodColor)

            // Neck
            Path(c.box(x: 43, y: 80, w: 16, h: 20))
                .fill(skinShadow)

            // Hoodie torso with gentle depth gradient
            NyxHoodieBodyShape(viewport: viewport)
                .fill(
                    LinearGradient(
                        colors: [hoodieColor.hoodColor.opacity(0.92), hoodieColor.bodyColor],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            // Violet collar trim
            NyxHoodieCollarTrimShape(viewport: viewport)
                .stroke(
                    hoodieColor.trimColor,
                    style: StrokeStyle(lineWidth: c.len(2.4), lineCap: .round)
                )

            // Full-room details: drawstrings + chest crescent moon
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
            // Violet iris gradient
            NyxIrisShape(viewport: viewport, openness: openness)
                .fill(
                    LinearGradient(
                        colors: [irisViolet, irisBright],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            // Pupil
            NyxPupilShape(viewport: viewport, openness: openness)
                .fill(linerDark)

            // Eye sparkles (slightly larger at 24pt so she stays alive in compact island)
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

            // Winged eyeliner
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
                // Exact nyx.svg brows: M33 53.5 q6-3 12-.5 M57 53 q6-2.5 12 .5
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
                // Exact nyx.svg smirk: M45 73 q7 4 12-2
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
            .shadow(color: moonGold.opacity(detailLevel == .full ? 0.35 : 0), radius: c.len(3))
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
        let bandColor = Color(red: 0.659, green: 0.902, blue: 0.855) // cool cyan-mint accent
        let cupOuter = Color(red: 0.770, green: 0.710, blue: 1.000)
        let cupInner = Color(red: 0.435, green: 0.353, blue: 0.788)

        return ZStack {
            NyxHeadphonesBandShape(viewport: viewport)
                .stroke(
                    bandColor,
                    style: StrokeStyle(lineWidth: c.len(isCompact ? 6.5 : 5.2), lineCap: .round)
                )

            // Left & right plush earcups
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
        let hatGold = Color(red: 1.000, green: 0.816, blue: 0.341)   // #ffd057
        let hatAmber = Color(red: 0.898, green: 0.659, blue: 0.173)  // #e5a82c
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

            // Center safety ridge
            Path(roundedRect: c.box(x: 47, y: 11, w: 8, h: 22), cornerRadius: c.len(3.5))
                .fill(hatHighlight.opacity(0.65))

            // Brim
            NyxHardHatBrimShape(viewport: viewport)
                .fill(hatAmber)
        }
    }

    private func clockLayer(_ c: NyxCoord) -> some View {
        let clockCenter = isCompact ? c.pt(76, 75) : c.pt(76, 118)
        let r = c.len(isCompact ? 11.5 : 16.0)
        let clockDark = Color(red: 0.165, green: 0.125, blue: 0.278)
        let clockFace = Color(red: 0.985, green: 0.960, blue: 0.900)

        return ZStack {
            // Twin bells on top
            Circle()
                .fill(moonGold)
                .frame(width: r * 0.56, height: r * 0.56)
                .offset(x: -r * 0.68, y: -r * 0.78)
            Circle()
                .fill(moonGold)
                .frame(width: r * 0.56, height: r * 0.56)
                .offset(x: r * 0.68, y: -r * 0.78)

            // Outer rim & dial
            Circle()
                .fill(clockDark)
                .frame(width: r * 2.0, height: r * 2.0)
                .overlay(Circle().stroke(moonGold, lineWidth: max(1.2, r * 0.18)))

            Circle()
                .fill(clockFace)
                .frame(width: r * 1.48, height: r * 1.48)

            // Clock hands (10:10 aesthetic)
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
