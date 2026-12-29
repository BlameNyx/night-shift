import SwiftUI

// MARK: - Wall Tint Overlay

struct RoomWallTintOverlay: View {
    let tint: RoomWallTint
    let imgRect: CGRect

    var body: some View {
        if tint != .twilightViolet {
            tint.overlayColor
                .frame(width: imgRect.width, height: imgRect.height)
                .position(x: imgRect.midX, y: imgRect.midY)
                .blendMode(.color)
                .allowsHitTesting(false)
        }
    }
}

// MARK: - Custom Floor Rug

struct RoomRugOverlay: View {
    let style: RoomRugStyle
    let imgRect: CGRect

    var body: some View {
        if style != .classicRose {
            let rw = imgRect.width * 0.56
            let rh = imgRect.height * 0.115
            let cx = imgRect.minX + 0.50 * imgRect.width
            let cy = imgRect.minY + 0.785 * imgRect.height

            ZStack {
                switch style {
                case .classicRose:
                    EmptyView()
                case .moonPhase:
                    Ellipse()
                        .fill(LinearGradient(colors: [Color(red: 0.22, green: 0.16, blue: 0.36), Color(red: 0.12, green: 0.09, blue: 0.22)], startPoint: .top, endPoint: .bottom))
                        .overlay(Ellipse().stroke(Color(red: 0.92, green: 0.82, blue: 0.56).opacity(0.62), lineWidth: 2))
                    HStack(spacing: rw * 0.08) {
                        NyxCrescentMoonShape().fill(Color(red: 1.0, green: 0.90, blue: 0.62).opacity(0.65)).frame(width: rh * 0.32, height: rh * 0.32)
                        Circle().fill(Color(red: 1.0, green: 0.92, blue: 0.70).opacity(0.75)).frame(width: rh * 0.36, height: rh * 0.36)
                        NyxCrescentMoonShape().fill(Color(red: 1.0, green: 0.90, blue: 0.62).opacity(0.65)).frame(width: rh * 0.32, height: rh * 0.32).scaleEffect(x: -1, y: 1)
                    }
                case .starlightCircle:
                    Ellipse()
                        .fill(RadialGradient(colors: [Color(red: 0.20, green: 0.24, blue: 0.48), Color(red: 0.09, green: 0.10, blue: 0.24)], center: .center, startRadius: 8, endRadius: rw * 0.5))
                        .overlay(Ellipse().stroke(Color(red: 0.74, green: 0.80, blue: 1.0).opacity(0.55), style: StrokeStyle(lineWidth: 2, dash: [6, 4])))
                case .gothicPlaid:
                    Ellipse()
                        .fill(Color(red: 0.24, green: 0.11, blue: 0.20).opacity(0.92))
                        .overlay(
                            ZStack {
                                HStack(spacing: rw * 0.16) {
                                    ForEach(0..<4, id: \.self) { _ in Rectangle().fill(Color(red: 0.10, green: 0.05, blue: 0.12).opacity(0.5)).frame(width: 6) }
                                }
                                VStack(spacing: rh * 0.24) {
                                    ForEach(0..<3, id: \.self) { _ in Rectangle().fill(Color(red: 0.78, green: 0.62, blue: 0.88).opacity(0.28)).frame(height: 3) }
                                }
                            }
                            .clipShape(Ellipse())
                        )
                        .overlay(Ellipse().stroke(Color(red: 0.60, green: 0.44, blue: 0.74).opacity(0.5), lineWidth: 2))
                case .cyanGlow:
                    Ellipse()
                        .fill(RadialGradient(colors: [Color(red: 0.08, green: 0.32, blue: 0.42), Color(red: 0.05, green: 0.14, blue: 0.22)], center: .center, startRadius: 10, endRadius: rw * 0.52))
                        .overlay(Ellipse().stroke(Color(red: 0.36, green: 0.94, blue: 1.0).opacity(0.68), lineWidth: 2.2))
                        .shadow(color: Color(red: 0.25, green: 0.90, blue: 1.0).opacity(0.25), radius: 10)
                }
            }
            .frame(width: rw, height: rh)
            .position(x: cx, y: cy)
            .opacity(0.92)
            .allowsHitTesting(false)
        }
    }
}

