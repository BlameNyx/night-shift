import SwiftUI

enum RoomHotspot: String, Identifiable, CaseIterable {
    case window
    case shelves
    case outfits
    case diary
    case phone

    var id: String { rawValue }

    var centerUV: CGPoint {
        switch self {
        case .window: CGPoint(x: 0.268, y: 0.268)
        case .shelves: CGPoint(x: 0.765, y: 0.295)
        case .outfits: CGPoint(x: 0.785, y: 0.505)
        case .diary: CGPoint(x: 0.895, y: 0.825)
        case .phone: CGPoint(x: 0.825, y: 0.798)
        }
    }

    var sizeUV: CGSize {
        switch self {
        case .window: CGSize(width: 0.36, height: 0.21)
        case .shelves: CGSize(width: 0.34, height: 0.19)
        case .outfits: CGSize(width: 0.18, height: 0.15)
        case .diary: CGSize(width: 0.18, height: 0.11)
        case .phone: CGSize(width: 0.12, height: 0.10)
        }
    }

    var hintLabel: String {
        switch self {
        case .window: "Moon"
        case .shelves: "Shelf"
        case .outfits: "Outfits"
        case .diary: "Diary"
        case .phone: "Chat"
        }
    }

    var hintOffsetY: CGFloat {
        switch self {
        case .window: 82
        case .shelves: 70
        case .outfits: 46
        case .diary: 34
        case .phone: -28
        }
    }

    func accessibilityLabel(moonPhaseName: String) -> String {
        switch self {
        case .window: "Night window, \(moonPhaseName)"
        case .shelves: "Shelves"
        case .outfits: "Outfits wall hanger"
        case .diary: "Diary"
        case .phone: "Her phone"
        }
    }

    var accessibilityHint: String {
        switch self {
        case .window: "Shows tonight's real moon phase"
        case .shelves: "Opens her shelf finds"
        case .outfits: "Choose Nyx's outfit and hoodie color"
        case .diary: "Opens nightly diary and 4 AM thoughts"
        case .phone: "Talk to Nyx"
        }
    }
}

/// Draws the true astronomical moon phase directly inside the window glass,
/// cleanly covering the static painted crescent in `RoomBackground.jpg`.
struct RealMoonPhaseView: View {
    let phase: MoonPhaseInfo
    let diameter: CGFloat

    private let skyMask = Color(red: 0.122, green: 0.137, blue: 0.278)
    private let earthshine = Color(red: 0.175, green: 0.190, blue: 0.340)
    private let moonlight = Color(red: 1.000, green: 0.914, blue: 0.690) // #ffe9b0

    var body: some View {
        ZStack {
            // Cover static crescent cleanly with matching night sky
            Circle()
                .fill(skyMask)
                .frame(width: diameter * 1.48, height: diameter * 1.48)

            // Soft outer glow scaled by illumination
            Circle()
                .fill(moonlight.opacity(0.08 + phase.illumination * 0.24))
                .frame(width: diameter * 1.42, height: diameter * 1.42)
                .blur(radius: diameter * 0.22)

            // Faint earthshine disc so New Moon is still subtly readable
            Circle()
                .fill(earthshine)
                .frame(width: diameter, height: diameter)
                .overlay(
                    Circle().stroke(moonlight.opacity(0.18), lineWidth: 0.8)
                )

            // Sunlit portion drawn from exact astronomical phase fraction
            MoonLitShape(cycleFraction: phase.cycleFraction)
                .fill(moonlight)
                .frame(width: diameter, height: diameter)
                .shadow(color: moonlight.opacity(0.35), radius: diameter * 0.12)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(phase.phaseName), \(phase.illuminationPercent) percent illuminated")
    }
}

private struct MoonLitShape: Shape {
    let cycleFraction: Double

