import SwiftUI

struct BalconyView: View {
    let moonPhase: MoonPhaseInfo
    let outfit: NyxOutfit
    let hoodieColor: NyxHoodieColor
    let weather: LiveWeatherSnapshot?
    let isCatEnabled: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var twinkle = false

    private let stars: [(x: CGFloat, y: CGFloat, r: CGFloat)] = [
        (0.10, 0.12, 2.2), (0.22, 0.08, 1.4), (0.35, 0.18, 1.8), (0.48, 0.07, 2.0),
        (0.62, 0.15, 1.5), (0.76, 0.10, 2.4), (0.88, 0.17, 1.6), (0.14, 0.27, 1.5),
        (0.28, 0.32, 2.1), (0.54, 0.28, 1.6), (0.82, 0.30, 1.9), (0.92, 0.25, 1.3),
        (0.06, 0.40, 1.6), (0.42, 0.38, 1.4), (0.68, 0.39, 1.8), (0.18, 0.48, 1.4),
    ]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack(alignment: .topLeading) {
                // Deep twilight sky gradient
                LinearGradient(
                    colors: [
                        Color(red: 0.055, green: 0.062, blue: 0.165),
                        Color(red: 0.115, green: 0.105, blue: 0.255),
                        Color(red: 0.165, green: 0.125, blue: 0.295)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                // Starfield
                ForEach(Array(stars.enumerated()), id: \.offset) { idx, s in
                    Circle()
                        .fill(Color(red: 1.0, green: 0.96, blue: 0.85).opacity(reduceMotion ? 0.8 : (twinkle ? (idx % 2 == 0 ? 0.95 : 0.42) : (idx % 2 == 0 ? 0.42 : 0.95))))
                        .frame(width: s.r * 2, height: s.r * 2)
                        .position(x: w * s.x, y: h * s.y)
                }

                // Real Moon Phase
                RealMoonPhaseView(phase: moonPhase, diameter: min(w * 0.26, 108))
                    .position(x: w * 0.72, y: h * 0.22)

                // Distant night city skyline silhouette
                Path { p in
                    let base = h * 0.68
                    p.move(to: CGPoint(x: 0, y: h))
                    p.addLine(to: CGPoint(x: 0, y: base - 40))
                    let skyline: [(CGFloat, CGFloat)] = [
                        (0.08, 40), (0.14, 90), (0.24, 90), (0.24, 52),
                        (0.36, 52), (0.36, 118), (0.48, 118), (0.48, 66),
                        (0.62, 66), (0.62, 102), (0.74, 102), (0.74, 48),
                        (0.86, 48), (0.86, 84), (1.0, 84)
                    ]
                    for (fx, bh) in skyline {
                        p.addLine(to: CGPoint(x: w * fx, y: base - bh))
                    }
                    p.addLine(to: CGPoint(x: w, y: h))
                    p.closeSubpath()
                }
                .fill(Color(red: 0.06, green: 0.05, blue: 0.13))

                // Balcony floor slab & iron railing
                Rectangle()
                    .fill(Color(red: 0.11, green: 0.09, blue: 0.18))
                    .frame(width: w, height: h * 0.30)
                    .position(x: w * 0.5, y: h * 0.85)

                // Wrought iron bars
                ForEach(0..<10, id: \.self) { i in
                    Rectangle()
                        .fill(Color(red: 0.05, green: 0.04, blue: 0.09))
                        .frame(width: 5, height: h * 0.14)
                        .position(x: w * (0.05 + CGFloat(i) * 0.10), y: h * 0.65)
                }
                Rectangle()
                    .fill(Color(red: 0.06, green: 0.05, blue: 0.11))
                    .frame(width: w, height: 10)
                    .position(x: w * 0.5, y: h * 0.58)

                // Nyx enjoying the balcony air
                NyxView(
                    expression: .sleepy,
                    accessory: .none,
                    outfit: outfit,
                    hoodieColor: hoodieColor,
                    detailLevel: .fullBody,
                    pose: .standing
                )
                .frame(height: h * 0.30)
                .position(x: w * 0.36, y: h * 0.67)

                // Black cat loafing on the balcony railing
                if isCatEnabled {
                    Image("BlackCat_loaf")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 78)
                        .position(x: w * 0.72, y: h * 0.552)
                        .accessibilityLabel("Black cat loafing on the balcony railing")
                }

                // Real weather rain/snow over balcony when enabled
                if let weather, weather.kind == .rain || weather.kind == .drizzle || weather.kind == .snow {
                    WindowWeatherOverlay(
                        weather: weather,
                        imgRect: CGRect(x: 0, y: 0, width: w, height: h),
                        reduceMotion: reduceMotion
                    )
                    .opacity(0.65)
                }

                // Top floating bar
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Label("Back Inside", systemImage: "chevron.left")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.black.opacity(0.48))
                            .clipShape(Capsule())
                    }
                    .accessibilityLabel("Return inside Nyx's room")

                    Spacer()

                    if let weather {
                        HStack(spacing: 6) {
                            Image(systemName: weather.symbolName)
                                .foregroundStyle(Color(red: 1.0, green: 0.89, blue: 0.49))
                            Text("\(weather.tempText) \(weather.conditionDescription)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.92))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Color.black.opacity(0.48))
                        .clipShape(Capsule())
                    } else {
                        Text(moonPhase.phaseName)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.88))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Color.black.opacity(0.48))
                            .clipShape(Capsule())
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 56)

                // Required Apple Weather attribution if live weather is displayed
                if let weather, let legal = weather.legalPageURL {
                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            Link(destination: legal) {
                                HStack(spacing: 4) {
                                    Image(systemName: "applelogo")
                                    Text("Weather")
                                }
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.75))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Color.black.opacity(0.42))
                                .clipShape(Capsule())
                            }
                        }
                        .padding(16)
                    }
                }
            }
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true)) {
                twinkle = true
            }
        }
    }
}
