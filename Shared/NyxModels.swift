import Foundation
import SwiftUI

public enum NyxExpression: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case sleepy
    case vibing
    case proud
    case focused
    case worried
    case asleep
    case grumpy
    case blushing

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .sleepy: "Sleepy"
        case .vibing: "Vibing"
        case .proud: "Proud"
        case .focused: "Focused"
        case .worried: "Worried"
        case .asleep: "Asleep"
        case .grumpy: "Grumpy"
        case .blushing: "Blushing"
        }
    }
}

public enum NyxPose: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case standing
    case walking
    case sitting
    case reading
    case sleeping

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .standing: "Standing"
        case .walking: "Walking"
        case .sitting: "Sitting"
        case .reading: "Reading"
        case .sleeping: "Sleeping"
        }
    }
}

public enum NyxAccessory: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case none
    case headphones
    case hardHat
    case clock

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .none: "None"
        case .headphones: "Headphones"
        case .hardHat: "Hard Hat"
        case .clock: "Clock"
        }
    }
}

public enum NyxOutfit: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case hoodie
    case blackDress
    case bandShirt
    case moonPajamas
    case birthday
    case halloween
    case purim
    case hanukkah
    case newYear

    public var id: String { rawValue }

    public var isHoliday: Bool {
        switch self {
        case .hoodie, .blackDress, .bandShirt, .moonPajamas: false
        case .birthday, .halloween, .purim, .hanukkah, .newYear: true
        }
    }

    public static var everydayOutfits: [NyxOutfit] {
        [.hoodie, .blackDress, .bandShirt, .moonPajamas]
    }

    public static var holidayOutfits: [NyxOutfit] {
        [.birthday, .halloween, .purim, .hanukkah, .newYear]
    }

    public var displayName: String {
        switch self {
        case .hoodie: "Oversized Hoodie"
        case .blackDress: "Black Dress & Boots"
        case .bandShirt: "Band Shirt & Headphones"
        case .moonPajamas: "Moon Pajamas"
        case .birthday: "Birthday Velvet & Crown"
        case .halloween: "Halloween Witch"
        case .purim: "Purim Masquerade"
        case .hanukkah: "Hanukkah Knit Sweater"
        case .newYear: "New Year Starlight"
        }
    }

    public var subtitle: String {
        switch self {
        case .hoodie: "Black hoodie with moon (4 colors)"
        case .blackDress: "Gothic dress, dark tights & tall boots"
        case .bandShirt: "Oversized graphic tee, skirt & headphones"
        case .moonPajamas: "Cozy starry moon PJs & plush slippers"
        case .birthday: "Plum velvet, satin bow & gold crown"
        case .halloween: "Pointed witch hat & bat-scallop cape"
        case .purim: "Ruffled royal collar & masquerade mask"
        case .hanukkah: "Midnight-blue menorah knit & silver stripes"
        case .newYear: "Champagne sparkle dress & twin-star band"
        }
    }

    public var defaultAccessory: NyxAccessory {
        switch self {
        case .bandShirt: .headphones
        case .hoodie, .blackDress, .moonPajamas,
             .birthday, .halloween, .purim, .hanukkah, .newYear: .none
        }
    }
}