    func path(in rect: CGRect) -> Path {
        let r = min(rect.width, rect.height) * 0.5
        let cx = rect.midX
        let cy = rect.midY
        let f = cycleFraction
        var p = Path()

        // New moon threshold
        if f < 0.01 || f > 0.99 {
            return p
        }
        // Full moon threshold
        if abs(f - 0.5) < 0.01 {
            p.addEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
            return p
        }

        let isWaxing = f < 0.5
        // Cosine of phase angle maps 0->1 (new), 0.25->0 (quarter), 0.5->-1 (full)
        let cosAngle = cos(2.0 * .pi * f)
        let rx = abs(cosAngle) * r
        let steps = 36

        if isWaxing {
            // Right semicircle from top to bottom
            p.move(to: CGPoint(x: cx, y: cy - r))
            for i in 1...steps {
                let theta = -Double.pi * 0.5 + (Double.pi * Double(i) / Double(steps))
                p.addLine(to: CGPoint(x: cx + r * CGFloat(cos(theta)), y: cy + r * CGFloat(sin(theta))))
            }
            // Terminator from bottom back to top
            let sign: CGFloat = cosAngle >= 0 ? 1 : -1
            for i in 1...steps {
                let theta = Double.pi * 0.5 - (Double.pi * Double(i) / Double(steps))
                p.addLine(to: CGPoint(x: cx + sign * rx * CGFloat(cos(theta)), y: cy + r * CGFloat(sin(theta))))
            }
        } else {
            // Left semicircle from top to bottom
            p.move(to: CGPoint(x: cx, y: cy - r))
            for i in 1...steps {
                let theta = -Double.pi * 0.5 - (Double.pi * Double(i) / Double(steps))
                p.addLine(to: CGPoint(x: cx + r * CGFloat(cos(theta)), y: cy + r * CGFloat(sin(theta))))
            }
            // Terminator from bottom back to top
            let sign: CGFloat = cosAngle >= 0 ? -1 : 1
            for i in 1...steps {
                let theta = Double.pi * 0.5 + (Double.pi * Double(i) / Double(steps))
                p.addLine(to: CGPoint(x: cx + sign * rx * CGFloat(cos(theta)), y: cy + r * CGFloat(sin(theta))))
            }
        }

        p.closeSubpath()
        return p
    }
}

/// Cute ink-outlined wall hook and lavender hanger with a folded gothic garment on the right wall.
struct WallOutfitHangerView: View {
    let scale: CGFloat
    private let ink = Color(red: 0.078, green: 0.055, blue: 0.122)

