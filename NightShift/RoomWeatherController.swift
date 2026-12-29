import CoreLocation
import Foundation
import Observation
import WeatherKit

enum WindowWeatherKind: String, Sendable {
    case clear
    case partlyCloudy
    case cloudy
    case rain
    case drizzle
    case snow
    case thunderstorm
    case fog
    case windy
}

struct LiveWeatherSnapshot: Equatable, Sendable {
    let kind: WindowWeatherKind
    let conditionDescription: String
    let temperatureC: Double
    let symbolName: String
    let fetchedAt: Date
    let attributionMarkURL: URL?
    let legalPageURL: URL?

    var tempText: String {
        "\(Int(temperatureC.rounded()))°"
    }
}

/// Optional WeatherKit controller (OFF by default).
/// Uses reduced city-level location ONLY when the user explicitly turns it on.
/// Coordinates are NEVER logged, printed, or persisted.
@MainActor
@Observable
final class RoomWeatherController: NSObject, CLLocationManagerDelegate {
    private static let enabledKey = "nyx.weather.enabled.v1"
    private static let refreshInterval: TimeInterval = 30 * 60

    var isEnabled: Bool {
        didSet {
            defaults.set(isEnabled, forKey: Self.enabledKey)
            if isEnabled {
                requestRefresh(force: true)
            } else {
                snapshot = nil
                statusMessage = "Real weather is off. No location used."
            }
        }
    }

    var snapshot: LiveWeatherSnapshot?
    var statusMessage: String
    var isLoading = false

    private let defaults: UserDefaults
    private var locationManager: CLLocationManager?
    private var lastFetchAttempt: Date?

    init(defaults: UserDefaults? = nil) {
        let store = defaults ?? UserDefaults(suiteName: NightShiftConstants.appGroupID) ?? .standard
        self.defaults = store
        let enabled = store.bool(forKey: Self.enabledKey)
        self.isEnabled = enabled
        self.statusMessage = enabled ? "Checking sky…" : "Real weather is off. No location used."
        super.init()
    }

    func requestRefresh(force: Bool = false) {
        guard isEnabled else {
            snapshot = nil
            statusMessage = "Real weather is off. No location used."
            return
        }
        if !force, let last = snapshot?.fetchedAt, Date.now.timeIntervalSince(last) < Self.refreshInterval {
            return
        }
        if !force, let attempt = lastFetchAttempt, Date.now.timeIntervalSince(attempt) < 60 {
            return
        }
        lastFetchAttempt = .now

        let manager = ensureLocationManager()
        switch manager.authorizationStatus {
        case .notDetermined:
            statusMessage = "Ask for approximate location to mirror your sky."
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            isLoading = true
            statusMessage = "Reading approximate location…"
            manager.requestLocation()
        case .denied, .restricted:
            isLoading = false
            snapshot = nil
            statusMessage = "Location access is off in iOS Settings. Window stays starry."
        @unknown default:
            isLoading = false
            snapshot = nil
            statusMessage = "Location unavailable."
        }
    }

    private func ensureLocationManager() -> CLLocationManager {
        if let existing = locationManager {
            return existing
        }
        let manager = CLLocationManager()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyThreeKilometers
        locationManager = manager
        return manager
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor [weak self] in
            guard let self, self.isEnabled else { return }
            switch status {
            case .authorizedWhenInUse, .authorizedAlways:
                self.isLoading = true
                self.statusMessage = "Reading approximate location…"
                self.locationManager?.requestLocation()
            case .denied, .restricted:
                self.isLoading = false
                self.snapshot = nil
                self.statusMessage = "Location access is off in iOS Settings. Window stays starry."
            case .notDetermined:
                break
            @unknown default:
                break
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let coarseLocation = locations.last else { return }
        // Round to ~0.1 deg (~11 km) in memory before querying; never log or store coordinates.
        let rounded = CLLocation(
            latitude: (coarseLocation.coordinate.latitude * 10).rounded() / 10,
            longitude: (coarseLocation.coordinate.longitude * 10).rounded() / 10
        )
        Task { @MainActor [weak self] in
            await self?.fetchWeather(for: rounded)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.isLoading = false
            self.snapshot = nil
            self.statusMessage = "Couldn't read approximate location right now."
        }
    }

    private func fetchWeather(for location: CLLocation) async {
        guard isEnabled else { return }
        isLoading = true
        do {
            let service = WeatherService.shared
            let weather = try await service.weather(for: location, including: .current)
            let attribution = try? await service.attribution
            let kind = Self.mapCondition(weather.condition)
            let tempC = weather.temperature.converted(to: .celsius).value

            snapshot = LiveWeatherSnapshot(
                kind: kind,
                conditionDescription: weather.condition.description,
                temperatureC: tempC,
                symbolName: weather.symbolName,
                fetchedAt: .now,
                attributionMarkURL: attribution?.combinedMarkDarkURL,
                legalPageURL: attribution?.legalPageURL
            )
            statusMessage = "\(weather.condition.description) • \(Int(tempC.rounded()))°C"
        } catch {
            snapshot = nil
            statusMessage = "WeatherKit unavailable right now (needs enabled WeatherKit capability on device)."
        }
        isLoading = false
    }

    static func mapCondition(_ condition: WeatherCondition) -> WindowWeatherKind {
        switch condition {
        case .clear, .mostlyClear, .hot, .frigid:
            return .clear
        case .partlyCloudy:
            return .partlyCloudy
        case .mostlyCloudy, .cloudy:
            return .cloudy
        case .drizzle:
            return .drizzle
        case .rain, .heavyRain, .freezingDrizzle, .freezingRain, .sunShowers:
            return .rain
        case .snow, .heavySnow, .flurries, .sleet, .blizzard, .blowingSnow, .hail, .wintryMix, .sunFlurries:
            return .snow
        case .thunderstorms, .strongStorms, .isolatedThunderstorms, .scatteredThunderstorms, .tropicalStorm, .hurricane:
            return .thunderstorm
        case .foggy, .haze, .smoky, .blowingDust:
            return .fog
        case .windy, .breezy:
            return .windy
        @unknown default:
            return .partlyCloudy
        }
    }
}
