import Foundation
import SwiftUI

public enum NyxSeason: String, Codable, Hashable, Sendable, CaseIterable {
    case spring
    case summer
    case autumn
    case winter

    public var displayName: String {
        switch self {
        case .spring: "Spring"
        case .summer: "Summer"
        case .autumn: "Autumn"
        case .winter: "Winter"
        }
    }

    public static func current(for date: Date = .now, calendar: Calendar = .current) -> NyxSeason {
        let month = calendar.component(.month, from: date)
        switch month {
        case 3, 4, 5: return .spring
        case 6, 7, 8: return .summer
        case 9, 10, 11: return .autumn
        default: return .winter
        }
    }
}

public enum RoomWallTint: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case twilightViolet
    case midnightIndigo
    case velvetPlum
    case emeraldDusk
    case amberCandle

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .twilightViolet: "Twilight"
        case .midnightIndigo: "Midnight"
        case .velvetPlum: "Plum"
        case .emeraldDusk: "Emerald"
        case .amberCandle: "Amber"
        }
    }

    public var overlayColor: Color {
        switch self {
        case .twilightViolet: .clear
        case .midnightIndigo: Color(red: 0.08, green: 0.14, blue: 0.42).opacity(0.24)
        case .velvetPlum: Color(red: 0.36, green: 0.10, blue: 0.34).opacity(0.22)
        case .emeraldDusk: Color(red: 0.08, green: 0.30, blue: 0.28).opacity(0.22)
        case .amberCandle: Color(red: 0.46, green: 0.24, blue: 0.08).opacity(0.20)
        }
    }

    public var swatchColor: Color {
        switch self {
        case .twilightViolet: Color(red: 0.35, green: 0.28, blue: 0.56)
        case .midnightIndigo: Color(red: 0.16, green: 0.22, blue: 0.54)
        case .velvetPlum: Color(red: 0.46, green: 0.19, blue: 0.44)
        case .emeraldDusk: Color(red: 0.14, green: 0.40, blue: 0.36)
        case .amberCandle: Color(red: 0.56, green: 0.34, blue: 0.16)
        }
    }
}

public enum RoomRugStyle: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case classicRose
    case moonPhase
    case starlightCircle
    case gothicPlaid
    case cyanGlow

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .classicRose: "Default"
        case .moonPhase: "Moon Rug"
        case .starlightCircle: "Starlight"
        case .gothicPlaid: "Plaid"
        case .cyanGlow: "Cyan Ring"
        }
    }
}

public enum RoomLightStyle: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case warmCandle
    case fairyLights
    case moonGarland
    case neonViolet
    case starryCyan

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .warmCandle: "Candle"
        case .fairyLights: "Fairy"
        case .moonGarland: "Moons"
        case .neonViolet: "Neon"
        case .starryCyan: "Cyan"
        }
    }
}

public enum RoomPosterStyle: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case none
    case moonChart
    case synthBand
    case catTarot
    case constellation

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .none: "None"
        case .moonChart: "Moon Chart"
        case .synthBand: "Synth Wave"
        case .catTarot: "Cat Tarot"
        case .constellation: "Stars"
        }
    }
}

public enum RoomFurnitureKind: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case floorLamp
    case pottedPlant
    case cozyCushion
    case posterFrame
    case sideTable

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .floorLamp: "Floor Lamp"
        case .pottedPlant: "Plant"
        case .cozyCushion: "Floor Cushion"
        case .posterFrame: "Poster Frame"
        case .sideTable: "Side Table"
        }
    }

    public var defaultPosition: (u: Double, v: Double) {
        switch self {
        case .floorLamp: (0.14, 0.62)
        case .pottedPlant: (0.86, 0.64)
        case .cozyCushion: (0.38, 0.78)
        case .posterFrame: (0.53, 0.30)
        case .sideTable: (0.20, 0.79)
        }
    }

    public var uRange: ClosedRange<Double> {
        switch self {
        case .posterFrame: 0.14...0.86
        default: 0.10...0.90
        }
    }

    public var vRange: ClosedRange<Double> {
        switch self {
        case .posterFrame: 0.16...0.52
        case .floorLamp, .pottedPlant: 0.56...0.86
        case .cozyCushion, .sideTable: 0.62...0.88
        }
    }
}

public struct FurniturePlacement: Codable, Hashable, Sendable, Identifiable {
    public var id: RoomFurnitureKind { kind }
    public let kind: RoomFurnitureKind
    public var u: Double
    public var v: Double
    public var isVisible: Bool

    public init(kind: RoomFurnitureKind, u: Double? = nil, v: Double? = nil, isVisible: Bool = true) {
        self.kind = kind
        let def = kind.defaultPosition
        self.u = min(max(u ?? def.u, kind.uRange.lowerBound), kind.uRange.upperBound)
        self.v = min(max(v ?? def.v, kind.vRange.lowerBound), kind.vRange.upperBound)
        self.isVisible = isVisible
    }
}