    var body: some View {
        ZStack {
            // Wooden peg / hook plate
            RoundedRectangle(cornerRadius: 4 * scale)
                .fill(Color(red: 0.44, green: 0.30, blue: 0.24))
                .frame(width: 24 * scale, height: 10 * scale)
                .overlay(RoundedRectangle(cornerRadius: 4 * scale).stroke(ink, lineWidth: 1.5 * scale))
                .offset(y: -26 * scale)

            Circle()
                .fill(Color(red: 0.90, green: 0.78, blue: 0.52))
                .frame(width: 7 * scale, height: 7 * scale)
                .overlay(Circle().stroke(ink, lineWidth: 1.2 * scale))
                .offset(y: -26 * scale)

            // Wire hanger triangle
            Path { p in
                p.move(to: CGPoint(x: 24 * scale, y: -23 * scale))
                p.addLine(to: CGPoint(x: 24 * scale, y: -15 * scale))
                p.addLine(to: CGPoint(x: 6 * scale, y: -3 * scale))
                p.addLine(to: CGPoint(x: 42 * scale, y: -3 * scale))
                p.addLine(to: CGPoint(x: 24 * scale, y: -15 * scale))
            }
            .stroke(Color(red: 0.76, green: 0.70, blue: 0.96), style: StrokeStyle(lineWidth: 2.0 * scale, lineCap: .round, lineJoin: .round))
            .frame(width: 48 * scale, height: 60 * scale)

            // Tiny folded gothic hoodie/dress silhouette on hanger
            RoundedRectangle(cornerRadius: 8 * scale, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(red: 0.19, green: 0.15, blue: 0.28), Color(red: 0.11, green: 0.09, blue: 0.18)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 38 * scale, height: 32 * scale)
                .overlay(
                    RoundedRectangle(cornerRadius: 8 * scale, style: .continuous)
                        .stroke(ink, lineWidth: 1.8 * scale)
                )
                .offset(y: 12 * scale)

            NyxCrescentMoonShape()
                .fill(Color(red: 1.00, green: 0.88, blue: 0.54))
                .frame(width: 9 * scale, height: 9 * scale)
                .offset(y: 11 * scale)
        }
        .shadow(color: .black.opacity(0.32), radius: 5 * scale, y: 4 * scale)
    }
}

/// Cute ink-outlined dark-violet smartphone resting on the desk beside the diary notebook.
struct DeskPhoneView: View {
    let scale: CGFloat
    private let ink = Color(red: 0.078, green: 0.055, blue: 0.122)

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 5 * scale, style: .continuous)
                .fill(Color(red: 0.14, green: 0.11, blue: 0.24))
                .frame(width: 17 * scale, height: 27 * scale)
                .overlay(
                    RoundedRectangle(cornerRadius: 5 * scale, style: .continuous)
                        .stroke(ink, lineWidth: 1.6 * scale)
                )
            RoundedRectangle(cornerRadius: 3 * scale, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(red: 0.44, green: 0.36, blue: 0.72).opacity(0.85), Color(red: 0.22, green: 0.18, blue: 0.38)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 12.5 * scale, height: 21 * scale)
            Circle()
                .fill(Color(red: 1.00, green: 0.89, blue: 0.49).opacity(0.85))
                .frame(width: 3.5 * scale, height: 3.5 * scale)
                .offset(y: -4 * scale)
        }
        .rotationEffect(.degrees(-14))
        .shadow(color: Color(red: 0.62, green: 0.54, blue: 0.96).opacity(0.30), radius: 6 * scale)
    }
}

/// Ultra-calm candle & desk lamp glow halos (slow single breath, never flashes, off under Reduce Motion).
/// Mirrors real Home Assistant room lights when the NAS bridge is connected.
struct RoomAmbientWarmthOverlay: View {
    let imgRect: CGRect
    let liveLights: NASLightState?
    let reduceMotion: Bool
    @State private var glow = false

    private let defaultWarmAmber = Color(red: 1.00, green: 0.82, blue: 0.46)

    private var isMirroredLightsOff: Bool {
        guard let liveLights, liveLights.configured else { return false }
        return !liveLights.isOn
    }

    private var brightnessFactor: Double {
        guard let liveLights, liveLights.configured else { return 1.0 }
        guard liveLights.isOn else { return 0.0 }
        let pct = Double(liveLights.brightnessPercent ?? 100)
        return max(0.25, min(1.0, pct / 100.0))
    }

    private var lampColor: Color {
        guard let rgb = liveLights?.rgbColor, rgb.count == 3 else {
            return defaultWarmAmber
        }
        return Color(
            red: Double(rgb[0]) / 255.0,
            green: Double(rgb[1]) / 255.0,
            blue: Double(rgb[2]) / 255.0
        )
    }