// MARK: - String Lights / Garland Decor

struct RoomLightsDecorOverlay: View {
    let style: RoomLightStyle
    let imgRect: CGRect
    let reduceMotion: Bool
    @State private var twinkle = false

    var body: some View {
        if style != .warmCandle {
            let yBase = imgRect.minY + imgRect.height * 0.11
            let bulbColors: [Color] = switch style {
            case .warmCandle: []
            case .fairyLights: [Color(red: 1.0, green: 0.88, blue: 0.58), Color(red: 1.0, green: 0.78, blue: 0.45)]
            case .moonGarland: [Color(red: 1.0, green: 0.90, blue: 0.55)]
            case .neonViolet: [Color(red: 0.72, green: 0.48, blue: 1.0), Color(red: 0.92, green: 0.56, blue: 1.0)]
            case .starryCyan: [Color(red: 0.42, green: 0.94, blue: 1.0), Color(red: 0.78, green: 0.98, blue: 1.0)]
            }

            ZStack {
                Path { p in
                    p.move(to: CGPoint(x: imgRect.minX + 12, y: yBase))
                    p.addQuadCurve(
                        to: CGPoint(x: imgRect.maxX - 12, y: yBase + 6),
                        control: CGPoint(x: imgRect.midX, y: yBase + 46)
                    )
                }
                .stroke(Color.white.opacity(0.24), lineWidth: 1.3)

                ForEach(0..<9, id: \.self) { i in
                    let t = Double(i) / 8.0
                    let x = imgRect.minX + 16 + CGFloat(t) * (imgRect.width - 32)
                    let sag = CGFloat(4 * t * (1 - t)) * 28.0
                    let color = bulbColors[i % bulbColors.count]
                    let bright = reduceMotion ? 0.9 : (twinkle ? (i % 2 == 0 ? 1.0 : 0.62) : (i % 2 == 0 ? 0.62 : 1.0))

                    Group {
                        if style == .moonGarland {
                            NyxCrescentMoonShape()
                                .fill(color.opacity(bright))
                                .frame(width: 11, height: 11)
                        } else {
                            Circle()
                                .fill(color.opacity(bright))
                                .frame(width: 7, height: 7)
                        }
                    }
                    .shadow(color: color.opacity(bright * 0.75), radius: 7)
                    .position(x: x, y: yBase + sag + 6)
                }
            }
            .allowsHitTesting(false)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true)) {
                    twinkle = true
                }
            }
        }
    }
}

// MARK: - Wall Poster

struct RoomPosterView: View {
    let style: RoomPosterStyle
    let scale: CGFloat

    var body: some View {
        let w = 52 * scale
        let h = 68 * scale
        RoundedRectangle(cornerRadius: 6 * scale, style: .continuous)
            .fill(posterBackground)
            .frame(width: w, height: h)
            .overlay { posterArtwork(w: w, h: h) }
            .overlay(
                RoundedRectangle(cornerRadius: 6 * scale, style: .continuous)
                    .stroke(Color(red: 0.16, green: 0.12, blue: 0.24), lineWidth: 2.5 * scale)
            )
            .shadow(color: .black.opacity(0.32), radius: 5, y: 3)
    }

    private var posterBackground: Color {
        switch style {
        case .none: .clear
        case .moonChart: Color(red: 0.10, green: 0.11, blue: 0.24)
        case .synthBand: Color(red: 0.16, green: 0.08, blue: 0.26)
        case .catTarot: Color(red: 0.12, green: 0.09, blue: 0.20)
        case .constellation: Color(red: 0.07, green: 0.12, blue: 0.25)
        }
    }

