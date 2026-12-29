import Foundation
import SwiftUI

public enum ShelfFindCategory: String, Codable, Hashable, Sendable, CaseIterable {
    case lateNight
    case music
    case printing
    case timersAndFocus
    case cozyAndPokes
    case rareSurprise
    case cyanGift

    public var displayName: String {
        switch self {
        case .lateNight: "Late Night"
        case .music: "Music"
        case .printing: "Printing"
        case .timersAndFocus: "Timers & Focus"
        case .cozyAndPokes: "Cozy & Pokes"
        case .rareSurprise: "Rare Surprise"
        case .cyanGift: "Cyan's Gifts"
        }
    }
}

public struct ShelfFind: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let symbolName: String
    public let accentRed: Double
    public let accentGreen: Double
    public let accentBlue: Double
    public let category: ShelfFindCategory
    public let story: String

    public var accentColor: Color {
        Color(red: accentRed, green: accentGreen, blue: accentBlue)
    }

    public init(
        id: String,
        name: String,
        symbolName: String,
        accentRed: Double,
        accentGreen: Double,
        accentBlue: Double,
        category: ShelfFindCategory,
        story: String
    ) {
        self.id = id
        self.name = name
        self.symbolName = symbolName
        self.accentRed = accentRed
        self.accentGreen = accentGreen
        self.accentBlue = accentBlue
        self.category = category
        self.story = story
    }
}

public struct CollectedShelfFind: Identifiable, Codable, Hashable, Sendable {
    public var id: String { nightKey }
    public let findID: String
    public let nightKey: String
    public let foundAt: Date
    public let reasonSummary: String

    public init(findID: String, nightKey: String, foundAt: Date, reasonSummary: String) {
        self.findID = findID
        self.nightKey = nightKey
        self.foundAt = foundAt
        self.reasonSummary = reasonSummary
    }
}

