import Foundation

/// A calendar day (year, month, day) with no time of day and no time zone.
///
/// Habits are tracked per calendar day, so storing a `Date` (an instant in time) would let a
/// check-in drift to the previous or next day when the user travels or the clock crosses a DST
/// change. Day arithmetic here runs on a fixed UTC Gregorian calendar, which has no DST jumps.
public struct LocalDate: Hashable, Comparable, Sendable {
    public let year: Int
    public let month: Int
    public let day: Int

    private static let utcCalendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private init(unchecked year: Int, _ month: Int, _ day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    /// Returns nil for days that don't exist, such as February 30.
    public init?(year: Int, month: Int, day: Int) {
        let components = DateComponents(year: year, month: month, day: day, hour: 12)
        guard let date = Self.utcCalendar.date(from: components) else { return nil }
        let check = Self.utcCalendar.dateComponents([.year, .month, .day], from: date)
        guard check.year == year, check.month == month, check.day == day else { return nil }
        self.init(unchecked: year, month, day)
    }

    /// Parses a `YYYY-MM-DD` string. Returns nil for anything else.
    public init?(_ string: String) {
        let parts = string.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3,
              parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
              let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2])
        else { return nil }
        self.init(year: year, month: month, day: day)
    }

    /// The calendar day that `date` falls on in `timeZone` (the device's time zone by default).
    public init(_ date: Date = .now, timeZone: TimeZone = .current) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(unchecked: components.year!, components.month!, components.day!)
    }

    private var utcNoon: Date {
        Self.utcCalendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    /// The day `days` days later (or earlier, if negative).
    public func adding(days: Int) -> LocalDate {
        let shifted = Self.utcCalendar.date(byAdding: .day, value: days, to: utcNoon)!
        let components = Self.utcCalendar.dateComponents([.year, .month, .day], from: shifted)
        return LocalDate(unchecked: components.year!, components.month!, components.day!)
    }

    /// Number of days from this day to `other` (negative if `other` is earlier).
    public func days(until other: LocalDate) -> Int {
        Self.utcCalendar.dateComponents([.day], from: utcNoon, to: other.utcNoon).day!
    }

    /// Noon on this day in `timeZone`, for display with date formatters.
    public func date(in timeZone: TimeZone = .current) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    public var isoString: String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }

    public static func < (lhs: LocalDate, rhs: LocalDate) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    /// Seconds from `date` until the next local midnight, used to roll "today" over while the app is open.
    public static func secondsUntilNextDay(from date: Date = .now, timeZone: TimeZone = .current) -> TimeInterval {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let startOfDay = calendar.startOfDay(for: date)
        let nextDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
        return max(1, nextDay.timeIntervalSince(date))
    }
}

extension LocalDate: CustomStringConvertible {
    public var description: String { isoString }
}

extension LocalDate: Codable {
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let string = try container.decode(String.self)
        guard let value = LocalDate(string) else {
            throw DecodingError.dataCorruptedError(
                in: container, debugDescription: "Expected a YYYY-MM-DD date, got \(string)")
        }
        self = value
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(isoString)
    }
}