    @ViewBuilder
    private func posterArtwork(w: CGFloat, h: CGFloat) -> some View {
        switch style {
        case .none:
            EmptyView()
        case .moonChart:
            VStack(spacing: h * 0.1) {
                Circle().fill(Color(red: 1.0, green: 0.90, blue: 0.62)).frame(width: w * 0.28)
                HStack(spacing: w * 0.1) {
                    NyxCrescentMoonShape().fill(Color(red: 0.85, green: 0.82, blue: 1.0)).frame(width: w * 0.22, height: w * 0.22)
                    NyxCrescentMoonShape().fill(Color(red: 0.85, green: 0.82, blue: 1.0)).frame(width: w * 0.22, height: w * 0.22).scaleEffect(x: -1, y: 1)
                }
            }
        case .synthBand:
            VStack(spacing: 4 * scale) {
                Circle()
                    .fill(LinearGradient(colors: [Color(red: 1.0, green: 0.45, blue: 0.72), Color(red: 0.98, green: 0.80, blue: 0.36)], startPoint: .top, endPoint: .bottom))
                    .frame(width: w * 0.56)
                Rectangle().fill(Color(red: 0.38, green: 0.92, blue: 1.0)).frame(width: w * 0.68, height: 2 * scale)
            }
        case .catTarot:
            VStack(spacing: 3 * scale) {
                Image(systemName: "cat.fill").font(.system(size: 16 * scale)).foregroundStyle(Color(red: 1.0, green: 0.88, blue: 0.52))
                Text("XVII").font(.system(size: 7 * scale, weight: .bold, design: .serif)).foregroundStyle(Color(red: 0.90, green: 0.84, blue: 1.0))
            }
        case .constellation:
            Image(systemName: "sparkles").font(.system(size: 18 * scale)).foregroundStyle(Color(red: 0.66, green: 0.94, blue: 1.0))
        }
    }
}

// MARK: - Movable Furniture Layer

struct MovableFurnitureOverlay: View {
    let decor: RoomDecorState
    let isEditing: Bool
    let imgRect: CGRect
    let overlayScale: CGFloat
    let onMove: (RoomFurnitureKind, CGPoint) -> Void

    var body: some View {
        ForEach(decor.furniture.filter(\.isVisible)) { item in
            if item.kind != .posterFrame || decor.posterStyle != .none {
                let cx = imgRect.minX + item.u * imgRect.width
                let cy = imgRect.minY + item.v * imgRect.height

                furnitureGraphic(item.kind)
                    .overlay {
                        if isEditing {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(Color(red: 1.0, green: 0.89, blue: 0.49), style: StrokeStyle(lineWidth: 1.8, dash: [4, 3]))
                                .padding(-5)
                        }
                    }
                    .position(x: cx, y: cy)
                    .gesture(
                        isEditing ? DragGesture()
                            .onChanged { val in
                                let u = (val.location.x - imgRect.minX) / max(imgRect.width, 1)
                                let v = (val.location.y - imgRect.minY) / max(imgRect.height, 1)
                                onMove(item.kind, CGPoint(x: u, y: v))
                            } : nil
                    )
                    .allowsHitTesting(isEditing)
            }
        }
    }

