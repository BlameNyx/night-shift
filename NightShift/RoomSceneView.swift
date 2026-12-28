import SwiftUI

struct RoomSceneView: View {
    let expression: NyxExpression
    let accessory: NyxAccessory
    let hoodieColor: NyxHoodieColor
    @Binding var pose: NyxPose

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var nyxPos = CGPoint(x: 0.50, y: 0.73) // normalized (x, y) on walkable room floor
    @State private var walkPhase: CGFloat = 0
    @State private var facingLeft = false
    @State private var breathe = false
    @State private var walkTask: Task<Void, Never>?

    private let wallTop = Color(red: 0.322, green: 0.275, blue: 0.588)    // #524696
    private let wallMid = Color(red: 0.220, green: 0.184, blue: 0.431)    // #382f6e
    private let wallLow = Color(red: 0.141, green: 0.114, blue: 0.302)    // #241d4d
    private let floorTopColor = Color(red: 0.306, green: 0.212, blue: 0.310)
    private let floorLowColor = Color(red: 0.212, green: 0.141, blue: 0.220)
    private let trimColor = Color(red: 0.188, green: 0.129, blue: 0.224)
    private let cream = Color(red: 0.941, green: 0.882, blue: 0.784)
    private let lampGold = Color(red: 1.000, green: 0.855, blue: 0.471)
    private let moonCream = Color(red: 1.000, green: 0.914, blue: 0.690)
    private let skyNight = Color(red: 0.055, green: 0.082, blue: 0.173)
    private let shelfWood = Color(red: 0.761, green: 0.549, blue: 0.396)
    private let deskWood = Color(red: 0.286, green: 0.188, blue: 0.255)
    private let deskTop = Color(red: 0.420, green: 0.278, blue: 0.325)
    private let cushionDark = Color(red: 0.220, green: 0.157, blue: 0.341)
    private let cushionRim = Color(red: 0.478, green: 0.369, blue: 0.722)
    private let rugOuter = Color(red: 0.678, green: 0.424, blue: 0.529)
    private let rugInner = Color(red: 0.780, green: 0.533, blue: 0.627)
    private let potColor = Color(red: 0.741, green: 0.369, blue: 0.231)
    private let leafLight = Color(red: 0.322, green: 0.702, blue: 0.447)
    private let leafDark = Color(red: 0.220, green: 0.533, blue: 0.337)

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let floorHorizon = h * 0.48
            let depthScale = max(0.86, min(1.12, 0.82 + (nyxPos.y - 0.50) * 0.72))
            let nyxHeight = min(max(w * 0.41, 148), 182) * depthScale

