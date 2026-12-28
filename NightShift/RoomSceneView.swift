import SwiftUI

struct RoomSceneView: View {
    let expression: NyxExpression
    let accessory: NyxAccessory
    let hoodieColor: NyxHoodieColor

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var breathe = false

    private let wallTop = Color(red: 0.369, green: 0.318, blue: 0.659)    // #5e51a8
    private let wallMid = Color(red: 0.278, green: 0.235, blue: 0.518)    // #473c84
    private let wallLow = Color(red: 0.196, green: 0.161, blue: 0.388)    // #322963
    private let floorColor = Color(red: 0.337, green: 0.235, blue: 0.329) // #563c54
    private let trimColor = Color(red: 0.220, green: 0.153, blue: 0.247)  // #38273f
    private let cream = Color(red: 0.941, green: 0.882, blue: 0.784)      // #f0e1c8
    private let lampGold = Color(red: 1.000, green: 0.855, blue: 0.471)   // #ffda78
    private let moonCream = Color(red: 1.000, green: 0.914, blue: 0.690)  // #ffe9b0
    private let skyNight = Color(red: 0.055, green: 0.082, blue: 0.173)   // #0e152c
    private let shelfWood = Color(red: 0.831, green: 0.620, blue: 0.447)  // #d49e72
    private let rugOuter = Color(red: 0.710, green: 0.455, blue: 0.557)   // #b5748e
    private let rugInner = Color(red: 0.808, green: 0.561, blue: 0.651)   // #ce8fa6
    private let potColor = Color(red: 0.761, green: 0.384, blue: 0.235)   // #c2623c
    private let leafLight = Color(red: 0.322, green: 0.702, blue: 0.447)  // #52b372
    private let leafDark = Color(red: 0.220, green: 0.533, blue: 0.337)   // #388856

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let floorTop = h * 0.74