    @ViewBuilder
    private func furnitureGraphic(_ kind: RoomFurnitureKind) -> some View {
        switch kind {
        case .floorLamp:
            VStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 6 * overlayScale)
                    .fill(LinearGradient(colors: [Color(red: 1.0, green: 0.90, blue: 0.62), Color(red: 0.86, green: 0.68, blue: 0.36)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 28 * overlayScale, height: 18 * overlayScale)
                    .shadow(color: Color(red: 1.0, green: 0.86, blue: 0.48).opacity(0.42), radius: 10)
                Rectangle().fill(Color(red: 0.28, green: 0.22, blue: 0.34)).frame(width: 3.5 * overlayScale, height: 68 * overlayScale)
                Capsule().fill(Color(red: 0.22, green: 0.17, blue: 0.28)).frame(width: 20 * overlayScale, height: 5 * overlayScale)
            }
        case .pottedPlant:
            VStack(spacing: -2 * overlayScale) {
                Image(systemName: "leaf.fill").font(.system(size: 24 * overlayScale)).foregroundStyle(Color(red: 0.36, green: 0.68, blue: 0.48))
                RoundedRectangle(cornerRadius: 4 * overlayScale).fill(Color(red: 0.56, green: 0.32, blue: 0.24)).frame(width: 24 * overlayScale, height: 22 * overlayScale)
            }
        case .cozyCushion:
            Ellipse()
                .fill(LinearGradient(colors: [Color(red: 0.40, green: 0.29, blue: 0.58), Color(red: 0.22, green: 0.16, blue: 0.36)], startPoint: .top, endPoint: .bottom))
                .frame(width: 58 * overlayScale, height: 22 * overlayScale)
                .overlay(Ellipse().stroke(Color(red: 0.10, green: 0.07, blue: 0.16), lineWidth: 1.5))
                .shadow(color: .black.opacity(0.32), radius: 4, y: 3)
        case .posterFrame:
            RoomPosterView(style: decor.posterStyle, scale: overlayScale)
        case .sideTable:
            VStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 4 * overlayScale).fill(Color(red: 0.32, green: 0.22, blue: 0.20)).frame(width: 44 * overlayScale, height: 8 * overlayScale)
                HStack(spacing: 24 * overlayScale) {
                    Rectangle().fill(Color(red: 0.22, green: 0.15, blue: 0.14)).frame(width: 4 * overlayScale, height: 22 * overlayScale)
                    Rectangle().fill(Color(red: 0.22, green: 0.15, blue: 0.14)).frame(width: 4 * overlayScale, height: 22 * overlayScale)
                }
            }
        }
    }
}

// MARK: - Placed Shelf Finds in Room

struct PlacedShelfFindsOverlay: View {
    let placedFinds: [PlacedShelfFind]
    let isEditing: Bool
    let imgRect: CGRect
    let overlayScale: CGFloat
    let onTapFind: (ShelfFind) -> Void
    let onMoveFind: (String, CGPoint) -> Void

    var body: some View {
        ForEach(placedFinds) { placement in
            if let find = ShelfFindsCatalog.find(withID: placement.findID) {
                let cx = imgRect.minX + placement.u * imgRect.width
                let cy = imgRect.minY + placement.v * imgRect.height

                Button {
                    if !isEditing { onTapFind(find) }
                } label: {
                    ZStack {
                        Circle()
                            .fill(find.accentColor.opacity(0.26))
                            .frame(width: 34 * overlayScale, height: 34 * overlayScale)
                            .overlay(
                                Circle().stroke(isEditing ? Color(red: 1.0, green: 0.89, blue: 0.49) : find.accentColor.opacity(0.68), lineWidth: isEditing ? 2 : 1.2)
                            )
                        Image(systemName: find.symbolName)
                            .font(.system(size: 16 * overlayScale, weight: .semibold))
                            .foregroundStyle(find.accentColor)
                    }
                    .shadow(color: .black.opacity(0.35), radius: 4, y: 2)
                }
                .buttonStyle(.plain)
                .position(x: cx, y: cy)
                .gesture(
                    isEditing ? DragGesture()
                        .onChanged { val in
                            let u = (val.location.x - imgRect.minX) / max(imgRect.width, 1)
                            let v = (val.location.y - imgRect.minY) / max(imgRect.height, 1)
                            onMoveFind(placement.findID, CGPoint(x: u, y: v))
                        } : nil
                )
                .accessibilityLabel("Placed shelf find: \(find.name)")
            }
        }
    }
}

// MARK: - Window Real Weather Overlay

struct WindowWeatherOverlay: View {
    let weather: LiveWeatherSnapshot?
    let imgRect: CGRect
    let reduceMotion: Bool