public struct PlacedShelfFind: Codable, Hashable, Sendable, Identifiable {
    public var id: String { findID }
    public let findID: String
    public var u: Double
    public var v: Double

    public init(findID: String, u: Double = 0.50, v: Double = 0.72) {
        self.findID = findID
        self.u = min(max(u, 0.08), 0.92)
        self.v = min(max(v, 0.22), 0.88)
    }
}

public struct RoomDecorState: Codable, Hashable, Sendable {
    public var wallTint: RoomWallTint
    public var rugStyle: RoomRugStyle
    public var lightStyle: RoomLightStyle
    public var posterStyle: RoomPosterStyle
    public var furniture: [FurniturePlacement]
    public var placedShelfFinds: [PlacedShelfFind]
    public var isBlackCatEnabled: Bool

    public init(
        wallTint: RoomWallTint = .twilightViolet,
        rugStyle: RoomRugStyle = .classicRose,
        lightStyle: RoomLightStyle = .warmCandle,
        posterStyle: RoomPosterStyle = .moonChart,
        furniture: [FurniturePlacement] = RoomFurnitureKind.allCases.map { FurniturePlacement(kind: $0, isVisible: $0 != .sideTable) },
        placedShelfFinds: [PlacedShelfFind] = [],
        isBlackCatEnabled: Bool = true
    ) {
        self.wallTint = wallTint
        self.rugStyle = rugStyle
        self.lightStyle = lightStyle
        self.posterStyle = posterStyle
        self.furniture = furniture
        self.placedShelfFinds = placedShelfFinds
        self.isBlackCatEnabled = isBlackCatEnabled
    }

    public mutating func setFurniturePosition(_ kind: RoomFurnitureKind, u: Double, v: Double) {
        let clampedU = min(max(u, kind.uRange.lowerBound), kind.uRange.upperBound)
        let clampedV = min(max(v, kind.vRange.lowerBound), kind.vRange.upperBound)
        if let idx = furniture.firstIndex(where: { $0.kind == kind }) {
            furniture[idx].u = clampedU
            furniture[idx].v = clampedV
        } else {
            furniture.append(FurniturePlacement(kind: kind, u: clampedU, v: clampedV, isVisible: true))
        }
    }

    public mutating func setFurnitureVisible(_ kind: RoomFurnitureKind, isVisible: Bool) {
        if let idx = furniture.firstIndex(where: { $0.kind == kind }) {
            furniture[idx].isVisible = isVisible
        } else {
            furniture.append(FurniturePlacement(kind: kind, isVisible: isVisible))
        }
    }

    public mutating func placeShelfFind(_ findID: String, u: Double? = nil, v: Double? = nil) {
        let offset = Double(placedShelfFinds.count % 5) * 0.08
        let targetU = min(max(u ?? (0.34 + offset), 0.08), 0.92)
        let targetV = min(max(v ?? 0.72, 0.22), 0.88)
        if let idx = placedShelfFinds.firstIndex(where: { $0.findID == findID }) {
            placedShelfFinds[idx].u = targetU
            placedShelfFinds[idx].v = targetV
        } else {
            placedShelfFinds.append(PlacedShelfFind(findID: findID, u: targetU, v: targetV))
        }
    }

    public mutating func removeShelfFind(_ findID: String) {
        placedShelfFinds.removeAll { $0.findID == findID }
    }

    public func isFindPlaced(_ findID: String) -> Bool {
        placedShelfFinds.contains { $0.findID == findID }
    }
}

public final class RoomDecorStore: @unchecked Sendable {
    public static let shared = RoomDecorStore()
    private static let key = "nyx.room.decor.v1"

    private let defaults: UserDefaults

    public init(defaults: UserDefaults? = nil) {
        self.defaults = defaults ?? UserDefaults(suiteName: NightShiftConstants.appGroupID) ?? .standard
    }

    public func load() -> RoomDecorState {
        guard let data = defaults.data(forKey: Self.key),
              let decoded = try? JSONDecoder().decode(RoomDecorState.self, from: data) else {
            return RoomDecorState()
        }
        return decoded
    }

    public func save(_ state: RoomDecorState) {
        if let data = try? JSONEncoder().encode(state) {
            defaults.set(data, forKey: Self.key)
        }
    }

    @discardableResult
    public func resetLayout() -> RoomDecorState {
        var current = load()
        current.furniture = RoomFurnitureKind.allCases.map {
            FurniturePlacement(kind: $0, isVisible: $0 != .sideTable)
        }
        current.placedShelfFinds = []
        save(current)
        return current
    }
}
