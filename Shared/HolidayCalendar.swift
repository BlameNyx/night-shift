import Foundation

public enum NyxHoliday: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case birthday
    case halloween
    case purim
    case hanukkah
    case newYear

    public var id: String { rawValue }

    public var outfit: NyxOutfit {
        switch self {
        case .birthday: .birthday
        case .halloween: .halloween
        case .purim: .purim
        case .hanukkah: .hanukkah
        case .newYear: .newYear
        }
    }

    public var displayName: String {
        switch self {
        case .birthday: "Your Birthday"
        case .halloween: "Halloween"
        case .purim: "Purim"
        case .hanukkah: "Hanukkah"
        case .newYear: "New Year"
        }
    }

    public var greetingLine: String {
        switch self {
        case .birthday: "Happy birthday. I wore the velvet and crown."
        case .halloween: "Got the witch hat out. Feels right."
        case .purim: "Happy Purim. Brought the masquerade look."
        case .hanukkah: "Happy Hanukkah. Sweater's warm, candles lit."
        case .newYear: "Happy New Year. Same midnight, shinier headband."
        }
    }
}

public struct MonthDay: Codable, Hashable, Sendable {
    public let month: Int
    public let day: Int

    public init?(month: Int, day: Int) {
        guard (1...12).contains(month), (1...31).contains(day) else { return nil }
        let maxDay: Int
        switch month {
        case 2: maxDay = 29
        case 4, 6, 9, 11: maxDay = 30
        default: maxDay = 31
        }
        guard day <= maxDay else { return nil }
        self.month = month
        self.day = day
    }

    public var formattedLabel: String {
        let symbols = DateFormatter().shortMonthSymbols ?? [
            "Jan", "Feb", "Mar", "Apr", "May", "Jun",
            "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
        ]
        let name = (1...12).contains(month) ? symbols[month - 1] : "M\(month)"
        return "\(name) \(day)"
    }
}

/// On-device store for the user's optional birthday (never hardcoded, never sent anywhere).
public final class UserBirthdayStore: @unchecked Sendable {
    public static let shared = UserBirthdayStore()
    private static let key = "nyx.user.birthday.monthDay.v1"

    private let defaults: UserDefaults

    public init(defaults: UserDefaults? = nil) {
        self.defaults = defaults ?? UserDefaults(suiteName: NightShiftConstants.appGroupID) ?? .standard
    }

    public var birthday: MonthDay? {
        get {
            guard let data = defaults.data(forKey: Self.key) else { return nil }
            return try? JSONDecoder().decode(MonthDay.self, from: data)
        }
        set {
            if let newValue, let data = try? JSONEncoder().encode(newValue) {
                defaults.set(data, forKey: Self.key)
            } else {
                defaults.removeObject(forKey: Self.key)
            }
        }
    }
}

/// Computes active holidays using Gregorian dates and Foundation's Hebrew calendar.
public enum HolidayCalendar {
    public static func activeHolidays(
        for date: Date,
        birthday: MonthDay? = UserBirthdayStore.shared.birthday,
        timeZone: TimeZone = .current
    ) -> [NyxHoliday] {
        var result: [NyxHoliday] = []

        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = timeZone
        let gComps = gregorian.dateComponents([.month, .day], from: date)
        let gMonth = gComps.month ?? 0
        let gDay = gComps.day ?? 0

        if let birthday, gMonth == birthday.month && gDay == birthday.day {
            result.append(.birthday)
        }
        if gMonth == 10 && gDay == 31 {
            result.append(.halloween)
        }
        if isPurim(date, timeZone: timeZone) {
            result.append(.purim)
        }
        if isHanukkah(date, timeZone: timeZone) {
            result.append(.hanukkah)
        }
        if (gMonth == 12 && gDay == 31) || (gMonth == 1 && gDay == 1) {
            result.append(.newYear)
        }

        return result
    }

    public static func primaryHoliday(
        for date: Date,
        birthday: MonthDay? = UserBirthdayStore.shared.birthday,
        timeZone: TimeZone = .current
    ) -> NyxHoliday? {
        activeHolidays(for: date, birthday: birthday, timeZone: timeZone).first
    }

    /// Purim falls on 14 Adar in regular Hebrew years, or 14 Adar II in leap Hebrew years.
    public static func isPurim(_ date: Date, timeZone: TimeZone = .current) -> Bool {
        var hebrew = Calendar(identifier: .hebrew)
        hebrew.timeZone = timeZone
        let comps = hebrew.dateComponents([.year, .month, .day], from: date)
        guard let month = comps.month, let day = comps.day else { return false }
        let monthCount = hebrew.range(of: .month, in: .year, for: date)?.count ?? 12
        let isLeapYear = (monthCount == 13)
        let purimMonth = isLeapYear ? 7 : 6
        return month == purimMonth && day == 14
    }

    /// Hanukkah runs 8 days starting 25 Kislev, ending 2 Tevet (30-day Kislev) or 3 Tevet (29-day Kislev).
    public static func isHanukkah(_ date: Date, timeZone: TimeZone = .current) -> Bool {
        var hebrew = Calendar(identifier: .hebrew)
        hebrew.timeZone = timeZone
        let comps = hebrew.dateComponents([.year, .month, .day], from: date)
        guard let year = comps.year, let month = comps.month, let day = comps.day else { return false }

        if month == 3 && day >= 25 {
            return true
        }
        if month == 4 {
            // Determine Kislev length for the Hebrew year containing this Tevet.
            var kislevComps = DateComponents()
            kislevComps.year = year
            kislevComps.month = 3
            kislevComps.day = 1
            let kislevDays: Int
            if let kislevStart = hebrew.date(from: kislevComps),
               let count = hebrew.range(of: .day, in: .month, for: kislevStart)?.count {
                kislevDays = count
            } else {
                kislevDays = 30
            }
            let lastTevetDay = (kislevDays == 30) ? 2 : 3
            return day <= lastTevetDay
        }
        return false
    }
}