    var body: some View {
        if let weather {
            let ww = imgRect.width * 0.30
            let wh = imgRect.height * 0.175
            let cx = imgRect.minX + 0.268 * imgRect.width
            let cy = imgRect.minY + 0.268 * imgRect.height

            TimelineView(.animation(paused: reduceMotion || weather.kind == .clear)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                ZStack {
                    switch weather.kind {
                    case .clear:
                        EmptyView()
                    case .partlyCloudy, .cloudy, .fog:
                        let drift = reduceMotion ? 0 : CGFloat((t.truncatingRemainder(dividingBy: 16.0) / 16.0) * 14 - 7)
                        Capsule()
                            .fill(Color.white.opacity(weather.kind == .fog ? 0.22 : 0.16))
                            .frame(width: ww * 0.65, height: wh * 0.16)
                            .offset(x: -ww * 0.12 + drift, y: wh * 0.14)
                        Capsule()
                            .fill(Color.white.opacity(weather.kind == .fog ? 0.20 : 0.13))
                            .frame(width: ww * 0.50, height: wh * 0.13)
                            .offset(x: ww * 0.15 - drift * 0.7, y: -wh * 0.10)
                    case .rain, .drizzle, .thunderstorm:
                        if weather.kind == .thunderstorm {
                            Color(red: 0.65, green: 0.72, blue: 1.0).opacity(0.08)
                        }
                        ForEach(0..<(weather.kind == .drizzle ? 6 : 12), id: \.self) { i in
                            let phase = reduceMotion ? 0.3 : (t * 1.8 + Double(i) * 0.23).truncatingRemainder(dividingBy: 1.0)
                            let x = -ww * 0.44 + CGFloat(i % 6) * (ww * 0.17) + CGFloat(phase) * -4
                            let y = -wh * 0.45 + CGFloat(phase) * wh * 0.90
                            Rectangle()
                                .fill(Color(red: 0.72, green: 0.88, blue: 1.0).opacity(weather.kind == .drizzle ? 0.35 : 0.52))
                                .frame(width: 1.2, height: weather.kind == .drizzle ? 6 : 10)
                                .rotationEffect(.degrees(12))
                                .offset(x: x, y: y)
                        }
                    case .snow:
                        ForEach(0..<10, id: \.self) { i in
                            let phase = reduceMotion ? 0.4 : (t * 0.28 + Double(i) * 0.19).truncatingRemainder(dividingBy: 1.0)
                            let x = -ww * 0.42 + CGFloat(i % 5) * (ww * 0.20) + sin(CGFloat(t + Double(i))) * 3
                            let y = -wh * 0.44 + CGFloat(phase) * wh * 0.88
                            Circle()
                                .fill(Color.white.opacity(0.76))
                                .frame(width: i % 2 == 0 ? 3.5 : 2.5, height: i % 2 == 0 ? 3.5 : 2.5)
                                .offset(x: x, y: y)
                        }
                    case .windy:
                        let drift = reduceMotion ? 0 : CGFloat((t.truncatingRemainder(dividingBy: 4.0) / 4.0) * 18 - 9)
                        Capsule().fill(Color.white.opacity(0.16)).frame(width: ww * 0.45, height: 1.5).offset(x: drift, y: -wh * 0.08)
                        Capsule().fill(Color.white.opacity(0.14)).frame(width: ww * 0.36, height: 1.5).offset(x: -drift, y: wh * 0.12)
                    }
                }
                .frame(width: ww, height: wh)
                .clipped()
                .position(x: cx, y: cy)
            }
            .allowsHitTesting(false)
        }
    }
}

// MARK: - Seasonal & Holiday Room Decorations

struct SeasonalDecorOverlay: View {
    let season: NyxSeason
    let holiday: NyxHoliday?
    let imgRect: CGRect
    let overlayScale: CGFloat

