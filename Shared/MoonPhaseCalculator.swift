import Foundation

public struct MoonPhaseInfo: Equatable, Sendable {
    public let cycleFraction: Double
    public let illumination: Double
    public let ageDays: Double
    public let phaseName: String

    public var illuminationPercent: Int {
        Int((illumination * 100.0).rounded())
    }

    public init(cycleFraction: Double, illumination: Double, ageDays: Double, phaseName: String) {
        self.cycleFraction = cycleFraction
        self.illumination = illumination
        self.ageDays = ageDays
        self.phaseName = phaseName
    }
}

/// Pure `Foundation` astronomical moon phase calculator (zero network or location required).
public enum MoonPhaseCalculator {
    /// Reference New Moon epoch: 2000-01-06T18:14:00Z.
    public static let referenceNewMoonUnix: TimeInterval = 947_182_440
    public static let synodicMonthDays: Double = 29.53058867
    public static let synodicMonthSeconds: TimeInterval = synodicMonthDays * 86_400.0

    public static func phase(for date: Date = .now) -> MoonPhaseInfo {
        let elapsed = date.timeIntervalSince1970 - referenceNewMoonUnix
        var fraction = (elapsed / synodicMonthSeconds).truncatingRemainder(dividingBy: 1.0)
        if fraction < 0 {
            fraction += 1.0
        }

        let illumination = max(0.0, min(1.0, (1.0 - cos(2.0 * .pi * fraction)) * 0.5))
        let ageDays = fraction * synodicMonthDays
        let phaseName = name(forCycleFraction: fraction)

        return MoonPhaseInfo(
            cycleFraction: fraction,
            illumination: illumination,
            ageDays: ageDays,
            phaseName: phaseName
        )
    }

    private static func name(forCycleFraction fraction: Double) -> String {
        switch fraction {
        case 0.0..<0.03125, 0.96875...1.0:
            return "New Moon"
        case 0.03125..<0.21875:
            return "Waxing Crescent"
        case 0.21875..<0.28125:
            return "First Quarter"
        case 0.28125..<0.46875:
            return "Waxing Gibbous"
        case 0.46875..<0.53125:
            return "Full Moon"
        case 0.53125..<0.71875:
            return "Waning Gibbous"
        case 0.71875..<0.78125:
            return "Last Quarter"
        default:
            return "Waning Crescent"
        }
    }
}