            ZStack(alignment: .topLeading) {
                // Back wall
                LinearGradient(
                    colors: [wallTop, wallMid, wallLow],
                    startPoint: .top,
                    endPoint: .bottom
                )

                // Warm glow from the left floor lamp
                RadialGradient(
                    colors: [lampGold.opacity(0.26), lampGold.opacity(0.06), .clear],
                    center: .init(x: 0.13, y: 0.40),
                    startRadius: 10,
                    endRadius: w * 0.56
                )

                // Walkable wood floor (lower half of the room)
                VStack(spacing: 0) {
                    Spacer(minLength: floorHorizon)
                    Rectangle()
                        .fill(trimColor)
                        .frame(height: 8)
                    ZStack {
                        LinearGradient(
                            colors: [floorTopColor, floorLowColor],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        floorPlanks(width: w, height: h - floorHorizon)
                    }
                }

                // Back-wall decor: circular night window, moon poster, floating shelves
                nightWindow(size: min(w * 0.32, 134))
                    .position(x: w * 0.24, y: h * 0.24)

                moonPoster(width: 44, height: 58)
                    .position(x: w * 0.50, y: h * 0.25)

                shelvesView(width: min(w * 0.34, 142))
                    .position(x: w * 0.78, y: h * 0.24)

                // Center wide dusty-rose rug (open walkable floor all around)
                ZStack {
                    Ellipse()
                        .fill(rugOuter)
                        .frame(width: min(w * 0.68, 286), height: 68)
                    Ellipse()
                        .fill(rugInner)
                        .frame(width: min(w * 0.52, 214), height: 44)
                }
                .position(x: w * 0.50, y: h * 0.74)

                // Left chill / reading zone: floor lamp + plush lounge cushion
                floorLamp(height: min(h * 0.28, 152))
                    .position(x: w * 0.11, y: floorHorizon - 6)

                loungeCushion(width: min(w * 0.30, 126))
                    .position(x: w * 0.23, y: floorHorizon + h * 0.11)

                // Right desk & plant zone
                deskCorner(width: min(w * 0.30, 128))
                    .position(x: w * 0.78, y: floorHorizon + h * 0.08)

                pottedPlant(scale: min(w / 420, 0.94))
                    .position(x: w * 0.91, y: floorHorizon + h * 0.17)

                // Full-body Tiny Nyx walking & doing activities inside the room
                NyxView(
                    expression: expression,
                    accessory: accessory,
                    hoodieColor: hoodieColor,
                    detailLevel: .fullBody,
                    pose: pose,
                    walkPhase: walkPhase
                )
                .frame(height: nyxHeight)
                .scaleEffect(x: facingLeft ? -1 : 1, y: 1)
                .position(
                    x: w * nyxPos.x,
                    y: h * nyxPos.y - nyxHeight * 0.42 + (breathe && pose != .walking ? -2.0 : 2.0)
                )
                .shadow(color: Color.black.opacity(0.24), radius: 10, y: 8)
                .allowsHitTesting(false)

                // Subtle hint pill at top-left
                Text("Tap floor to walk her around")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.white.opacity(0.72))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.black.opacity(0.28))
                    .clipShape(Capsule())
                    .padding(.top, 56)
                    .padding(.leading, 16)
                    .allowsHitTesting(false)
            }
            .contentShape(Rectangle())
            .gesture(
                SpatialTapGesture()
                    .onEnded { value in
                        let targetX = min(max(value.location.x / max(w, 1), 0.16), 0.84)
                        let rawY = value.location.y / max(h, 1)
                        guard rawY >= 0.47 else { return }
                        let targetY = min(max(rawY, 0.57), 0.88)
                        walkNyx(to: CGPoint(x: targetX, y: targetY))
                    }
            )
            .frame(width: w, height: h)
            .clipped()
        }
        .onAppear {
            startAmbientAnimations()
        }
        .onChange(of: pose) { _, newPose in
            moveToZone(for: newPose)
        }
        .onChange(of: reduceMotion) { _, reduced in
            if reduced {
                breathe = false
                walkPhase = 0
            } else {
                startAmbientAnimations()
            }
        }
        .onDisappear {
            walkTask?.cancel()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Nyx's room. Nyx is \(pose.displayName.lowercased()) and \(expression.displayName.lowercased()).")
    }

    private func startAmbientAnimations() {
        guard !reduceMotion else { return }
        withAnimation(.easeInOut(duration: 3.8).repeatForever(autoreverses: true)) {
            breathe = true
        }
        if pose == .walking {
            startWalkStrideLoop()
        }
    }

    private func startWalkStrideLoop() {
        guard !reduceMotion else {
            walkPhase = 0
            return
        }
        walkPhase = -1
        withAnimation(.easeInOut(duration: 0.36).repeatForever(autoreverses: true)) {
            walkPhase = 1
        }
    }

    private func walkNyx(to target: CGPoint) {
        walkTask?.cancel()
        let dx = target.x - nyxPos.x
        let dy = target.y - nyxPos.y
        let distance = hypot(dx, dy)
        guard distance > 0.02 else { return }

        facingLeft = dx < -0.02

        if reduceMotion {
            nyxPos = target
            pose = .standing
            walkPhase = 0
            return
        }

        let duration = min(max(Double(distance) * 2.2, 0.65), 1.75)
        pose = .walking
        startWalkStrideLoop()

        withAnimation(.easeInOut(duration: duration)) {
            nyxPos = target
        }

        walkTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(Int(duration * 1000)))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.2)) {
                walkPhase = 0
            }
            pose = .standing
        }
    }

    private func moveToZone(for newPose: NyxPose) {
        guard newPose != .walking else {
            startWalkStrideLoop()
            return
        }
        walkTask?.cancel()
        walkPhase = 0

        let destination: CGPoint? = switch newPose {
        case .reading: CGPoint(x: 0.24, y: 0.65)
        case .sleeping: CGPoint(x: 0.24, y: 0.64)
        case .sitting: CGPoint(x: 0.50, y: 0.74)
        case .standing, .walking: nil
        }

        guard let destination else { return }
        facingLeft = false
        if reduceMotion {
            nyxPos = destination
        } else {
            withAnimation(.easeInOut(duration: 0.7)) {
                nyxPos = destination
            }
        }
    }

    // MARK: - Room Furnishings & Activity Zones

    private func floorPlanks(width: CGFloat, height: CGFloat) -> some View {
        Path { p in
            let rows = 5
            for i in 1..<rows {
                let y = height * CGFloat(i) / CGFloat(rows)
                p.move(to: CGPoint(x: 0, y: y))
                p.addLine(to: CGPoint(x: width, y: y))
            }
            let topCols = 6
            for j in 1..<topCols {
                let xTop = width * CGFloat(j) / CGFloat(topCols)
                let spread = (xTop - width * 0.5) * 1.48
                p.move(to: CGPoint(x: xTop, y: 0))
                p.addLine(to: CGPoint(x: width * 0.5 + spread, y: height))
            }
        }
        .stroke(Color.black.opacity(0.16), lineWidth: 1)
        .accessibilityHidden(true)
    }

    private func nightWindow(size: CGFloat) -> some View {
        ZStack {
            Circle().fill(skyNight)
            RadialGradient(
                colors: [moonCream.opacity(0.28), .clear],
                center: .init(x: 0.66, y: 0.34),
                startRadius: 2,
                endRadius: size * 0.4
            )
            .clipShape(Circle())

            Group {
                Circle().fill(.white.opacity(0.9)).frame(width: 2.6, height: 2.6)
                    .offset(x: -size * 0.24, y: -size * 0.14)
                Circle().fill(.white.opacity(0.7)).frame(width: 2.2, height: 2.2)
                    .offset(x: -size * 0.08, y: -size * 0.28)
                Circle().fill(.white.opacity(0.85)).frame(width: 2.4, height: 2.4)
                    .offset(x: -size * 0.16, y: size * 0.18)
                Circle().fill(.white.opacity(0.65)).frame(width: 2.0, height: 2.0)
                    .offset(x: size * 0.18, y: size * 0.22)
                Circle().fill(.white.opacity(0.75)).frame(width: 2.2, height: 2.2)
                    .offset(x: size * 0.26, y: -size * 0.16)
            }

            NyxCrescentMoonShape()
                .fill(moonCream)
                .frame(width: size * 0.30, height: size * 0.30)
                .offset(x: size * 0.14, y: -size * 0.14)

            Rectangle().fill(cream).frame(width: 4.5, height: size)
            Rectangle().fill(cream).frame(width: size, height: 4.5)
            Circle().stroke(cream, lineWidth: 7)
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.22), radius: 8, y: 4)
        .accessibilityHidden(true)
    }

    private func moonPoster(width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(Color(red: 0.12, green: 0.09, blue: 0.22))
                .frame(width: width, height: height)
                .overlay(
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .stroke(cream.opacity(0.45), lineWidth: 1.5)
                )
            NyxCrescentMoonShape()
                .fill(moonCream.opacity(0.85))
                .frame(width: 20, height: 20)
                .offset(y: -4)
            Capsule()
                .fill(Color.white.opacity(0.35))
                .frame(width: 22, height: 2.5)
                .offset(y: 16)
        }
        .shadow(color: .black.opacity(0.2), radius: 4, y: 2)
        .accessibilityHidden(true)
    }

    private func shelvesView(width: CGFloat) -> some View {
        VStack(spacing: 34) {
            VStack(spacing: 0) {
                HStack(alignment: .bottom, spacing: 14) {
                    RoundedRectangle(cornerRadius: 5)
                        .fill(Color.white.opacity(0.20))
                        .frame(width: 26, height: 18)
                    HStack(alignment: .bottom, spacing: 3) {
                        RoundedRectangle(cornerRadius: 2).fill(Color(red: 0.72, green: 0.62, blue: 0.96).opacity(0.58))
                            .frame(width: 8, height: 24)
                        RoundedRectangle(cornerRadius: 2).fill(Color(red: 0.98, green: 0.78, blue: 0.50).opacity(0.58))
                            .frame(width: 7, height: 18)
                        RoundedRectangle(cornerRadius: 2).fill(Color(red: 0.60, green: 0.85, blue: 0.80).opacity(0.58))
                            .frame(width: 8, height: 21)
                    }
                }
                .padding(.bottom, 2)
                RoundedRectangle(cornerRadius: 4)
                    .fill(shelfWood)
                    .frame(width: width, height: 8)
                    .shadow(color: .black.opacity(0.24), radius: 4, y: 3)
            }

            VStack(spacing: 0) {
                HStack(alignment: .bottom, spacing: 18) {
                    VStack(spacing: 1) {
                        Ellipse().fill(lampGold.opacity(0.85)).frame(width: 5, height: 7)
                        RoundedRectangle(cornerRadius: 2).fill(cream.opacity(0.72)).frame(width: 11, height: 15)
                    }
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.10))
                        .frame(width: 28, height: 14)
                }
                .padding(.bottom, 2)
                RoundedRectangle(cornerRadius: 4)
                    .fill(shelfWood)
                    .frame(width: width, height: 8)
                    .shadow(color: .black.opacity(0.24), radius: 4, y: 3)
            }
        }
        .accessibilityHidden(true)
    }

    private func loungeCushion(width: CGFloat) -> some View {
        ZStack {
            // Soft base cushion / beanbag chair
            Capsule()
                .fill(cushionDark)
                .frame(width: width, height: 42)
                .overlay(
                    Capsule()
                        .stroke(cushionRim.opacity(0.45), lineWidth: 2)
                )
            // Backrest pillow
            Ellipse()
                .fill(Color(red: 0.28, green: 0.20, blue: 0.44))
                .frame(width: width * 0.72, height: 34)
                .offset(x: -width * 0.08, y: -18)
        }
        .shadow(color: .black.opacity(0.26), radius: 8, y: 6)
        .accessibilityHidden(true)
    }

    private func deskCorner(width: CGFloat) -> some View {
        VStack(spacing: 0) {
            // Tiny desk lamp + closed notebook silhouette
            HStack(alignment: .bottom, spacing: 24) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color(red: 0.65, green: 0.56, blue: 0.95).opacity(0.65))
                    .frame(width: 30, height: 7)
                VStack(spacing: 0) {
                    Path { p in
                        p.move(to: CGPoint(x: 4, y: 0))
                        p.addLine(to: CGPoint(x: 16, y: 0))
                        p.addLine(to: CGPoint(x: 20, y: 12))
                        p.addLine(to: CGPoint(x: 0, y: 12))
                        p.closeSubpath()
                    }
                    .fill(lampGold)
                    .frame(width: 20, height: 12)
                    .shadow(color: lampGold.opacity(0.45), radius: 8)
                    Rectangle().fill(cream.opacity(0.9)).frame(width: 3, height: 12)
                }
            }
            .padding(.bottom, 1)

            // Desk top
            RoundedRectangle(cornerRadius: 5)
                .fill(deskTop)
                .frame(width: width, height: 11)
            // Legs + drawer
            HStack(spacing: width * 0.56) {
                Rectangle().fill(deskWood).frame(width: 8, height: 34)
                Rectangle().fill(deskWood).frame(width: 8, height: 34)
            }
        }
        .shadow(color: .black.opacity(0.26), radius: 8, y: 6)
        .accessibilityHidden(true)
    }

    private func floorLamp(height: CGFloat) -> some View {
        VStack(spacing: 0) {
            Path { p in
                p.move(to: CGPoint(x: 10, y: 0))
                p.addLine(to: CGPoint(x: 34, y: 0))
                p.addLine(to: CGPoint(x: 44, y: 34))
                p.addLine(to: CGPoint(x: 0, y: 34))
                p.closeSubpath()
            }
            .fill(LinearGradient(colors: [moonCream, lampGold], startPoint: .top, endPoint: .bottom))
            .frame(width: 44, height: 34)
            .shadow(color: lampGold.opacity(0.45), radius: 14)

            Rectangle().fill(cream).frame(width: 4.5, height: max(50, height - 42))
            Ellipse().fill(cream).frame(width: 36, height: 9)
        }
        .accessibilityHidden(true)
    }

    private func pottedPlant(scale: CGFloat) -> some View {
        VStack(spacing: -5) {
            ZStack {
                Ellipse().fill(leafDark).frame(width: 18, height: 44).rotationEffect(.degrees(-22)).offset(x: -10, y: -3)
                Ellipse().fill(leafLight).frame(width: 17, height: 48).rotationEffect(.degrees(18)).offset(x: 10, y: -6)
                Ellipse().fill(leafLight.opacity(0.92)).frame(width: 14, height: 34).rotationEffect(.degrees(-4)).offset(x: 0, y: -10)
            }
            .frame(width: 52, height: 50)

            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(LinearGradient(colors: [potColor, potColor.opacity(0.76)], startPoint: .leading, endPoint: .trailing))
                .frame(width: 40, height: 42)
                .shadow(color: .black.opacity(0.24), radius: 5, y: 4)
        }
        .scaleEffect(scale)
        .accessibilityHidden(true)
    }
}