            ZStack(alignment: .topLeading) {
                // Wall gradient
                LinearGradient(
                    colors: [wallTop, wallMid, wallLow],
                    startPoint: .top,
                    endPoint: .bottom
                )

                // Soft warm glow from floor lamp
                RadialGradient(
                    colors: [lampGold.opacity(0.28), lampGold.opacity(0.08), .clear],
                    center: .init(x: 0.18, y: 0.52),
                    startRadius: 12,
                    endRadius: w * 0.58
                )

                // Subtle wall baseboard + floor
                VStack(spacing: 0) {
                    Spacer(minLength: floorTop)
                    Rectangle()
                        .fill(trimColor)
                        .frame(height: 8)
                    Rectangle()
                        .fill(floorColor)
                }

                // Circular night window (upper left)
                nightWindow(size: min(w * 0.38, 168))
                    .position(x: w * 0.29, y: h * 0.25)

                // Floating wooden shelves (upper right — decorative placeholder props)
                shelvesView(width: min(w * 0.39, 164))
                    .position(x: w * 0.74, y: h * 0.24)

                // Oval dusty-rose rug
                ZStack {
                    Ellipse()
                        .fill(rugOuter)
                        .frame(width: min(w * 0.80, 340), height: 74)
                    Ellipse()
                        .fill(rugInner)
                        .frame(width: min(w * 0.62, 260), height: 48)
                }
                .position(x: w * 0.50, y: floorTop + h * 0.12)

                // Floor lamp (left)
                floorLamp(height: min(h * 0.34, 195))
                    .position(x: w * 0.16, y: floorTop - min(h * 0.11, 64))

                // Potted plant (right)
                pottedPlant(scale: min(w / 390, 1.08))
                    .position(x: w * 0.85, y: floorTop - 6)

                // Nyx centered on the rug
                NyxView(
                    expression: expression,
                    accessory: accessory,
                    hoodieColor: hoodieColor,
                    detailLevel: .full
                )
                .frame(width: min(w * 0.54, 224))
                .position(x: w * 0.50, y: floorTop - h * 0.045 + (breathe ? -2.5 : 2.5))
                .shadow(color: Color.black.opacity(0.28), radius: 14, y: 10)
            }
            .frame(width: w, height: h)
            .clipped()
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 4.0).repeatForever(autoreverses: true)) {
                breathe = true
            }
        }
        .onChange(of: reduceMotion) { _, reduced in
            if reduced {
                breathe = false
            } else {
                withAnimation(.easeInOut(duration: 4.0).repeatForever(autoreverses: true)) {
                    breathe = true
                }
            }
        }
    }

    private func nightWindow(size: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(skyNight)

            // Soft moonlight glow inside glass
            RadialGradient(
                colors: [moonCream.opacity(0.26), .clear],
                center: .init(x: 0.66, y: 0.34),
                startRadius: 2,
                endRadius: size * 0.38
            )
            .clipShape(Circle())

            // Quiet stars
            Group {
                Circle().fill(.white.opacity(0.9)).frame(width: 3, height: 3)
                    .offset(x: -size * 0.24, y: -size * 0.14)
                Circle().fill(.white.opacity(0.7)).frame(width: 2.5, height: 2.5)
                    .offset(x: -size * 0.08, y: -size * 0.28)
                Circle().fill(.white.opacity(0.85)).frame(width: 2.5, height: 2.5)
                    .offset(x: -size * 0.16, y: size * 0.18)
                Circle().fill(.white.opacity(0.65)).frame(width: 2.2, height: 2.2)
                    .offset(x: size * 0.18, y: size * 0.22)
                Circle().fill(.white.opacity(0.75)).frame(width: 2.5, height: 2.5)
                    .offset(x: size * 0.26, y: -size * 0.16)
            }

            // Crescent moon
            NyxCrescentMoonShape()
                .fill(moonCream)
                .frame(width: size * 0.30, height: size * 0.30)
                .offset(x: size * 0.14, y: -size * 0.14)

            // Mullions
            Rectangle()
                .fill(cream)
                .frame(width: 5, height: size)
            Rectangle()
                .fill(cream)
                .frame(width: size, height: 5)

            // Outer circular frame
            Circle()
                .stroke(cream, lineWidth: 8)
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.22), radius: 10, y: 6)
        .accessibilityHidden(true)
    }

    private func shelvesView(width: CGFloat) -> some View {
        VStack(spacing: 42) {
            // Top shelf with decorative silhouettes
            VStack(spacing: 0) {
                HStack(alignment: .bottom, spacing: 18) {
                    // Little moon pebble silhouette
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.white.opacity(0.22))
                        .frame(width: 30, height: 20)
                    // Minimal books
                    HStack(alignment: .bottom, spacing: 3) {
                        RoundedRectangle(cornerRadius: 2).fill(Color(red: 0.72, green: 0.62, blue: 0.96).opacity(0.55))
                            .frame(width: 9, height: 28)
                        RoundedRectangle(cornerRadius: 2).fill(Color(red: 0.98, green: 0.78, blue: 0.50).opacity(0.55))
                            .frame(width: 8, height: 22)
                        RoundedRectangle(cornerRadius: 2).fill(Color(red: 0.60, green: 0.85, blue: 0.80).opacity(0.55))
                            .frame(width: 9, height: 25)
                    }
                }
                .padding(.bottom, 2)
                shelfPlank(width: width)
            }

            // Lower shelf
            VStack(spacing: 0) {
                HStack(alignment: .bottom, spacing: 22) {
                    // Tiny candle
                    VStack(spacing: 1) {
                        Ellipse()
                            .fill(lampGold.opacity(0.85))
                            .frame(width: 5, height: 8)
                        RoundedRectangle(cornerRadius: 2)
                            .fill(cream.opacity(0.72))
                            .frame(width: 12, height: 18)
                    }
                    // Empty space waiting for Step 5 finds
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(Color.white.opacity(0.10))
                        .frame(width: 34, height: 16)
                }
                .padding(.bottom, 2)
                shelfPlank(width: width)
            }
        }
        .accessibilityHidden(true)
    }

    private func shelfPlank(width: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 4, style: .continuous)
            .fill(shelfWood)
            .frame(width: width, height: 9)
            .shadow(color: .black.opacity(0.25), radius: 5, y: 4)
    }

    private func floorLamp(height: CGFloat) -> some View {
        VStack(spacing: 0) {
            // Trapezoid lampshade
            Path { p in
                p.move(to: CGPoint(x: 14, y: 0))
                p.addLine(to: CGPoint(x: 50, y: 0))
                p.addLine(to: CGPoint(x: 64, y: 48))
                p.addLine(to: CGPoint(x: 0, y: 48))
                p.closeSubpath()
            }
            .fill(
                LinearGradient(
                    colors: [moonCream, lampGold],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .frame(width: 64, height: 48)
            .shadow(color: lampGold.opacity(0.45), radius: 16)

            // Pole
            Rectangle()
                .fill(cream)
                .frame(width: 5.5, height: max(60, height - 60))

            // Base
            Ellipse()
                .fill(cream)
                .frame(width: 52, height: 12)
                .shadow(color: .black.opacity(0.25), radius: 4, y: 2)
        }
        .accessibilityHidden(true)
    }

    private func pottedPlant(scale: CGFloat) -> some View {
        VStack(spacing: -6) {
            // Leaves
            ZStack {
                Ellipse()
                    .fill(leafDark)
                    .frame(width: 24, height: 58)
                    .rotationEffect(.degrees(-22))
                    .offset(x: -14, y: -4)
                Ellipse()
                    .fill(leafLight)
                    .frame(width: 22, height: 64)
                    .rotationEffect(.degrees(18))
                    .offset(x: 13, y: -8)
                Ellipse()
                    .fill(leafLight.opacity(0.92))
                    .frame(width: 18, height: 46)
                    .rotationEffect(.degrees(-4))
                    .offset(x: -1, y: -14)
            }
            .frame(width: 68, height: 66)

            // Terracotta pot
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [potColor.opacity(1.0), potColor.opacity(0.78)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: 56, height: 58)
                .shadow(color: .black.opacity(0.24), radius: 6, y: 4)
        }
        .scaleEffect(scale)
        .accessibilityHidden(true)
    }
}
