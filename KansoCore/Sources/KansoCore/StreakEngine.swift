import Foundation

public struct StreakStats: Equatable, Sendable {
    public var currentStreak: Int
    public var bestStreak: Int
    public var totalCompletions: Int
    /// Percentage (0-100) of the last 30 days, including today, that were completed.
    public var completionRate: Int
    /// Grace shields spent to keep the current streak alive (at most `StreakEngine.maxShields`).
    public var shieldsUsed: Int

    public static let zero = StreakStats(
        currentStreak: 0, bestStreak: 0, totalCompletions: 0, completionRate: 0, shieldsUsed: 0)
}

/// Streak maths for the "Never Miss Twice" rule from *Atomic Habits*.
///
/// - Missing one day does not break a streak: a grace shield covers it (up to `maxShields`).
/// - Missing two days in a row always breaks it.
/// - Today only counts as a miss once it is over, so an unchecked today never breaks a streak.
public enum StreakEngine {
    public static let maxShields = 2
    public static let completionWindow = 30

    public static func stats(for completed: Set<LocalDate>, today: LocalDate) -> StreakStats {
        guard !completed.isEmpty else { return .zero }

        let (currentStreak, shieldsUsed) = currentStreak(for: completed, today: today)

        let windowStart = today.adding(days: -(completionWindow - 1))
        let completedInWindow = completed.filter { $0 >= windowStart && $0 <= today }.count
        let completionRate = Int((Double(completedInWindow) / Double(completionWindow) * 100).rounded())

        return StreakStats(
            currentStreak: currentStreak,
            bestStreak: max(currentStreak, longestRun(in: completed)),
            totalCompletions: completed.count,
            completionRate: completionRate,
            shieldsUsed: shieldsUsed
        )
    }

    private static func currentStreak(for completed: Set<LocalDate>, today: LocalDate) -> (streak: Int, shields: Int) {
        var streak = 0
        var shieldsUsed = 0
        // A missed day waiting to be "bridged" by an earlier completion before a shield is spent.
        var pendingMiss = false
        var day = today

        if !completed.contains(today) {
            let yesterday = today.adding(days: -1)
            if completed.contains(yesterday) {
                day = yesterday
            } else {
                // Yesterday was missed: it can still be shielded if the day before was completed.
                pendingMiss = true
                day = today.adding(days: -2)
            }
        }

        for _ in 0..<366 {
            if completed.contains(day) {
                if pendingMiss {
                    shieldsUsed += 1
                    pendingMiss = false
                }
                streak += 1
            } else if pendingMiss {
                break // Two misses in a row.
            } else if streak > 0 && shieldsUsed < maxShields {
                pendingMiss = true
            } else {
                break // No streak to protect, or no shields left.
            }
            day = day.adding(days: -1)
        }

        return (streak, shieldsUsed)
    }

    /// Longest run of consecutive completed days anywhere in the history (no shields).
    private static func longestRun(in completed: Set<LocalDate>) -> Int {
        var best = 0
        var run = 0
        var previous: LocalDate?
        for day in completed.sorted() {
            if let previous, previous.adding(days: 1) == day {
                run += 1
            } else {
                run = 1
            }
            best = max(best, run)
            previous = day
        }
        return best
    }
}

public struct DayCell: Identifiable, Hashable, Sendable {
    public let date: LocalDate
    public let isToday: Bool
    public let isCompleted: Bool

    public var id: LocalDate { date }
}

public enum HabitGrid {
    /// The last `count` days ending on `today`, oldest first.
    public static func pastDays(_ count: Int, endingOn today: LocalDate, completed: Set<LocalDate>) -> [DayCell] {
        guard count > 0 else { return [] }
        return (0..<count).reversed().map { offset in
            let date = today.adding(days: -offset)
            return DayCell(date: date, isToday: offset == 0, isCompleted: completed.contains(date))
        }
    }
}