public enum NyxHoodieColor: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case gothicBlack
    case plum
    case midnightBlue
    case charcoal

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .gothicBlack: "Gothic Black"
        case .plum: "Plum"
        case .midnightBlue: "Midnight"
        case .charcoal: "Charcoal"
        }
    }

    public var bodyColor: Color {
        switch self {
        case .gothicBlack: Color(red: 0.122, green: 0.094, blue: 0.188) // #1f1830
        case .plum: Color(red: 0.173, green: 0.094, blue: 0.212)        // #2c1836
        case .midnightBlue: Color(red: 0.090, green: 0.118, blue: 0.220) // #171e38
        case .charcoal: Color(red: 0.133, green: 0.125, blue: 0.149)    // #222026
        }
    }

    public var hoodColor: Color {
        switch self {
        case .gothicBlack: Color(red: 0.169, green: 0.129, blue: 0.251) // #2b2140
        case .plum: Color(red: 0.243, green: 0.133, blue: 0.302)        // #3e224d
        case .midnightBlue: Color(red: 0.129, green: 0.169, blue: 0.310) // #212b4f
        case .charcoal: Color(red: 0.196, green: 0.184, blue: 0.220)    // #322f38
        }
    }

    public var trimColor: Color {
        switch self {
        case .gothicBlack: Color(red: 0.478, green: 0.361, blue: 1.000) // #7a5cff
        case .plum: Color(red: 0.635, green: 0.420, blue: 1.000)        // #a26bff
        case .midnightBlue: Color(red: 0.420, green: 0.545, blue: 1.000) // #6b8bff
        case .charcoal: Color(red: 0.549, green: 0.478, blue: 0.902)    // #8c7ae6
        }
    }

    public var accentColor: Color {
        switch self {
        case .gothicBlack: Color(red: 0.725, green: 0.659, blue: 1.000) // #b9a8ff
        case .plum: Color(red: 0.835, green: 0.722, blue: 1.000)        // #d5b8ff
        case .midnightBlue: Color(red: 0.710, green: 0.784, blue: 1.000) // #b5c8ff
        case .charcoal: Color(red: 0.780, green: 0.749, blue: 1.000)    // #c7bfff
        }
    }
}

public enum NyxDetailLevel: Sendable {
    case fullBody
    case full
    case medium
    case compact
}

public enum NyxIslandState: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case idle
    case charging
    case music
    case timer
    case printDone
    case nasTrouble

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .idle: "Idle"
        case .charging: "Charging"
        case .music: "Music"
        case .timer: "Timer"
        case .printDone: "Print Done"
        case .nasTrouble: "NAS Trouble"
        }
    }

    public var expression: NyxExpression {
        switch self {
        case .idle: .sleepy
        case .charging: .asleep
        case .music: .vibing
        case .timer: .focused
        case .printDone: .proud
        case .nasTrouble: .worried
        }
    }

    public var accessory: NyxAccessory {
        switch self {
        case .music: .headphones
        case .printDone: .hardHat
        case .timer: .clock
        case .idle, .charging, .nasTrouble: .none
        }
    }

    /// Honest look-preview copy (never displays fake live readings as real).
    public var previewTitle: String {
        switch self {
        case .idle: "Night Shift"
        case .charging: "Charging preview"
        case .music: "Music preview"
        case .timer: "Timer preview"
        case .printDone: "Print done preview"
        case .nasTrouble: "NAS alert preview"
        }
    }

    public var previewLine: String {
        switch self {
        case .idle: "Sleepy and content"
        case .charging: "Asleep on the charger"
        case .music: "Headphones look (not connected)"
        case .timer: "Holding her clock"
        case .printDone: "Hard hat look (no printer connected)"
        case .nasTrouble: "Worried look (NAS not connected)"
        }
    }

    public var previewTrailing: String {
        switch self {
        case .idle: "··"
        case .charging: "--%"
        case .music: "♪"
        case .timer: "05:00"
        case .printDone: "Done"
        case .nasTrouble: "!"
        }
    }

    public var previewButtonLabels: [String] {
        switch self {
        case .idle: ["Open room"]
        case .charging: ["Let her sleep"]
        case .music: ["Next song", "Lights", "Timer"]
        case .timer: ["Stop", "+5 min"]
        case .printDone: ["Show me", "Nice"]
        case .nasTrouble: ["Restart it", "See why"]
        }
    }

    public var portraitAssetName: String { "NyxPortrait_\(rawValue)" }
    public var compactPortraitAssetName: String { "NyxCompact_\(rawValue)" }

    /// Priority when several states happen at once (higher wins).
    public var priority: Int {
        switch self {
        case .nasTrouble: 6
        case .printDone: 5
        case .timer: 4
        case .music: 3
        case .charging: 2
        case .idle: 1
        }
    }

    public static func highestPriority(_ states: [NyxIslandState]) -> NyxIslandState {
        states.max(by: { $0.priority < $1.priority }) ?? .idle
    }
}