/// 24 initial shelf finds — one awarded per night based on real activity, plus rare surprises.
public enum ShelfFindsCatalog {
    public static let allFinds: [ShelfFind] = [
        // Late Night (5)
        .init(
            id: "moon_rock",
            name: "Moon Rock",
            symbolName: "moon.circle.fill",
            accentRed: 0.78, accentGreen: 0.76, accentBlue: 0.90,
            category: .lateNight,
            story: "Left on the sill after a very late shift. Still slightly cold."
        ),
        .init(
            id: "tiny_meteorite",
            name: "Tiny Meteorite",
            symbolName: "sparkles",
            accentRed: 0.68, accentGreen: 0.62, accentBlue: 0.96,
            category: .lateNight,
            story: "A metallic speck that definitely wasn't there before midnight."
        ),
        .init(
            id: "glow_star",
            name: "Glow-in-the-Dark Star",
            symbolName: "star.fill",
            accentRed: 1.00, accentGreen: 0.89, accentBlue: 0.49,
            category: .lateNight,
            story: "Still holding a stubborn little glow from the desk lamp."
        ),
        .init(
            id: "midnight_moth_pin",
            name: "Midnight Moth Pin",
            symbolName: "leaf.fill",
            accentRed: 0.62, accentGreen: 0.56, accentBlue: 0.88,
            category: .lateNight,
            story: "Enamel pin with tiny silver wings. Claimed a spot near the candle."
        ),
        .init(
            id: "silver_compass",
            name: "Silver Pocket Compass",
            symbolName: "safari.fill",
            accentRed: 0.75, accentGreen: 0.83, accentBlue: 0.95,
            category: .lateNight,
            story: "Points roughly toward snacks and quiet hours."
        ),

        // Music (4)
        .init(
            id: "cassette_tape",
            name: "Cassette Tape",
            symbolName: "recordingtape",
            accentRed: 0.56, accentGreen: 0.93, accentBlue: 0.86,
            category: .music,
            story: "Unlabeled mixtape with half the plastic scratched off. Classic."
        ),
        .init(
            id: "guitar_pick",
            name: "Cracked Guitar Pick",
            symbolName: "triangle.fill",
            accentRed: 0.96, accentGreen: 0.52, accentBlue: 0.66,
            category: .music,
            story: "Dark violet, worn down at the tip from good midnight riffs."
        ),
        .init(
            id: "mini_vinyl",
            name: "Mini Vinyl 45",
            symbolName: "opticaldisc.fill",
            accentRed: 0.72, accentGreen: 0.58, accentBlue: 0.98,
            category: .music,
            story: "A pocket-sized record with a lavender center label."
        ),
        .init(
            id: "earbud_charm",
            name: "Tangled Earbud Charm",
            symbolName: "headphones",
            accentRed: 0.62, accentGreen: 0.88, accentBlue: 0.96,
            category: .music,
            story: "She somehow tied a tiny knot in it while doing nothing."
        ),

        // Printing (3)
        .init(
            id: "empty_spool",
            name: "Empty Filament Spool",
            symbolName: "circle.circle.fill",
            accentRed: 0.98, accentGreen: 0.68, accentBlue: 0.38,
            category: .printing,
            story: "Down to the last inch of filament. A badge of honor."
        ),
        .init(
            id: "gear_16",
            name: "16-Tooth Gear",
            symbolName: "gearshape.fill",
            accentRed: 1.00, accentGreen: 0.82, accentBlue: 0.34,
            category: .printing,
            story: "Sixteen crisp teeth. She counted them twice."
        ),
        .init(
            id: "calibration_boat",
            name: "Tiny Calibration Boat",
            symbolName: "ferry.fill",
            accentRed: 0.58, accentGreen: 0.84, accentBlue: 0.98,
            category: .printing,
            story: "Sails strictly across the wooden shelf."
        ),

        // Timers & Focus (4)
        .init(
            id: "brass_watch",
            name: "Brass Pocket Watch",
            symbolName: "clock.fill",
            accentRed: 0.95, accentGreen: 0.80, accentBlue: 0.45,
            category: .timersAndFocus,
            story: "Ticks slightly softer than you expect."
        ),
        .init(
            id: "mini_hourglass",
            name: "Mini Hourglass",
            symbolName: "hourglass",
            accentRed: 0.82, accentGreen: 0.68, accentBlue: 1.00,
            category: .timersAndFocus,
            story: "Filled with violet sand that somehow lasts about five minutes."
        ),
        .init(
            id: "marked_bookmark",
            name: "Marked Bookmark",
            symbolName: "bookmark.fill",
            accentRed: 0.92, accentGreen: 0.60, accentBlue: 0.72,
            category: .timersAndFocus,
            story: "A black ribbon with a tiny crescent charm holding the page."
        ),
        .init(
            id: "warm_teacup",
            name: "Warm Teacup",
            symbolName: "cup.and.saucer.fill",
            accentRed: 0.88, accentGreen: 0.82, accentBlue: 0.94,
            category: .timersAndFocus,
            story: "Chipped ceramic mug she claimed for late-night desk shifts."
        ),

        // Cozy & Pokes (4)
        .init(
            id: "velvet_ribbon",
            name: "Black Velvet Ribbon",
            symbolName: "sparkles.rectangle.stack.fill",
            accentRed: 0.62, accentGreen: 0.50, accentBlue: 0.86,
            category: .cozyAndPokes,
            story: "Soft dark ribbon folded neatly after you stopped poking her."
        ),
        .init(
            id: "pressed_violet",
            name: "Pressed Night Violet",
            symbolName: "camera.macro",
            accentRed: 0.76, accentGreen: 0.54, accentBlue: 0.98,
            category: .cozyAndPokes,
            story: "Found pressed flat between two pages of her diary."
        ),
        .init(
            id: "tiny_bell",
            name: "Tiny Bell Charm",
            symbolName: "bell.fill",
            accentRed: 1.00, accentGreen: 0.88, accentBlue: 0.52,
            category: .cozyAndPokes,
            story: "Muted so it never wakes anybody up."
        ),
        .init(
            id: "striped_sock_pin",
            name: "Striped Sock Pin",
            symbolName: "pin.fill",
            accentRed: 0.64, accentGreen: 0.54, accentBlue: 0.90,
            category: .cozyAndPokes,
            story: "A tiny matching pin for her favorite goth stripes."
        ),

        // Rare Surprise (4)
        .init(
            id: "top_hat_duck",
            name: "Rubber Duck in a Top Hat",
            symbolName: "crown.fill",
            accentRed: 1.00, accentGreen: 0.86, accentBlue: 0.30,
            category: .rareSurprise,
            story: "No explanation. He just moved in overnight and looks very formal."
        ),
        .init(
            id: "tiny_dino",
            name: "Tiny Plastic Dinosaur",
            symbolName: "lizard.fill",
            accentRed: 0.50, accentGreen: 0.88, accentBlue: 0.68,
            category: .rareSurprise,
            story: "Stands on the second shelf guarding nothing in particular."
        ),
        .init(
            id: "shiny_acorn",
            name: "Single Shiny Acorn",
            symbolName: "drop.fill",
            accentRed: 0.86, accentGreen: 0.66, accentBlue: 0.44,
            category: .rareSurprise,
            story: "Polished to an unreasonable sheen. Definitely a lucky find."
        ),
        .init(
            id: "paper_crane",
            name: "Paper Crane from Nowhere",
            symbolName: "paperplane.fill",
            accentRed: 0.72, accentGreen: 0.94, accentBlue: 0.98,
            category: .rareSurprise,
            story: "Folded out of midnight-blue scrap paper. She swears she didn't make it."
        ),

        // Cyan's Gifts (6 — awarded strictly by Cyan's weekly local pretend visits)
        .init(
            id: "cyan_snowglobe",
            name: "Cyan's Mini Snowglobe",
            symbolName: "snowflake.circle.fill",
            accentRed: 0.25, accentGreen: 0.90, accentBlue: 1.00,
            category: .cyanGift,
            story: "Shake it and pale ice-blue glitter drifts over a tiny crescent moon."
        ),
        .init(
            id: "cyan_cassette",
            name: "Cyan's Mix Cassette",
            symbolName: "recordingtape",
            accentRed: 0.22, accentGreen: 0.85, accentBlue: 0.96,
            category: .cyanGift,
            story: "Labeled only '3 AM synths' in glowing cyan gel pen."
        ),
        .init(
            id: "cyan_prism",
            name: "Cyan Crystal Prism",
            symbolName: "diamond.fill",
            accentRed: 0.45, accentGreen: 0.94, accentBlue: 1.00,
            category: .cyanGift,
            story: "Throws a quiet aqua streak across the wall when the moon hits right."
        ),
        .init(
            id: "cyan_tea_tin",
            name: "Mint Midnight Tea Tin",
            symbolName: "cup.and.saucer.fill",
            accentRed: 0.34, accentGreen: 0.88, accentBlue: 0.92,
            category: .cyanGift,
            story: "Smells faintly like peppermint and cool rain. Zero caffeine."
        ),
        .init(
            id: "cyan_keychain",
            name: "Aqua Moon Keychain",
            symbolName: "key.fill",
            accentRed: 0.18, accentGreen: 0.86, accentBlue: 0.98,
            category: .cyanGift,
            story: "A tiny matching crescent charm Cyan clipped right onto the shelf."
        ),
        .init(
            id: "cyan_postcard",
            name: "Starlight Postcard",
            symbolName: "envelope.fill",
            accentRed: 0.52, accentGreen: 0.95, accentBlue: 1.00,
            category: .cyanGift,
            story: "Sent from across the hall in pretend land. Drawn with a crooked moon."
        ),
    ]

    public static func find(withID id: String) -> ShelfFind? {
        allFinds.first { $0.id == id }
    }

    public static func finds(in category: ShelfFindCategory) -> [ShelfFind] {
        allFinds.filter { $0.category == category }
    }
}