    var body: some View {
        ZStack {
            // Subtle room veil when real lights are turned off (or gentle tint when colored lights are on)
            if isMirroredLightsOff {
                Rectangle()
                    .fill(Color(red: 0.03, green: 0.02, blue: 0.09).opacity(0.46))
                    .frame(width: imgRect.width, height: imgRect.height)
                    .position(x: imgRect.midX, y: imgRect.midY)
                    .animation(.easeInOut(duration: 0.8), value: isMirroredLightsOff)
            } else if liveLights?.rgbColor != nil {
                Rectangle()
                    .fill(lampColor.opacity(0.08 * brightnessFactor))
                    .frame(width: imgRect.width, height: imgRect.height)
                    .position(x: imgRect.midX, y: imgRect.midY)
                    .animation(.easeInOut(duration: 0.8), value: brightnessFactor)
            }

            // Shelf candle halo (always gently glowing even when lamps are off)
            Circle()
                .fill(
                    RadialGradient(
                        colors: [defaultWarmAmber.opacity(glow ? 0.34 : 0.20), defaultWarmAmber.opacity(0)],
                        center: .center,
                        startRadius: 2,
                        endRadius: imgRect.width * 0.14
                    )
                )
                .frame(width: imgRect.width * 0.28, height: imgRect.width * 0.28)
                .position(
                    x: imgRect.minX + 0.765 * imgRect.width,
                    y: imgRect.minY + 0.310 * imgRect.height
                )

            // Desk lamp halo (mirrors real lights on/off, brightness, and RGB color)
            if !isMirroredLightsOff {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                lampColor.opacity((glow ? 0.28 : 0.18) * brightnessFactor),
                                lampColor.opacity(0)
                            ],
                            center: .center,
                            startRadius: 2,
                            endRadius: imgRect.width * 0.18
                        )
                    )
                    .frame(width: imgRect.width * 0.36, height: imgRect.width * 0.36)
                    .position(
                        x: imgRect.minX + 0.905 * imgRect.width,
                        y: imgRect.minY + 0.745 * imgRect.height
                    )

                // Standing lamp halo near floor chair
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                lampColor.opacity((glow ? 0.22 : 0.14) * brightnessFactor),
                                lampColor.opacity(0)
                            ],
                            center: .center,
                            startRadius: 2,
                            endRadius: imgRect.width * 0.20
                        )
                    )
                    .frame(width: imgRect.width * 0.40, height: imgRect.width * 0.40)
                    .position(
                        x: imgRect.minX + 0.165 * imgRect.width,
                        y: imgRect.minY + 0.675 * imgRect.height
                    )
            }
        }
        .allowsHitTesting(false)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 3.6).repeatForever(autoreverses: true)) {
                glow = true
            }
        }
        .onChange(of: reduceMotion) { _, reduced in
            if reduced {
                glow = false
            } else {
                withAnimation(.easeInOut(duration: 3.6).repeatForever(autoreverses: true)) {
                    glow = true
                }
            }
        }
    }
}

/// Calm atmospheric wisps reflecting the user's real Home Assistant A/C state (`climate.*`).
struct RoomACOverlay: View {
    let ac: NASClimateState
    let imgRect: CGRect
    let reduceMotion: Bool
    @State private var drift = false

    private var isHeating: Bool {
        ac.mode.lowercased() == "heat"
    }

    private var tintColor: Color {
        isHeating
            ? Color(red: 1.00, green: 0.66, blue: 0.36)
            : Color(red: 0.52, green: 0.88, blue: 1.00)
    }

    var body: some View {
        ZStack {
            if ac.configured && ac.isOn {
                // Very subtle atmospheric tint
                LinearGradient(
                    colors: [tintColor.opacity(0.11), Color.clear],
                    startPoint: .top,
                    endPoint: .center
                )
                .frame(width: imgRect.width, height: imgRect.height)
                .position(x: imgRect.midX, y: imgRect.midY)

                // Slow drifting air wisps from upper wall
                if !reduceMotion {
                    ForEach(0..<3, id: \.self) { idx in
                        Capsule()
                            .fill(tintColor.opacity(drift ? 0.18 : 0.05))
                            .frame(width: imgRect.width * 0.14, height: 3)
                            .position(
                                x: imgRect.minX + (0.46 + CGFloat(idx) * 0.11) * imgRect.width,
                                y: imgRect.minY + (0.14 + CGFloat(idx) * 0.04) * imgRect.height + (drift ? 28 : 0)
                            )
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 3.4).repeatForever(autoreverses: true)) {
                drift = true
            }
        }
        .onChange(of: reduceMotion) { _, reduced in
            if reduced {
                drift = false
            } else {
                withAnimation(.easeInOut(duration: 3.4).repeatForever(autoreverses: true)) {
                    drift = true
                }
            }
        }
    }
}