    var body: some View {
        ZStack {
            // Subtle seasonal windowsill accent
            switch season {
            case .winter:
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color(red: 0.82, green: 0.92, blue: 1.0).opacity(0.32))
                    .frame(width: imgRect.width * 0.30, height: 4 * overlayScale)
                    .position(x: imgRect.minX + 0.268 * imgRect.width, y: imgRect.minY + 0.365 * imgRect.height)
            case .autumn:
                Image(systemName: "leaf.fill")
                    .font(.system(size: 13 * overlayScale))
                    .foregroundStyle(Color(red: 0.95, green: 0.56, blue: 0.22).opacity(0.85))
                    .position(x: imgRect.minX + 0.18 * imgRect.width, y: imgRect.minY + 0.365 * imgRect.height)
            case .spring:
                Image(systemName: "camera.macro")
                    .font(.system(size: 12 * overlayScale))
                    .foregroundStyle(Color(red: 1.0, green: 0.72, blue: 0.84).opacity(0.82))
                    .position(x: imgRect.minX + 0.18 * imgRect.width, y: imgRect.minY + 0.365 * imgRect.height)
            case .summer:
                Circle()
                    .fill(Color(red: 1.0, green: 0.92, blue: 0.52).opacity(0.75))
                    .frame(width: 5 * overlayScale, height: 5 * overlayScale)
                    .shadow(color: Color(red: 1.0, green: 0.90, blue: 0.44), radius: 5)
                    .position(x: imgRect.minX + 0.35 * imgRect.width, y: imgRect.minY + 0.29 * imgRect.height)
            }

            // Holiday accent on windowsill
            if let holiday {
                HStack(spacing: 4 * overlayScale) {
                    Image(systemName: holidaySymbol(holiday))
                        .font(.system(size: 13 * overlayScale, weight: .bold))
                        .foregroundStyle(holidayColor(holiday))
                }
                .padding(.horizontal, 7 * overlayScale)
                .padding(.vertical, 4 * overlayScale)
                .background(Color.black.opacity(0.45))
                .clipShape(Capsule())
                .position(x: imgRect.minX + 0.33 * imgRect.width, y: imgRect.minY + 0.365 * imgRect.height)
            }
        }
        .allowsHitTesting(false)
    }

    private func holidaySymbol(_ h: NyxHoliday) -> String {
        switch h {
        case .birthday: "crown.fill"
        case .halloween: "moon.stars.fill"
        case .purim: "theatermasks.fill"
        case .hanukkah: "flame.fill"
        case .newYear: "sparkles"
        }
    }

    private func holidayColor(_ h: NyxHoliday) -> Color {
        switch h {
        case .birthday: Color(red: 1.0, green: 0.88, blue: 0.44)
        case .halloween: Color(red: 1.0, green: 0.58, blue: 0.20)
        case .purim: Color(red: 0.92, green: 0.72, blue: 1.0)
        case .hanukkah: Color(red: 0.62, green: 0.84, blue: 1.0)
        case .newYear: Color(red: 1.0, green: 0.93, blue: 0.64)
        }
    }
}

// MARK: - Unbothered Black Cat View

struct BlackCatRoomView: View {
    @Bindable var controller: BlackCatController
    let imgRect: CGRect
    let overlayScale: CGFloat
    let reduceMotion: Bool
    let onTapCat: () -> Void
    @State private var breathe = false

    var body: some View {
        let spot = controller.currentSpot
        let cx = imgRect.minX + spot.u * imgRect.width
        let cy = imgRect.minY + spot.v * imgRect.height
        let width = 76 * overlayScale * spot.scale

        Button(action: onTapCat) {
            ZStack(alignment: .bottom) {
                Ellipse()
                    .fill(Color.black.opacity(0.36))
                    .frame(width: width * 0.86, height: 10 * overlayScale)
                    .offset(y: 2)

                Image(controller.pose.rawValue)
                    .resizable()
                    .scaledToFit()
                    .frame(width: width)
                    .scaleEffect(y: breathe && !reduceMotion ? 1.03 : 1.0, anchor: .bottom)
                    .rotationEffect(.degrees(controller.earTwitch ? -3.0 : 0.0), anchor: .bottom)
                    .animation(.spring(response: 0.22, dampingFraction: 0.5), value: controller.earTwitch)
            }
        }
        .buttonStyle(.plain)
        .position(x: cx, y: cy)
        .accessibilityLabel("Black cat, sleeping and ignoring you")
        .accessibilityHint("Tap to disturb the cat. It will not care.")
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 3.4).repeatForever(autoreverses: true)) {
                breathe = true
            }
        }
    }
}
